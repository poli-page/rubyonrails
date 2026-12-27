# frozen_string_literal: true

# show and the JSON actions use PoliPage.client directly (a hand-built 302 and
# JSON) to show that style works without the concern; preview goes through
# the Renderable concern's render_preview.
#
# No rescue here: a PoliPage::Error raised by any action is answered by the
# gem's default error handler (PoliPage::Rails::ErrorHandler) with the
# error's payload status and { code, message, status, requestId }.
class DocumentsController < ApplicationController
  include PoliPage::Rails::Renderable
  include DemoJson

  skip_forgery_protection

  THUMBNAIL_WIDTHS  = (64..1200)
  THUMBNAIL_FORMATS = %w[png jpeg webp].freeze

  # GET /documents/:id  — SDK demo step 6
  def show
    descriptor = PoliPage.client.documents.get(params[:id])
    response.headers["Cache-Control"] = "private, no-store"
    redirect_to descriptor.presigned_pdf_url, status: :found, allow_other_host: true
  end

  # GET /documents/:id/thumbnails  — SDK demo step 7
  def thumbnails
    width = thumbnail_width
    # The query string only: `params[:format]` also carries the route's
    # reserved `.json`-style extension, which must not be read as an image format.
    format = request.query_parameters.fetch("format", "png")
    return invalid_thumbnail_param("width must be an integer from #{THUMBNAIL_WIDTHS.min} to #{THUMBNAIL_WIDTHS.max}") unless width
    return invalid_thumbnail_param("format must be one of #{THUMBNAIL_FORMATS.join(', ')}") unless THUMBNAIL_FORMATS.include?(format)

    thumbs = PoliPage.client.documents.thumbnails(params[:id], width: width, format: format, pages: [1])
    render json: JSON.generate(demo_json(thumbs))
  end

  # GET /documents/:id/preview  — SDK demo step 8
  def preview
    render_preview(PoliPage.client.documents.preview(params[:id]))
  end

  # GET /documents/:id/proof
  def proof
    result = PoliPage.client.documents.proof(params[:id])
    render json: JSON.generate(demo_json(result))
  end

  # GET /documents/:id/verify
  # The documents whose PDF has the same SHA-256 as this one.
  def verify
    descriptor = PoliPage.client.documents.get(params[:id])
    result = PoliPage.client.documents.verify(descriptor.sha256)
    render json: JSON.generate(demo_json(result))
  end

  # DELETE /documents/:id  — SDK demo step 9
  def destroy
    PoliPage.client.documents.delete(params[:id])
    head :no_content
  end

  # GET /errors/not-found  — SDK demo step 10
  # Renders a template that does not exist: the API answers 404
  # TEMPLATE_NOT_FOUND, and the default error handler answers 404 with its
  # code, message, status and requestId.
  def not_found
    PoliPage.client.render.pdf(
      project: "getting-started", template: "does-not-exist", data: {}
    )
  end

  private

  # The optional ?width, 64 to 1200 (320 without it); nil when it is not an
  # integer in that range.
  def thumbnail_width
    return 320 unless params.key?(:width)

    width = Integer(params[:width].to_s, 10, exception: false)
    width if width && THUMBNAIL_WIDTHS.cover?(width)
  end

  def invalid_thumbnail_param(message)
    render json: JSON.generate({ code: "invalid_parameter", message: message, status: 400, requestId: nil }),
           status: :bad_request
  end
end
