# frozen_string_literal: true

# GET /render/pdf again, handling errors in the controller: each rescue answers
# its own status with no body, and any other PoliPage::Error still reaches the
# gem's default error handler.
class HandledRendersController < ApplicationController
  include PoliPage::Rails::Renderable
  include DemoInput

  # GET /render/handled
  def pdf
    bytes = PoliPage.client.render.pdf(**demo_input)
    render_pdf(bytes, filename: "welcome.pdf", inline: true)
  rescue PoliPage::ValidationError => e
    Rails.logger.warn("PoliPage validation failed: #{e.message}")
    head 422
  rescue PoliPage::RateLimitError
    head :too_many_requests
  rescue PoliPage::AuthenticationError, PoliPage::PermissionDeniedError
    head :forbidden
  rescue PoliPage::ConnectionError, PoliPage::TimeoutError
    head :bad_gateway
  end
end
