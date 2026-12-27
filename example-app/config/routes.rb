# frozen_string_literal: true

# The routes every Poli Page SDK demo and integration example app exposes,
# plus the demo page at / and /render/handled (the docs' Errors page).
Rails.application.routes.draw do
  root "demos#index"

  get    "/render/pdf",               to: "renders#pdf"
  get    "/render/stream",            to: "streams#stream"
  get    "/render/preview",           to: "renders#preview"
  get    "/render/handled",           to: "handled_renders#pdf"
  post   "/render/file",              to: "renders#render_file"
  post   "/documents",                to: "renders#document"
  get    "/documents/:id",            to: "documents#show",       constraints: { id: %r{[^/]+} }
  get    "/documents/:id/thumbnails", to: "documents#thumbnails", constraints: { id: %r{[^/]+} }
  get    "/documents/:id/preview",    to: "documents#preview",    constraints: { id: %r{[^/]+} }
  get    "/documents/:id/proof",      to: "documents#proof",      constraints: { id: %r{[^/]+} }
  get    "/documents/:id/verify",     to: "documents#verify",     constraints: { id: %r{[^/]+} }
  delete "/documents/:id",            to: "documents#destroy",    constraints: { id: %r{[^/]+} }
  get    "/me",                       to: "identities#show"
  get    "/errors/not-found",         to: "documents#not_found"

  # Rails default health-check (kept from the rails new scaffold).
  get "up" => "rails/health#show", as: :rails_health_check
end
