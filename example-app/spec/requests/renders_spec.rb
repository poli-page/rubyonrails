# frozen_string_literal: true

require "rails_helper"

RSpec.describe "GET /render/pdf", type: :request do
  let(:render_api) { double("render", pdf: "%PDF-1.4 fake") }

  before do
    allow(PoliPage).to receive(:client).and_return(double("client", render: render_api))
  end

  it "sends the PDF" do
    get "/render/pdf"

    expect(response).to have_http_status(:ok)
    expect(response.content_type).to start_with("application/pdf")
    expect(response.headers["Cache-Control"]).to include("no-store")
  end

  it "answers a validation error as JSON" do
    allow(render_api).to receive(:pdf).and_raise(
      PoliPage::ValidationError.new("nope", code: "VALIDATION_ERROR", status: 400, request_id: "req_1")
    )

    get "/render/pdf"

    expect(response).to have_http_status(:bad_request)
    expect(response.parsed_body).to include("code" => "VALIDATION_ERROR", "status" => 400)
  end
end
