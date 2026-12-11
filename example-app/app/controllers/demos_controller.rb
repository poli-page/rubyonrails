# frozen_string_literal: true

# The demo page at /: the shared Poli Page demo explorer, vendored in
# public/poli-demo/. It reads /demo-manifest.json (public/) for the app's calls
# and sends them to the app's own routes.
class DemosController < ApplicationController
  KIT_PAGE = File.expand_path("../../public/poli-demo/index.html", __dir__)

  def index
    send_file KIT_PAGE, type: "text/html", disposition: "inline"
  end
end
