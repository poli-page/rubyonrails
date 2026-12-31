# frozen_string_literal: true

# The example app's demo routes take project, template and name (and the
# thumbnails' shortSide and format) from the query, against a local mock API; the
# demo page at / and its manifest describe those routes.

require "rails_helper"
require "rake"
require "tmpdir"

PoliPage::Rails::Test::ImplCaseRunner.load_example_controllers

RSpec.describe "Example app: demo routes", type: :request do
  include PoliPage::Rails::Test::ImplCaseRunner

  let(:pdf) { "%PDF-1.4\n% demo test\n%%EOF\n" }
  let(:default_input) do
    { "project" => "getting-started", "template" => "welcome", "data" => { "name" => "SDK Demo" } }
  end

  def descriptor(origin)
    {
      "documentId" => "doc_1", "apiKeyId" => "3b9e1f2a-4c5d-4e6f-8a7b-9c0d1e2f3a4b",
      "organizationId" => "org_xyz", "environment" => "sandbox",
      "projectId" => "8f1c2d4e-1b2a-4c3d-9e8f-0a1b2c3d4e5f", "projectSlug" => "getting-started",
      "templateId" => "5d2a7c9e-3f4b-4a1c-8d2e-6f7a8b9c0d1e", "templateSlug" => "welcome",
      "format" => "A4", "orientation" => "portrait", "locale" => "en-US", "pageCount" => 1, "sizeBytes" => 30,
      "metadata" => {}, "diagnostics" => [], "createdAt" => "2026-09-29T09:45:22.000Z",
      "expiresAt" => "2026-09-29T10:00:22.000Z", "presignedPdfUrl" => "#{origin}/storage/doc_1.pdf"
    }
  end

  def pdf_responses
    lambda do |origin|
      [{ "status" => 200, "json" => descriptor(origin) },
       { "status" => 200, "headers" => { "content-type" => "application/pdf" }, "base64" => [pdf].pack("m0") }]
    end
  end

  # Sends the request to the app, its SDK pointed at a mock server answering
  # `responses`; returns the requests the server recorded.
  def call_demo(verb, path, responses)
    server = PoliPage::Rails::Test::ContractMockServer.new { |origin| responses.call(origin) }
    with_example_app_config(PoliPage::Rails::Test::SANDBOX_KEY, server.origin) do
      process(verb, path, env: { "SERVER_PROTOCOL" => "HTTP/1.1", "HTTP_VERSION" => "HTTP/1.1" })
    end
    server.close
    server.requests
  ensure
    server&.close
  end

  def render_body(requests)
    JSON.parse(requests.first.body)
  end

  [
    [:get,  "/render/pdf"],
    [:get,  "/render/stream"],
    [:get,  "/render/preview"],
    [:post, "/render/file"],
    [:post, "/documents"]
  ].each do |verb, path|
    describe "#{verb.to_s.upcase} #{path}" do
      it "renders the default input without parameters" do
        requests = call_demo(verb, path, pdf_responses)

        expect(response).to have_http_status(200)
        expect(render_body(requests)).to include(default_input)
      end

      it "sends project, template and name from the query" do
        requests = call_demo(verb, "#{path}?project=demo&template=invoice&name=Ada", pdf_responses)

        expect(response).to have_http_status(200)
        expect(render_body(requests)).to include(
          "project" => "demo", "template" => "invoice", "data" => { "name" => "Ada" }
        )
      end

      it "keeps the default for an empty or non-string parameter" do
        requests = call_demo(verb, "#{path}?name=&project[]=a&template[x]=1", pdf_responses)

        expect(response).to have_http_status(200)
        expect(render_body(requests)).to include(default_input)
      end

      it "answers an unknown template as the 404 TEMPLATE_NOT_FOUND payload" do
        requests = call_demo(verb, "#{path}?template=does-not-exist", lambda do |_origin|
          [{ "status" => 404, "headers" => { "x-request-id" => "req_404" },
             "json" => { "error" => "TEMPLATE_NOT_FOUND", "detail" => "Template 'does-not-exist' not found.",
                         "requestId" => "req_404" } }]
        end)

        expect(render_body(requests)).to include("template" => "does-not-exist")
        expect(response).to have_http_status(404)
        expect(JSON.parse(response.body)).to eq(
          "code" => "TEMPLATE_NOT_FOUND", "message" => "Template 'does-not-exist' not found.",
          "status" => 404, "requestId" => "req_404"
        )
      end
    end
  end

  # The docs' Client access page shows this task.
  describe "rake demo:render_to_file" do
    let(:task_file) { File.join(PoliPage::Rails::Test::ImplCaseRunner::EXAMPLE_APP, "lib/tasks/demo.rake") }

    around do |example|
      saved = Rake.application
      Rake.application = Rake::Application.new
      Rake::Task.define_task(:environment)
      load task_file
      Dir.mktmpdir { |dir| Dir.chdir(dir) { example.run } }
    ensure
      Rake.application = saved
    end

    it "writes the welcome PDF to tmp/welcome.pdf" do
      server = PoliPage::Rails::Test::ContractMockServer.new { |origin| pdf_responses.call(origin) }

      with_example_app_config(PoliPage::Rails::Test::SANDBOX_KEY, server.origin) do
        expect { Rake::Task["demo:render_to_file"].invoke }.to output(%r{Wrote tmp/welcome\.pdf}).to_stdout
      end

      expect(File.binread("tmp/welcome.pdf")).to eq(pdf)
    ensure
      server&.close
    end
  end

  describe "GET /documents/:id/thumbnails" do
    let(:thumbnails) do
      lambda do |_origin|
        [{ "status" => 200,
           "json" => { "thumbnails" => [{ "page" => 1, "width" => 320, "height" => 452,
                                          "contentType" => "image/png", "data" => "aGk=" }] } }]
      end
    end

    [
      ["", {}],
      [".json", {}],
      ["?shortSide=640&format=webp", { "thumbnails" => { "shortSide" => 640, "format" => "webp" } }],
      ["?shortSide=1", { "thumbnails" => { "shortSide" => 1 } }],
      ["?shortSide=9999", { "thumbnails" => { "shortSide" => 9999 } }],
      ["?width=640", {}],
      ["?format=jpeg", { "thumbnails" => { "format" => "jpeg" } }]
    ].each do |suffix, body|
      it "sends the SDK only the options given for thumbnails#{suffix}" do
        requests = call_demo(:get, "/documents/doc_1/thumbnails#{suffix}", thumbnails)

        expect(response).to have_http_status(200)
        expect(JSON.parse(requests.first.body)).to eq(body)
      end
    end

    [
      ["shortSide=wide", "shortSide must be an integer"],
      ["shortSide=64.5", "shortSide must be an integer"],
      ["shortSide=", "shortSide must be an integer"],
      ["format=gif", "format must be one of png, jpeg, webp"],
      ["format=", "format must be one of png, jpeg, webp"]
    ].each do |query, message|
      it "answers 400 as JSON for ?#{query} without calling the API" do
        requests = call_demo(:get, "/documents/doc_1/thumbnails?#{query}", thumbnails)

        expect(response).to have_http_status(400)
        expect(response.media_type).to eq("application/json")
        expect(JSON.parse(response.body))
          .to eq("code" => "VALIDATION_ERROR", "message" => message, "status" => 400, "requestId" => nil)
        expect(requests).to be_empty
      end
    end
  end

  describe "the demo explorer" do
    let(:example_app) { PoliPage::Rails::Test::ImplCaseRunner::EXAMPLE_APP }
    let(:public_dir)  { File.join(example_app, "public") }
    let(:manifest)    { JSON.parse(File.read(File.join(public_dir, "demo-manifest.json"))) }

    def squish(text)
      text.gsub(/\s+/, " ").strip
    end

    # The app's public folder, read through a file server of its own: it shows the files
    # are where the public file server looks, not how the app configures that server.
    def public_file(path)
      app = ActionDispatch::Static.new(->(_env) { [404, {}, []] }, public_dir)
      Rack::MockRequest.new(app).get(path)
    end

    it "answers / with the kit page" do
      get "/"

      expect(response).to have_http_status(200)
      expect(response.media_type).to eq("text/html")
      expect(response.body).to eq(File.read(File.join(public_dir, "poli-demo", "index.html")))
    end

    it "finds the manifest and the kit's files in the public folder" do
      expect(public_file("/demo-manifest.json").status).to eq(200)
      expect(public_file("/poli-demo/demo.js").status).to eq(200)
    end

    it "lists the calls of the explorer in order" do
      expect(manifest.values_at("framework", "docs")).to eq(["Rails", "https://poli-page.github.io/rubyonrails/"])
      expect(manifest.fetch("calls").map { |call| call.values_at("method", "route") }).to eq(
        [["GET", "/render/pdf"], ["GET", "/render/stream"], ["GET", "/render/preview"], ["POST", "/render/file"],
         ["POST", "/documents"], ["GET", "/documents/{id}"], ["GET", "/documents/{id}/preview"],
         ["GET", "/documents/{id}/thumbnails"], ["GET", "/documents/{id}/proof"], ["GET", "/documents/{id}/verify"],
         ["DELETE", "/documents/{id}"], ["GET", "/me"], ["GET", "/errors/not-found"]]
      )
    end

    it "names the package at the version the app pins" do
      pinned = File.read(File.join(example_app, "Gemfile.lock"))[/^    poli-page \((\S+)\)$/, 1]

      expect(manifest.values_at("package", "version")).to eq(["poli-page", pinned])
    end

    it "names only fields the kit can draw" do
      kit = File.read(File.join(public_dir, "poli-demo", "demo.js"))[/^const FIELDS = \{$.*?^\};$/m]
      fields = manifest.fetch("calls").flat_map { |call| call.fetch("fields") }.uniq

      expect(fields).to include("shortSide")
      fields.each { |field| expect(kit).to match(/^\t#{field}: \{/), "the kit has no field #{field}" }
    end

    it "shows, for every call, code found verbatim in the controllers" do
      files = Dir[File.join(example_app, "app/controllers/**/*.rb")]
      source = squish(files.map { |file| File.read(file) }.join("\n"))

      manifest.fetch("calls").each do |call|
        expect(call.fetch("code")).not_to be_empty
        expect(source).to include(squish(call.fetch("code"))), "the code of #{call.fetch("id")} is not in a controller"
      end
    end

    it "matches every file of the kit to its stamp" do
      stamp = JSON.parse(File.read(File.join(public_dir, "poli-demo", "STAMP.json")))

      expect(stamp.fetch("files")).not_to be_empty
      stamp.fetch("files").each do |path, sha256|
        expect(Digest::SHA256.file(File.join(public_dir, "poli-demo", path)).hexdigest).to eq(sha256), path
      end
    end

    it "gives the explorer the id of the stored document" do
      requests = call_demo(:post, "/documents", pdf_responses)

      expect(requests).not_to be_empty
      expect(JSON.parse(response.body)).to include("id" => "doc_1", "documentId" => "doc_1")
    end

    it "answers camelCase keys at every level, the metadata's own kept as stored" do
      stored = { "metadata" => { "customer_id" => "cust_1" },
                 "diagnostics" => [{ "kind" => "clipped", "message" => "cut", "elementId" => "total" }] }

      call_demo(:post, "/documents", ->(origin) { [{ "status" => 200, "json" => descriptor(origin).merge(stored) }] })

      expect(JSON.parse(response.body)).to include(
        "metadata" => { "customer_id" => "cust_1" },
        "diagnostics" => [{ "kind" => "clipped", "message" => "cut", "elementId" => "total", "path" => nil }]
      )
    end
  end
end
