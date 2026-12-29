# frozen_string_literal: true

source "https://rubygems.org"

gemspec

# The SDK comes from its main branch, at the commit sdk.pin records. The
# gemspec keeps the released range an app installs, and a release tag's CI
# installs that published gem, so a release is tested against what users get.
unless ENV["GITHUB_REF_TYPE"] == "tag"
  # The commit is written out: Dependabot does not fetch sdk.pin.
  gem "poli-page", git: "https://github.com/poli-page/sdk-ruby.git",
                   ref: "e6b7575d4d1dfd9158da0c4f2f74169baec61a00"
end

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
