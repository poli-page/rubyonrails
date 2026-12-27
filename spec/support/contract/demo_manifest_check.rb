# frozen_string_literal: true

require "open3"

module PoliPage
  module Rails
    module Test
      # The contract repository's `check-consumer.py manifest` on a demo
      # manifest: its calls are the contract's demo routes (`implDemo`), the file
      # helper's and the error one, both ways. The script reads the contract at
      # $POLI_CONTRACT; it is downloaded at the commit api-contract.pin names.
      # Needs curl, python3 and the network.
      module DemoManifestCheck
        PIN = File.expand_path("../../../api-contract.pin", __dir__)
        URL = "https://raw.githubusercontent.com/poli-page/api-contract/%s/check-consumer.py"

        module_function

        # [the problems, one per line, Process::Status]
        def run(manifest)
          Open3.capture2e("python3", "-I", "-", "manifest", manifest, stdin_data: script)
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
            body, error, status = Open3.capture3("curl", "-fsSL", "--retry", "3", url)
            raise "cannot download #{url}: #{error}" unless status.success?

            body
          end
        end
      end
    end
  end
end
