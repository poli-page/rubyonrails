# frozen_string_literal: true

# show and preview go through the Renderable concern (redirect_to_document and
# render_preview); the JSON actions use PoliPage.client directly, to show that
# style works without the concern.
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
    redirect_to_document(PoliPage.client.documents.get(params[:id]))
  end

  # GET /documents/:id/thumbnails  — SDK demo step 7
  # Sends the SDK only the options the query gives; the API's defaults apply to
  # the others.
  def thumbnails
    # The query string only: `params[:format]` also carries the route's
    # reserved `.json`-style extension, which must not be read as an image format.
    options = request.query_parameters.slice("width", "format").symbolize_keys
    options[:width] = Integer(options[:width].to_s, 10, exception: false) if options.key?(:width)
    problem = thumbnail_problem(options)
    return invalid_thumbnail_param(problem) if problem

    thumbs = PoliPage.client.documents.thumbnails(params[:id], **options)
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

  # Why the options cannot be sent, or nil. A width that is not an integer
  # arrives here as nil.
  def thumbnail_problem(options)
    if options.key?(:width)
      return "width must be an integer" unless options[:width]
      unless THUMBNAIL_WIDTHS.cover?(options[:width])
        return "width must be an integer from #{THUMBNAIL_WIDTHS.min} to #{THUMBNAIL_WIDTHS.max}"
      end
    end
    return unless options.key?(:format) && !THUMBNAIL_FORMATS.include?(options[:format])

    "format must be one of #{THUMBNAIL_FORMATS.join(', ')}"
  end

  def invalid_thumbnail_param(message)
    render json: JSON.generate({ code: "VALIDATION_ERROR", message: message, status: 400, requestId: nil }),
           status: :bad_request
  end
end
