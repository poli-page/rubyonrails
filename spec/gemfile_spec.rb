# frozen_string_literal: true

require "spec_helper"
require "bundler"
require "fileutils"
require "tmpdir"

# The SDK each Gemfile installs: the commit sdk.pin records, except on a release
# tag, whose CI installs the published gem. Each Gemfile is evaluated as
# Dependabot does it, among only the files it fetches, so without sdk.pin.
RSpec.describe Bundler::Dsl do
  let(:root) { File.expand_path("..", __dir__) }
  let(:pin)  { File.read(File.join(root, "sdk.pin")).strip }

  # The git ref of the Gemfile's own poli-page line; nil without that line.
  def sdk_ref(gemfile, ref_type)
    saved = ENV.fetch("GITHUB_REF_TYPE", nil)
    ENV["GITHUB_REF_TYPE"] = ref_type
    Dir.mktmpdir do |dir|
      copy_fetched_files(dir)
      dsl = described_class.new
      dsl.eval_gemfile(File.join(dir, gemfile))
      dsl.dependencies.find { |dependency| dependency.name == "poli-page" }&.source&.ref
    end
  ensure
    ENV["GITHUB_REF_TYPE"] = saved
  end

  def copy_fetched_files(dir)
    FileUtils.mkdir_p(File.join(dir, "example-app"))
    %w[Gemfile example-app/Gemfile poli_page-rails.gemspec].each do |file|
      FileUtils.cp(File.join(root, file), File.join(dir, file))
    end
    # Linked, not copied: the gemspec's version file must not load twice.
    FileUtils.ln_s(File.join(root, "lib"), File.join(dir, "lib"))
  end

  [
    ["Gemfile", "branch", true],
    ["Gemfile", "tag", false],
    ["example-app/Gemfile", "branch", true]
  ].each do |gemfile, ref_type, pinned|
    it "#{gemfile} on a #{ref_type} installs #{pinned ? "the pinned commit" : "the published gem"}" do
      expect(sdk_ref(gemfile, ref_type)).to eq(pinned ? pin : nil)
    end
  end
end
