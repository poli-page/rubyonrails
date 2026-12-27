# frozen_string_literal: true

source "https://rubygems.org"

gemspec

# The SDK comes from its main branch, at the commit sdk.pin records. The
# gemspec keeps the released range an app installs.
gem "poli-page", git: "https://github.com/poli-page/sdk-ruby.git",
                 ref: File.read(File.expand_path("sdk.pin", __dir__)).strip

group :development, :test do
  gem "rake",        "~> 13.2"
  gem "rspec-rails", ">= 6.1", "< 9"
  gem "combustion",  "~> 1.5"
  gem "appraisal",   "~> 2.5"
  gem "rubocop",             require: false
  gem "rubocop-rails",       require: false
  gem "rubocop-rspec",       require: false
  gem "rubocop-performance", require: false
  gem "dotenv", "~> 3.1"
  gem "rbs", "~> 4.1", require: false
  gem "simplecov", "~> 1.2", require: false
  # Emits coverage/lcov.info for the Codecov uploader (CI step in
  # `.github/workflows/ci.yml`). The HTML report under coverage/ is still
  # produced for local inspection.
  gem "simplecov-lcov", "~> 0.8", require: false
end
