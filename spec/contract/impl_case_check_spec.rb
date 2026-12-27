# frozen_string_literal: true

# What spec/contract/impl_contract_spec.rb relies on to fail a case: the
# comparisons of the body, of a recorded request's body and of unknown keys.

require "rails_helper"

RSpec.describe "API contract: the check of a case" do
  # The part of ActionDispatch::TestResponse the check reads.
  let(:response) do
    Struct.new(:status, :body, :headers, :media_type).new(200, "<p>hi</p>", {}, "text/html")
  end
  let(:recorded) do
    PoliPage::Rails::Test::ContractMockServer::Recorded.new(
      verb: "POST", target: "/v1/integrity/verify", headers: {}, body: '{"sha256":"abc"}'
    )
  end

  def errors_of(expect)
    request = { "method" => "POST", "path" => "/v1/integrity/verify", "auth" => "none", "idempotencyKey" => "absent" }
    expect = { "status" => 200, "requests" => [{}] }.merge(expect)
    expect["requests"] = expect["requests"].map { |want| request.merge(want) }
    PoliPage::Rails::Test::ImplCaseCheck.new(expect, response, [recorded], "key").errors
  end

  it "passes a case whose text, base64 and request body match" do
    expect(errors_of("text" => "<p>hi</p>", "base64" => ["<p>hi</p>"].pack("m0"),
                     "requests" => [{ "json" => { "sha256" => "abc" } }])).to be_empty
  end

  {
    "another text" => [{ "text" => "<p>bye</p>" }, /\Atext: /],
    "other bytes" => [{ "base64" => ["bye"].pack("m0") }, /\Abase64: /],
    "another request body" => [{ "requests" => [{ "json" => { "sha256" => "def" } }] },
                               /\Arequests\[0\]\.json: /],
    "an unknown expect key" => [{ "cookies" => {} }, /\Aexpect: unknown key\(s\) \["cookies"\]/],
    "an unknown expect.requests key" => [{ "requests" => [{ "headers" => {} }] },
                                         /\Arequests\[0\]: unknown key\(s\) \["headers"\]/]
  }.each do |name, (expectation, error)|
    it "fails a case with #{name}" do
      expect(errors_of(expectation)).to contain_exactly(match(error))
    end
  end
end
