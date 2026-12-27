# frozen_string_literal: true

# Non-streaming demo endpoints: SDK demo steps 1, 3, 5 and the preview.
# The streaming endpoint (step 2) lives in StreamsController because
# ActionController::Live alters the entire controller's request lifecycle.
class RendersController < ApplicationController
  include PoliPage::Rails::Renderable
  include DemoInput
  include DemoJson

  # JSON / binary API surface — no HTML forms here. Same-origin fetches from
  # the demo UI don't send the CSRF token; for a true public JSON API we'd
  # use signed JWTs anyway. Skip the framework-default CSRF check.
  skip_forgery_protection

  # GET /render/pdf  — SDK demo step 1
  def pdf
    bytes = PoliPage.client.render.pdf(**demo_input)
    render_pdf(bytes, filename: "welcome.pdf", inline: true)
  end

  # GET /render/preview
  def preview
    render_preview(PoliPage.client.render.preview(**demo_input))
  end

  # POST /documents  — SDK demo step 5
  # The descriptor as JSON, plus `id`: the demo page reads the stored
  # document's id from it.
  def document
    descriptor = PoliPage.client.render.document(**demo_input)
    render json: JSON.generate({ id: descriptor.document_id }.merge(demo_json(descriptor)))
  end

  # POST /render/file  — SDK demo step 3 (render_to_file)
  # Streams the PDF straight to disk under tmp/poli-page/welcome.pdf —
  # memory-bounded regardless of output size.
  def render_file
    output = Rails.root.join("tmp", "poli-page", "welcome.pdf")
    FileUtils.mkdir_p(output.dirname)
    PoliPage.client.render_to_file(output.to_s, **demo_input)
    render json: JSON.generate({ path: output.to_s, sizeBytes: File.size(output) })
  end
end
