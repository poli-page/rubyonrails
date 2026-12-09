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
      project:  params.fetch(:project, DEFAULT_PROJECT),
      template: params.fetch(:template, DEFAULT_TEMPLATE),
      data:     { name: params.fetch(:name, DEFAULT_NAME) }
    }
  end
end
