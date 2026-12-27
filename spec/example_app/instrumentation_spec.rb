# frozen_string_literal: true

# The docs' Observability page shows the example app's instrumentation
# initializer: its subscribers are fed here through the gem's own bridges.

require "rails_helper"

RSpec.describe "Example app: instrumentation initializer" do # rubocop:disable RSpec/DescribeClass
  let(:error) { PoliPage::RateLimitError.new("slow down", code: "RATE_LIMITED", status: 429, request_id: "req_1") }

  before do
    allow(Rails.logger).to receive(:warn)
    allow(Rails.logger).to receive(:error)
    load File.join(PoliPage::Rails::Test::ImplCaseRunner::EXAMPLE_APP,
                   "config/initializers/poli_page_instrumentation.rb")
  end

  after do
    ActiveSupport::Notifications.unsubscribe("poli_page.retry")
    ActiveSupport::Notifications.unsubscribe("poli_page.error")
  end

  it "logs a retry" do
    event = PoliPage::RetryEvent.new(attempt: 2, delay_ms: 500, reason: error)

    PoliPage::Rails::Notifications.retry_bridge.call(event)

    expect(Rails.logger).to have_received(:warn).with("PoliPage retry 2 in 500ms: RATE_LIMITED")
  end

  it "logs a terminal error" do
    PoliPage::Rails::Notifications.error_bridge.call(error)

    expect(Rails.logger).to have_received(:error).with("PoliPage failed: RATE_LIMITED (req_1)")
  end
end
