# frozen_string_literal: true

require "json"

module PoliPage
  module Rails
    module Test
      # ImplCaseCheck's comparison of `expect.requests` with the requests the
      # mock server recorded.
      module ImplRequestChecks
        UUID_V4 = /\A[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}\z/
        REQUEST_KEYS = %w[method path auth idempotencyKey json].freeze

        private

        def check_requests
          expected = @expect["requests"]
          return if expected.nil?

          check_request_count(expected)
          expected.zip(@recorded).each_with_index do |(want, got), i|
            check_request(want, got, "requests[#{i}]") if got
          end
          check_stable_key(expected)
        end

        def check_request_count(expected)
          return if @recorded.size == expected.size

          seen = @recorded.map { |r| "#{r.verb} #{r.target}" }
          fail_with "requests: expected #{expected.size}, got #{@recorded.size} #{seen.inspect}"
        end

        def check_request(want, got, label)
          check_known_keys(label, want, REQUEST_KEYS)
          compare("#{label}.method", want["method"], got.verb)
          compare("#{label}.path", want["path"], got.target)
          check_auth(want["auth"], got.headers["authorization"], label)
          check_idempotency(want["idempotencyKey"], got.headers["idempotency-key"], label)
          check_request_body(want, got.body, label)
        end

        def check_request_body(want, body, label)
          return unless want.key?("json")

          compare("#{label}.json", want["json"], JSON.parse(body))
        rescue JSON::ParserError
          fail_with "#{label}.json: the request's body is not JSON: #{body.inspect}"
        end

        def check_auth(want, header, label)
          case want
          when "bearer"
            return if header == "Bearer #{@api_key}"

            fail_with "#{label}.auth: expected Bearer <test key>, got #{header.inspect}"
          when "none" then compare("#{label}.auth", nil, header)
          else fail_with "#{label}.auth: unknown expectation #{want.inspect}"
          end
        end

        def check_idempotency(want, header, label)
          case want
          when "stable"
            return if header&.match?(UUID_V4)

            fail_with "#{label}.idempotencyKey: expected a lowercase UUID v4, got #{header.inspect}"
          when "absent" then compare("#{label}.idempotencyKey", nil, header)
          else fail_with "#{label}.idempotencyKey: unknown expectation #{want.inspect}"
          end
        end

        # `stable`: the same key on every attempt of the call.
        def check_stable_key(expected)
          keys = expected.zip(@recorded).filter_map do |want, got|
            got.headers["idempotency-key"] if got && want["idempotencyKey"] == "stable"
          end
          return if keys.uniq.size <= 1

          fail_with "idempotencyKey: expected one key across the attempts, got #{keys.inspect}"
        end
      end
    end
  end
end
