# frozen_string_literal: true

# The docs' Testing page shows the request spec required below: it runs here,
# against the example app's controllers.

require "rails_helper"

PoliPage::Rails::Test::ImplCaseRunner.load_example_controllers

require File.join(PoliPage::Rails::Test::ImplCaseRunner::EXAMPLE_APP, "spec/requests/renders_spec.rb")
