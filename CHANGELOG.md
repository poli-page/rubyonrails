# Changelog

All notable changes to `poli_page-rails` are documented here. The format is
based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/), and this
project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- Example app: the demo page lists "Who am I" (`GET /me`) under Identity (it was
  under Documents).
- Example app: `GET /documents/:id/thumbnails` reads `shortSide`, the short side
  of each page in pixels, in place of `width`, which it now ignores. It sends
  any integer to the API, which owns its bounds. It refused a width outside 64
  to 1200, which the API accepts from 50 to 2000.
- Docs: the site uses the Poli Page theme (blue accent, IBM Plex, site switcher
  header) and `/` redirects to the Install page; Markdown tables render on
  `.mdx` pages.
- Example app: `/` serves the shared Poli Page demo explorer (`public/poli-demo/`,
  reading `public/demo-manifest.json`) instead of its own page; `POST /documents`
  also answers `id`, the document's id. The unused layout and `ApplicationHelper`
  are removed.
- Example app: new routes `GET /render/preview`, `GET /documents/:id/proof`,
  `GET /documents/:id/verify` and `GET /me`. The JSON of `POST /documents` and of
  the thumbnails now uses the API's camelCase keys (`documentId`,
  `contentType`), and `POST /documents` no longer warms up the preview and the
  thumbnails.
- Development: the specs and the example app use the SDK from its main branch at
  the commit `sdk.pin` records, and every integration case of the API contract
  has to pass. There is no skip list, and `bundle exec rspec` needs
  `POLI_CONTRACT`.
- Example app: the demo explorer also lists `GET /render/preview`,
  `GET /documents/:id/proof`, `GET /documents/:id/verify` and `GET /me`. The
  contract tests check its manifest against the contract's demo routes with
  `check-consumer.py`, so they need `curl`, `python3` and network access.
- Docs: the Install, Quick start, Configuration, Client access and Responses
  pages show code imported from the example app, and the README links to it
  instead of holding Ruby of its own. The contract tests also check that both
  name every demo route (`check-consumer.py docs`), which needs the git history
  and the release tags.
- Example app: `GET /documents/:id` redirects with `redirect_to_document`; its
  answer is unchanged.
- Docs: the Errors, Observability and Testing pages show code imported from the
  example app, and the API reference describes its signatures without Ruby
  blocks.
- Example app: new route `GET /render/handled`, which rescues the SDK's errors
  in the controller, a `poli_page_instrumentation` initializer that logs
  retries and failures, and a request spec of `GET /render/pdf`.
- Example app: `GET /documents/:id/thumbnails` sends the SDK only the `shortSide` and
  `format` given in the query (it defaulted to 320, `png` and page 1), and answers
  an invalid value with the code `VALIDATION_ERROR` (was `invalid_parameter`).
- Development: the specs and the example app use SDK 0.33.0 from its main
  branch and pass the API contract v0.33.0-dev.2. The default error handler
  answers its `UNSUPPORTED_FEATURE` error (422) like any other API error.

## [0.17.0] - 2026-12-01

Requires the `poli-page` SDK 0.17 (`~> 0.17.0`, that is `>= 0.17.0, < 0.18`)
and passes the Poli Page API contract v0.17.0. There is no 0.16 release of the
gem.

### Changed

- Requires the `poli-page` SDK 0.17 (`~> 0.17.0`; was `~> 0.15.0`).
- The API contract cases run against contract v0.17.0.
- The API now answers `API_KEY_EXPIRED` (401, not retried: create a new key in
  the dashboard and update `POLI_PAGE_API_KEY`) and `PROJECT_OUT_OF_SCOPE`
  (403, not retried: use a key that includes the project). `INVALID_API_KEY`
  now also covers a revoked key, a deleted environment and a disabled or
  deleted service account. The gem maps no API error codes itself, so these
  surface through the SDK's errors unchanged.

## [0.15.0] - 2026-11-17

Requires the `poli-page` SDK 0.15 (`~> 0.15.0`, that is `>= 0.15.0, < 0.16`)
and passes the Poli Page API contract v0.15.0. There is no 0.14 release of the
gem.

### Changed

- Requires the `poli-page` SDK 0.15 (`~> 0.15.0`; was `~> 0.13.0`).
- The API contract cases run against contract v0.15.0 (contract format 2).
  The `impl` cases the gem runs are unchanged from v0.13.0.

### Removed

- **Breaking:** `config.poli_page.user_agent`, deprecated in 0.13.1. It never
  had an effect: the `poli-page` SDK sends its own `User-Agent` and takes no
  option for it. An initializer that still sets it now fails at boot with
  `NoMethodError`; delete the line.

## [0.13.1] - 2026-11-05

### Deprecated

- `config.poli_page.user_agent`. It never had an effect: the `poli-page` SDK
  sends its own `User-Agent` and takes no option for it, so the value was
  never passed on. Setting it now emits a deprecation warning (through
  `PoliPage::Rails.deprecator`, registered in `Rails.application.deprecators`
  on Rails 7.1+) and still does nothing. It will be removed in a later minor
  release.

## [0.13.0] - 2026-11-04

First release on RubyGems. It requires the `poli-page` SDK 0.13
(`~> 0.13.0`) and passes the Poli Page API contract v0.13.0. The gem shares
its major.minor with the Poli Page API, so its first version is 0.13.0; a
0.11.0 was prepared and never published, and neither was the 0.1.0
development line. The Changed, Removed and Fixed entries below describe
changes made during those lines.

### Added

- Rails engine + Railtie wrapping the official `poli-page` Ruby SDK.
- `PoliPage.client` — lazy memoised class-level accessor (Monitor-guarded;
  shared across threads per the SDK's thread-safety guarantee).
  `PoliPage.reset_client!` clears the memo (test-only).
- `Rails.application.config.poli_page` — `Configuration` object exposing every
  SDK kwarg as an `attr_accessor` plus a `notifications` opt-out switch.
  `to_client_kwargs.compact` lets the SDK's own defaults apply for `nil` keys.
- `PoliPage::Rails::ConfigurationValidator` — validates `api_key` (see
  Changed), `base_url` (http/https), `timeout`
  (1..600), `max_retries` (0..10), `retry_delay` (0..30), `notifications`
  (boolean), and `on_retry` / `on_error` (callable). Runs lazily on first
  `PoliPage.client` call — keeps `assets:precompile` and `db:create` working
  in containers without secrets at boot.
- `PoliPage::Rails::Renderable` — controller concern providing `render_pdf`,
  `render_preview`, `redirect_to_document`. Sets `Cache-Control: private,
  no-store`, `X-Content-Type-Options: nosniff`, and an RFC 5987 / RFC 6266
  `Content-Disposition` that handles ASCII + non-ASCII filenames (`résumé.pdf`,
  `発票.pdf`, `🦀.pdf`).
- `PoliPage::Rails::FilenameEncoder` — thin wrapper over
  `ActionDispatch::Http::ContentDisposition.format`; single seam if Rails
  changes the formatting API across versions.
- `ActiveSupport::Notifications` bridge for the SDK's retry/error hooks
  (`poli_page.retry`, `poli_page.error`). **Default-on**, opt-out via
  `c.notifications = false`. Zero overhead with no subscribers.
- `rails generate poli_page:install` — writes
  `config/initializers/poli_page.rb` with a commented template documenting
  every configuration key. Zero custom options to avoid Thor-reserved-name
  shadowing (`--force`, `--skip`, `--pretend`, `--quiet`, etc.).
- Example Rails 8 app at [`example-app/`](./example-app) with an interactive
  single-page demo UI covering every SDK method (`render.pdf`,
  `render.pdf_stream`, `render.document`, `documents.get`,
  `documents.thumbnails`, `documents.preview`, `documents.delete`, an
  error demo, and a `bin/rake demo:render_to_file` task for
  `render_to_file`).
- RBS signatures in `sig/` mirroring the public API surface.
- A default error handler, on by default: `PoliPage::Rails::ErrorHandler` is
  included into `ActionController::Base` and `ActionController::API` and
  answers every unrescued `PoliPage::Error` with the SDK's `to_payload`, as is,
  as JSON `{ "code", "message", "status", "requestId" }` and the payload's
  status (`503` for `network_error`, `504` for `timeout`, `502` for
  `invalid_response`), or `500` with `"status": null` when the status is
  unknown (`invalid_options`, `io_error`), always as `application/json`. Set
  `config.poli_page.error_handler = false` to leave it out. An error raised
  after a response is committed (an `ActionController::Live` stream that wrote
  its first chunk or was closed) is raised again, for Live to log and report;
  close a Live stream only once it has written, or an error before the first
  byte ends as an empty `200`.
- The API contract's integration cases (`spec/contract`), run in CI against
  the example app on every Ruby and Rails version of the matrix, with the
  contract pinned to v0.13.0 by the `poli-page/api-contract` action, including
  `impl.invalid-response`.
- Release workflow: the tag's major.minor must be the pinned API contract's (a
  stable contract tag on the pinned commit, not the comment next to it) and
  the required `poli-page` SDK's (`~> X.Y.0` in the gemspec and the example
  app), and the example app's lockfile must lock the tag's version
  (`scripts/check-release-versions.sh`); the error names both versions.

### Changed

- Requires the `poli-page` SDK 0.13 (`~> 0.13.0`, that is `>= 0.13.0,
  < 0.14`). With it, a 2xx from the API whose body is not JSON (usually from a
  proxy) raises `PoliPage::InvalidResponseError`, code `invalid_response` (was
  `INTERNAL_ERROR`), which the default error handler answers `502`; a
  `render_to_file` that cannot write its file raises
  `PoliPage::FileWriteError`, code `io_error` (was `invalid_options` or the
  raw Ruby exception), answered `500` with `"status": null`; and the PDF
  download is bounded by the `timeout` option (an idle timeout for
  `render.pdf_stream` and `render_to_file`).
- The default error handler forwards the SDK's `to_payload` as is: the SDK
  0.13 names the request id `requestId` itself, so the gem's own renaming of
  `request_id` and its `ErrorHandler::WIRE_KEYS` are gone.
  `ErrorHandler.body` returns the payload's Symbol-keyed Hash.
- Environment keys and no template versions, as in the SDK since 0.11:
  render calls take no `version:`, a key belongs to one environment
  (`pp_{environment}_{32 lowercase hex}`, for example `pp_sandbox_…`,
  `pp_live_…`, `pp_staging_…`), and the key alone selects the environment and
  so the published copy that renders.
- `ConfigurationValidator` accepts any environment key. It raises
  `ConfigurationError` only for a missing or empty `api_key`; a value that does
  not match `pp_{environment}_{32 lowercase hex}` logs one warning through
  `config.logger` that names the expected format and shows no part of the
  key, not even its `pp_{environment}_` prefix, and the client starts anyway,
  leaving the verdict to the API.
  `API_KEY_PATTERN` is replaced by `API_KEY_FORMAT`.
- `render_preview` now documents `DocumentPreviewResult` (`documents.preview`)
  only.
- Example app: the demo routes move from `/api/*` to the demo-contract
  paths (`GET /render/pdf`, `GET /documents/:id`, `GET /errors/not-found`, …).
  `GET /api/errors/bad-version` (`INVALID_VERSION_FORMAT`) is replaced by
  `GET /errors/not-found`, which renders the template `does-not-exist` and,
  through the default error handler, answers `404 TEMPLATE_NOT_FOUND` with the
  error's code, message, status and request id. `GET /documents/:id/preview`
  now goes through `render_preview`. `GET /documents/:id` still answers a
  `302` to the presigned PDF URL.
- Example app: `GET /render/stream` sets its PDF headers when the first chunk
  arrives, after the render and the start of the download, so a render error
  or a network error before that answers through the default error handler
  (JSON, its own status) instead of a `200 application/pdf`.
- The integration spec runs only with a `pp_sandbox_` key.
- CI: the live API job runs on `main` (and on demand) against the production API with the sandbox key from the `POLI_PAGE_API_KEY` secret, and skips with a notice when the key is absent or not a `pp_sandbox_` key.
- The live API CI job passes the optional `POLI_PAGE_BASE_URL` secret to the integration spec (unset: the SDK default), next to the `pp_sandbox_` key in `POLI_PAGE_API_KEY`. The spec sets `config.base_url` from `POLI_PAGE_BASE_URL` when it is set.

### Removed

- Example app: `GET /api/render/preview` (`render.preview`) and its "HTML
  preview" button; the SDK no longer has `render.preview`.
- Example app: `DocumentsController`'s own `rescue_from PoliPage::Error`; the
  default error handler answers instead.

### Fixed

- `render_pdf` / `FilenameEncoder.disposition`: control characters (CR/LF, TAB,
  DEL, C1) are now stripped from the `Content-Disposition` filename before
  `ActionDispatch::Http::ContentDisposition` formats it, instead of surviving as
  `%0D%0A`-style escapes that clients decode back into the saved filename.
- Example app: the demo page's status row no longer shows the first 8
  characters of `POLI_PAGE_API_KEY`; no part of the key is shown.

[Unreleased]: https://github.com/poli-page/rubyonrails/compare/v0.17.0...HEAD
[0.17.0]: https://github.com/poli-page/rubyonrails/compare/v0.15.0...v0.17.0
[0.15.0]: https://github.com/poli-page/rubyonrails/compare/v0.13.1...v0.15.0
[0.13.1]: https://github.com/poli-page/rubyonrails/compare/v0.13.0...v0.13.1
[0.13.0]: https://github.com/poli-page/rubyonrails/releases/tag/v0.13.0
