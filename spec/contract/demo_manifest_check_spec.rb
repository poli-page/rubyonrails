# frozen_string_literal: true

require "rails_helper"

# The check downloads the script it runs at the commit the pin names, so only a
# full commit id may reach the URL.
RSpec.describe PoliPage::Rails::Test::DemoManifestCheck do
  it "downloads the script at the pinned commit" do
    sha = "0123456789abcdef0123456789abcdef01234567"

    expect(described_class.script_url("#{sha} v1.2.3\n"))
      .to eq("https://raw.githubusercontent.com/poli-page/api-contract/#{sha}/check-consumer.py")
  end

  [
    ["a branch name", "main v1.2.3\n"],
    ["a tag without its commit", "v1.2.3\n"],
    ["an empty pin", ""],
    ["a commit below the first line", "main\n0123456789abcdef0123456789abcdef01234567 v1.2.3\n"]
  ].each do |title, pin|
    it "refuses #{title}" do
      expect { described_class.script_url(pin) }
        .to raise_error("api-contract.pin: the first line must be '<40-hex commit> vX.Y.Z'")
    end
  end
end
