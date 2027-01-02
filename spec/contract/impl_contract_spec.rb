# frozen_string_literal: true

# Conformance with the Poli Page API contract (https://github.com/poli-page/api-contract):
# its integration cases (`kind: "impl"`), against the example app.
#
# CI copies the pinned contract.json with the poli-page/api-contract action and
# sets POLI_CONTRACT to its path. The app under test is this suite's Rails app
# with the example app's controllers, routes and PoliPage initializer loaded
# into it (spec/support/contract/impl_case_runner.rb), so the cases run on
# every Rails version of the CI matrix. A case also fails when the example
# initializer turns the default error handler off. Per case, a local server
# (spec/support/contract/mock_server.rb) answers the case's `responses` in
# order and records the SDK's requests; the example initializer points the
# SDK at it through POLI_PAGE_BASE_URL; the case's request goes through the
# Rails test client; and the answer and the recorded requests are compared
# with the case's `expect` (spec/support/contract/impl_case_check.rb). The SDK
# keeps its default retry settings.
#
# Every case has to pass: the last example compares the ids that passed with
# the contract's impl ids. There is no list of cases allowed to fail.
#
# The contract repository's script (spec/support/contract/consumer_check.rb)
# checks the explorer's example-app/public/demo-manifest.json against the
# contract's demo routes, with their groups and fields, that the kit in
# example-app/public/poli-demo/ is the contract's, that the README and the docs
# site name every demo route, and that the CHANGELOG has an entry, under
# "Unreleased" or a version not tagged yet, when the pin moved since the last
# release.
#
# Run it with POLI_CONTRACT=/path/to/contract.json bundle exec rspec. Without
# it the run fails.

require "rails_helper"
require "tmpdir"

PoliPage::Rails::Test::ImplCaseRunner.load_example_controllers

RSpec.describe "API contract: integration cases", type: :request do
  include PoliPage::Rails::Test::ImplCaseRunner

  contract = PoliPage::Rails::Test::ImplContract

  if contract.path.nil?
    it "needs POLI_CONTRACT" do
      message = "POLI_CONTRACT is not set: set it to the path of the contract.json of the commit api-contract.pin " \
                'names (CI\'s "API contract" step downloads it)'
      expect(PoliPage::Rails::Test::ImplContract.path).not_to be_nil, message
    end
  elsif contract.load_error
    it "reads the contract file" do
      expect(PoliPage::Rails::Test::ImplContract.load_error).to be_nil
    end
  else
    # In the order written: the comparison of the ids comes after the cases.
    describe "every impl case", order: :defined do
      contract.cases.each do |kase|
        it kase["id"], impl_case: kase do |example|
          id = example.metadata[:impl_case]["id"]
          errors = run_impl_case(example.metadata[:impl_case])
          expect(errors).to be_empty, "#{id}:\n  #{errors.join("\n  ")}"
        end
      end

      it "passed every impl case of the contract" do |example|
        passed = example.example_group.examples.select { |other| other.execution_result.status == :passed }
        ids = passed.filter_map { |other| other.metadata[:impl_case]&.fetch("id") }
        expect(ids).to match_array(PoliPage::Rails::Test::ImplContract.cases.pluck("id"))
      end
    end

    describe "the demo manifest" do
      let(:committed) do
        public_dir = File.join(PoliPage::Rails::Test::ImplCaseRunner::EXAMPLE_APP, "public")
        JSON.parse(File.read(File.join(public_dir, "demo-manifest.json")))
      end

      # The check's [problems, exit status] on the committed manifest with
      # `added` calls, the problems without the file's path.
      def check_manifest(added)
        Dir.mktmpdir do |dir|
          path = File.join(dir, "demo-manifest.json")
          File.write(path, JSON.generate(committed.merge("calls" => committed.fetch("calls") + added)))
          output, status = PoliPage::Rails::Test::ConsumerCheck.run("manifest", path)
          [output.gsub("#{path}: ", ""), status.exitstatus]
        end
      end

      [
        ["lists exactly the contract's demo routes", [], ["", 0]],
        ["fails on an extra demo route",
         [{ "call" => "render.pdf", "method" => "GET", "route" => "/render/extra" }],
         ["not in the contract: render.pdf GET /render/extra\n", 1]]
      ].each do |title, added, answer|
        it title do
          expect(check_manifest(added)).to eq(answer)
        end
      end
    end

    it "pins the SDK at a commit that tests the pinned contract" do
      output, status = PoliPage::Rails::Test::ConsumerCheck.run("pins", "--sdk", "poli-page/sdk-ruby")

      expect([output, status.exitstatus]).to eq(["", 0])
    end

    describe "the docs" do
      it "name every demo route, and the CHANGELOG announces a moved pin" do
        # CI checks out one commit; the script reads the last release's tag.
        PoliPage::Rails::Test::ConsumerCheck.fetch_history if ENV["CI"]

        output, status = PoliPage::Rails::Test::ConsumerCheck.run("docs")

        expect([output, status.exitstatus]).to eq(["", 0])
      end
    end
  end
end
