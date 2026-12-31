# poli_page-rails example app

A Rails 8 app that renders the `welcome` template of the `getting-started`
project with [`poli_page-rails`](../README.md), behind the Poli Page demo explorer at `/`: pick a call, edit its fields, run
it and see its code and result. The page is the vendored kit in `public/poli-demo/`
(not edited here); it reads `public/demo-manifest.json`, whose `code` for each
call is the handler's own SDK call, checked by `spec/example_app/demo_spec.rb`.

```sh
bundle install
export POLI_PAGE_API_KEY=pp_sandbox_...           # a sandbox key
# export POLI_PAGE_BASE_URL=https://api.poli.page  # optional
bin/rails server
```

| Route | What it does |
| --- | --- |
| `GET /render/pdf` | `render.pdf`, answered as `application/pdf` |
| `GET /render/stream` | `render.pdf_stream`, streamed |
| `GET /render/preview` | `render.preview`, the HTML |
| `GET /render/handled` | `render.pdf`, its errors rescued in the controller |
| `POST /render/file` | `render_to_file` into `tmp/poli-page/welcome.pdf` |
| `POST /documents` | `render.document`, the descriptor as JSON (plus `id`, the document's id) |
| `GET /documents/:id` | `documents.get`, a `302` to the presigned PDF URL |
| `GET /documents/:id/preview` | `documents.preview`, the HTML |
| `GET /documents/:id/thumbnails` | `documents.thumbnails`, as JSON |
| `GET /documents/:id/proof` | `documents.proof`, as JSON |
| `GET /documents/:id/verify` | `documents.get`, then `documents.verify` with its SHA-256, as JSON |
| `DELETE /documents/:id` | `documents.delete`, `204` |
| `GET /me` | `auth.whoami`, as JSON |
| `GET /errors/not-found` | renders the template `does-not-exist`: `404 TEMPLATE_NOT_FOUND` through the gem's default error handler |

The JSON answers use the API's camelCase keys.

The six render routes (`GET /render/pdf`, `GET /render/stream`,
`GET /render/preview`, `GET /render/handled`, `POST /render/file`, `POST /documents`) read the
optional query parameters `project`, `template` and `name`, defaulting to `getting-started`, `welcome` and
`SDK Demo`. `GET /documents/:id/thumbnails` reads `shortSide` (the short side of
each page in pixels, an integer whose bounds the API checks) and `format` (`png`, `jpeg` or `webp`) and sends the SDK only the ones
given, so the API's defaults apply to the others and every page is returned. An
invalid value answers `400` `VALIDATION_ERROR` as JSON, without calling the API.

Known limits of the explorer page, which is the vendored kit and not edited here:

- Its **Get** call runs `fetch` on `GET /documents/:id`, a `302` to the storage
  host's presigned PDF URL. A browser only exposes that response if the storage
  host sends CORS headers; if it does not, the call shows as failed even though
  the route answered correctly. Open the URL in a tab to check it.
- `config/environments/production.rb` gives every public file a one-year cache
  header, but `demo-manifest.json` and `poli-demo/demo.js` / `demo.css` are not
  digest stamped: clear the browser cache after updating them.

Errors reach the gem's default error handler, which answers
`{ code, message, status, requestId }` as JSON, except those `GET /render/handled`
rescues itself. `bin/rake demo:render_to_file`
runs `render_to_file` from the command line. If your organization renamed or
removed `getting-started` from `sandbox`, use a fresh organization.

The gem's specs run the Poli Page API contract's integration cases against
this app's controllers, routes and initializer (see the root README).
