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

        def script
          @script ||= begin
            url = format(URL, File.read(PIN).split.first)
            body, error, status = Open3.capture3("curl", "-fsSL", "--retry", "3", url)
            raise "cannot download #{url}: #{error}" unless status.success?

            body
          end
        end
      end
    end
  end
end
