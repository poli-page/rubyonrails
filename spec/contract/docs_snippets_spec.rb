# frozen_string_literal: true

# The docs show the framework's code from the contract-tested example app: a
# page imports the file (`@example-app/...?raw`, docs/astro.config.mjs) instead
# of holding a copy that nothing compiles.

require "rails_helper"

RSpec.describe "Docs snippets" do
  let(:root) { File.expand_path("../..", __dir__) }

  %w[
    README.md
    docs/src/content/docs/concepts/client-access.mdx
    docs/src/content/docs/concepts/configuration.mdx
    docs/src/content/docs/concepts/responses.mdx
    docs/src/content/docs/getting-started/install.mdx
    docs/src/content/docs/getting-started/quick-start.mdx
  ].each do |page|
    it "has no inline Ruby or ERB fence in #{page}" do
      fences = File.foreach(File.join(root, page)).grep(/\A\s*(```|~~~)\s*(ruby|rb|erb)\b/)

      expect(fences).to be_empty
    end
  end

  # The docs build runs only when docs/ changes: a file of the example app that
  # is renamed or removed has to fail here.
  it "imports only files the example app has" do
    pages = Dir[File.join(root, "docs/src/content/docs/**/*.mdx")]
    imported = pages.flat_map { |page| File.read(page).scan(%r{'@example-app/([^'?]+)\?raw'}) }.flatten

    expect(imported).not_to be_empty
    expect(imported.reject { |file| File.file?(File.join(root, "example-app", file)) }).to be_empty
  end
end
