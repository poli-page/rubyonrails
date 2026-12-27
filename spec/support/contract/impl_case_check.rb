# frozen_string_literal: true

require "json"
require_relative "impl_request_checks"

module PoliPage
  module Rails
    module Test
      # Compares the app's answer to one `impl` case, and the requests the mock
      # server recorded, with the case's `expect`. #errors lists every
      # difference; empty means the case passes.
      class ImplCaseCheck
        include ImplRequestChecks

        # The keys this check reads; a contract that adds one fails its cases
        # rather than passing them unchecked.
        EXPECT_KEYS = %w[status location contentType json text base64 requests].freeze

        attr_reader :errors

        # @param expect   [Hash] the case's `expect`, placeholders replaced
        # @param response [ActionDispatch::TestResponse] the app's answer
        # @param recorded [Array<ContractMockServer::Recorded>]
        # @param api_key  [String] the key the app's SDK was given
        def initialize(expect, response, recorded, api_key)
          @expect = expect
          @response = response
          @recorded = recorded
          @api_key = api_key
          @errors = []
          check_known_keys("expect", expect, EXPECT_KEYS)
          check_status
          check_location
          check_content_type
          check_json
          check_body
          check_requests
        end

        private

        def check_known_keys(label, hash, known)
          unknown = hash.keys - known
          fail_with "#{label}: unknown key(s) #{unknown.inspect}" unless unknown.empty?
        end

        def check_status
          return if @response.status == @expect["status"]

          fail_with "status: expected #{@expect["status"]}, got #{@response.status}", body_excerpt
        end

        def check_location
          return unless @expect.key?("location")

          compare("location", @expect["location"], @response.headers["Location"])
        end

        # The media type only: parameters such as charset are ignored.
        def check_content_type
          return unless @expect.key?("contentType")

          compare("contentType", @expect["contentType"], @response.media_type)
        end

        # Deep equality, so the key sets must match exactly.
        def check_json
          return unless @expect.key?("json")

          expected = @expect["json"]
          actual = JSON.parse(@response.body)
          fail_with "json: expected #{JSON.generate(expected)}, got #{JSON.generate(actual)}" unless actual == expected
        rescue JSON::ParserError
          fail_with "json: expected #{JSON.generate(expected)}, got a body that is not JSON", body_excerpt
        end

        # The exact bytes of the answer, given as `text` or `base64`.
        def check_body
          compare("text", @expect["text"].b, @response.body.b) if @expect.key?("text")
          compare("base64", @expect["base64"].unpack1("m"), @response.body.b) if @expect.key?("base64")
        end

        def compare(label, expected, actual)
          fail_with "#{label}: expected #{expected.inspect}, got #{actual.inspect}" unless actual == expected
        end

        def fail_with(*parts)
          @errors << parts.join(" ")
        end

        def body_excerpt
          "(body #{@response.body[0, 300].inspect})"
        end
      end
    end
  end
end
