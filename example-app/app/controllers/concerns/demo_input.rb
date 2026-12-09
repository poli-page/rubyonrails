# frozen_string_literal: true

# The SDK input the demo routes render: project, template and data.name come
# from the optional query parameters of the same names, with the defaults the
# demo has always used.
module DemoInput
  extend ActiveSupport::Concern

  DEFAULT_PROJECT  = "getting-started"
  DEFAULT_TEMPLATE = "welcome"
  DEFAULT_NAME     = "SDK Demo"

  private

  def demo_input
    {
      project:  demo_param(:project, DEFAULT_PROJECT),
      template: demo_param(:template, DEFAULT_TEMPLATE),
      data:     { name: demo_param(:name, DEFAULT_NAME) }
    }
  end

  # The query value when it is a non-empty string (not absent, empty or a
  # bracketed array/hash), the default otherwise.
  def demo_param(key, default)
    value = params[key]
    value.is_a?(String) && value.present? ? value : default
  end
end
