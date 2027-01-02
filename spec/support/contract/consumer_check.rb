# frozen_string_literal: true

require "open3"

module PoliPage
  module Rails
    module Test
      # The contract repository's `check-consumer.py`, run from the repo root.
      # `manifest <file>`: the demo manifest's calls are the contract's demo
      # routes (`implDemo`), the file helper's and the error one, both ways,
      # each with the contract's `group` and `fields`; and every `poli-demo/`
      # kit git tracks in the repo, wherever <file> is, is the contract's.
      # `docs`: the README and the docs site name every demo route, and the
      # CHANGELOG announces a pin that moved since the last release, under
      # "Unreleased" or a version that is not tagged yet.
      # `pins --sdk <repo>`: the commit in sdk.pin tests the pinned contract.
      # The script reads the contract at $POLI_CONTRACT; it is downloaded at the
      # commit api-contract.pin names. Needs curl, python3, git and the network.
      module ConsumerCheck
        ROOT = File.expand_path("../../..", __dir__)
        PIN = File.join(ROOT, "api-contract.pin")
        URL = "https://raw.githubusercontent.com/poli-page/api-contract/%s/check-consumer.py"

        RETRY = %w[--retry 12 --retry-delay 5 --retry-max-time 90].freeze

        module_function

        # [the problems, one per line, Process::Status]
        def run(*)
          Open3.capture2e("python3", "-I", "-", *, stdin_data: script, chdir: ROOT)
        end

        # `docs` reads the last release's tag, and refuses a shallow clone: this
        # fetches the history and the tags of one. A full clone is left as it is.
        def fetch_history(repo = ROOT)
          shallow, = Open3.capture2("git", "-C", repo, "rev-parse", "--is-shallow-repository")
          return unless shallow.strip == "true"

          fetch = ["fetch", "--quiet", "--unshallow", "--tags", "--force", "origin"]
          output, status = Open3.capture2e("git", "-C", repo, *fetch)
          raise "cannot fetch the history: #{output}" unless status.success?
        end

        # The script's URL at the commit the pin's first line names. The script is
        # run, so the line is held to CI's "<40-hex commit> vX.Y.Z" format: a
        # tag or branch name could point anywhere later.
        def script_url(pin)
          sha = pin[/\A([0-9a-f]{40}) v[0-9][0-9A-Za-z.-]*$/, 1]
          raise "api-contract.pin: the first line must be '<40-hex commit> vX.Y.Z'" unless sha

          format(URL, sha)
        end

        def script
          @script ||= begin
            url = script_url(File.read(PIN))
            body, error, status = Open3.capture3("curl", "-fsSL", *RETRY, url)
            raise "cannot download #{url}: #{error}" unless status.success?

            body
          end
        end
      end
    end
  end
end
