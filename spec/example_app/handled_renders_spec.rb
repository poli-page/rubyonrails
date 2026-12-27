# frozen_string_literal: true

# The docs' Errors page shows HandledRendersController: a rescue_from of the
# gem is only reached by what the action does not rescue itself.

require "rails_helper"

PoliPage::Rails::Test::ImplCaseRunner.load_example_controllers

RSpec.describe "Example app: GET /render/handled", type: :request do
  let(:render_api) { instance_double(PoliPage::Resources::Render) }

  before do
    allow(PoliPage).to receive(:client).and_return(instance_double(PoliPage::Client, render: render_api))
  end

  it "sends the PDF, built from the query" do
    allow(render_api).to receive(:pdf).and_return("%PDF-1.4 fake")

    get "/render/handled?name=Ada"

    expect(response).to have_http_status(200)
    expect(response.media_type).to eq("application/pdf")
    expect(render_api).to have_received(:pdf).with(hash_including(data: { name: "Ada" }))
  end

  def api_error(klass, status)
    klass.new("nope", code: "CODE", status: status, request_id: "req_1")
  end

  [
    ["a validation error",     -> { api_error(PoliPage::ValidationError, 400) },       422],
    ["a rate limit",           -> { api_error(PoliPage::RateLimitError, 429) },        429],
    ["a rejected key",         -> { api_error(PoliPage::AuthenticationError, 401) },   403],
    ["a refused permission",   -> { api_error(PoliPage::PermissionDeniedError, 403) }, 403],
    ["a network failure",      -> { PoliPage::ConnectionError.new },                   502],
    ["a timeout",              -> { PoliPage::TimeoutError.new(timeout: 1.0) },        502]
  ].each do |title, error, status|
    it "answers #{title} with #{status} and no body" do
      allow(render_api).to receive(:pdf).and_raise(instance_exec(&error))

      get "/render/handled"

      expect(response).to have_http_status(status)
      expect(response.body).to be_empty
    end
  end

  it "leaves any other SDK error to the default handler" do
    allow(render_api).to receive(:pdf).and_raise(api_error(PoliPage::NotFoundError, 404))

    get "/render/handled"

    expect(response).to have_http_status(404)
    expect(response.parsed_body).to include("code" => "CODE", "status" => 404, "requestId" => "req_1")
  end
end
