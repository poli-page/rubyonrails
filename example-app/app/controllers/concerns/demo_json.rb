# frozen_string_literal: true

# An SDK result as the demo routes answer it: the API's camelCase keys, at
# every level, nil values kept.
module DemoJson
  extend ActiveSupport::Concern

  private

  # `metadata` is what the app stored: its own keys are not touched.
  def demo_json(value)
    case value
    when Data then demo_json(value.to_h)
    when Array then value.map { |item| demo_json(item) }
    when Hash
      value.to_h { |key, item| [key.to_s.camelize(:lower), key.to_s == "metadata" ? item : demo_json(item)] }
    else value
    end
  end
end
