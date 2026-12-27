# frozen_string_literal: true

require "rails_helper"
require "tmpdir"

RSpec.describe PoliPage::Rails::Test::ConsumerCheck do
  # The check downloads the script it runs at the commit the pin names, so only
  # a full commit id may reach the URL.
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

  describe ".fetch_history" do
    let(:dir) { Dir.mktmpdir }

    after { FileUtils.remove_entry(dir) }

    def git(repo, *args)
      env = { "GIT_CONFIG_GLOBAL" => File::NULL, "GIT_CONFIG_NOSYSTEM" => "1" }
      identity = ["-c", "user.name=t", "-c", "user.email=t@example.com"]
      output, status = Open3.capture2e(env, "git", "-C", repo, *identity, *args)
      raise "git #{args.join(" ")}: #{output}" unless status.success?

      output.strip
    end

    # A release, then a merge commit on a ref no branch reaches, as GitHub
    # keeps a pull request's.
    def origin
      File.join(dir, "origin").tap do |repo|
        git(dir, "init", "-q", "-b", "main", repo)
        git(repo, "commit", "-q", "--allow-empty", "-m", "release")
        git(repo, "tag", "v0.1.0")
        git(repo, "commit", "-q", "--allow-empty", "-m", "merge")
        git(repo, "update-ref", "refs/pull/1/merge", "HEAD")
        git(repo, "reset", "-q", "--hard", "HEAD~1")
      end
    end

    # What actions/checkout leaves for a pull request: one commit, no tag.
    def checkout(*depth)
      File.join(dir, "checkout").tap do |repo|
        git(dir, "init", "-q", repo)
        git(repo, "remote", "add", "origin", "file://#{origin}")
        git(repo, "fetch", "-q", "--no-tags", *depth, "origin", "+refs/pull/1/merge:refs/remotes/pull/1/merge")
        git(repo, "checkout", "-q", "--detach", "refs/remotes/pull/1/merge")
      end
    end

    [
      ["gives a one-commit checkout its history and its tags", ["--depth=1"], "v0.1.0"],
      ["fetches nothing into a full clone", [], ""]
    ].each do |title, depth, tags|
      it title do
        repo = checkout(*depth)

        described_class.fetch_history(repo)

        expect(git(repo, "rev-parse", "--is-shallow-repository")).to eq("false")
        expect(git(repo, "tag", "--merged", "HEAD")).to eq(tags)
      end
    end
  end
end
