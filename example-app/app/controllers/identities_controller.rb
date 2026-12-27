# frozen_string_literal: true

# Who the app's API key is.
class IdentitiesController < ApplicationController
  include DemoJson

  # GET /me
  def show
    identity = PoliPage.client.auth.whoami
    render json: JSON.generate(demo_json(identity))
  end
end
