# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.34.0] - 2026-12-31

### Changed
- Development and dummy Gemfiles pin Recording Studio `~> 7.17` / `v7.17.0`, Accessible `~> 0.71` / `v0.71.0`, Admin `~> 2.34` / `v2.34.1`, Notifications `~> 0.32` / `v0.32.2`, Logs `~> 0.10` / `v0.10.0`, Metrics `~> 0.12` / `v0.12.0`, Orderable `~> 0.12` / `v0.13.0`, Trashable `~> 1.3` / `v1.4.0`, Icons `~> 0.6` / `v0.6.0`, Moveable `~> 6.1` / `v6.2.0`, Root Switchable `~> 0.23` / `v0.23.0`, Cache `~> 0.11` / `v0.11.0`, and FlatPack `~> 0.5` / `v0.5.42`. Admin, Notifications, Orderable, and Cache stay development and dummy pins. Gemspec runtime ranges are unchanged. JSON API routes, auth, and payloads stay the same. Metrics `0.12.0` updates the OpenAPI `from` query description to `Alias for \`start\`. Must match \`start\` when both are sent.`
- Security: lockfile-only dependency updates (action_text-trix 2.1.21, bootsnap 1.27.1, brakeman 8.1.1, crass 1.0.10, image_processing 2.3.4, kamal 2.13.0, nokogiri 1.20.0, puma 8.2.1, rack 3.2.9, rdoc 8.2.0, rubyzip 3.10.2, simplecov 1.3.3, websocket-driver 0.9.2). Dummy `image_processing` pin loosened from `~> 1.2` to `~> 2.0` so the patched 2.x line can resolve. `.ruby-version` moves to `3.3.14`.

### Upgrade notes
- Bump to `1.34.0`. No API migration.
- JSON API routes, auth, and payloads are unchanged.
- Hosts that pin these companion gems should move to the tags above. Gemspec floors stay the same.
- See [UPGRADING.md](UPGRADING.md).

## [1.33.0] - 2026-12-22

### Added
- Admin error notifications for API 5xx responses and unhandled exceptions. The engine registers `:api_server_error` when Recording Studio Notifications `0.32.0` or newer is loaded, then calls `RecordingStudioNotifications.notify_admin`. Sends stay on when request logging is off. `admin_error_notifications_enabled` defaults to true. Handled 4xx exceptions do not notify. Unhandled exceptions report status 500. The emergency API switch 503 does not notify. Repeat failures share a 15-minute UTC idempotency key. The click-through URL uses `RecordingStudioAdmin.screen_path`.

### Changed
- Development and dummy Gemfiles pin Admin `~> 2.34` / `v2.34.0`, Notifications `~> 0.32` / `v0.32.0`, Orderable `~> 0.12` / `v0.12.4`, and FlatPack `~> 0.5` / `v0.5.26`. Admin and Notifications stay optional. A loaded Admin older than `2.34.0` raises. A loaded Notifications older than `0.32.0` raises. Admin mounts no longer take `root_section`. API section pages live at `/sections/:key` under each mount.

### Upgrade notes
- Bump to `1.33.0`. No API migration.
- JSON API routes, auth, and payloads are unchanged.
- If you load Admin, use `2.34.0` or newer and drop `root_section` from `recording_studio_admin_for`. Open an API section at `/sections/:key` under that mount. Saving home widgets needs Orderable `0.12.4` or newer, the Orderable position column, and an `AdminHomeWidget` recordable on the admin root.
- If you load Notifications, use `0.32.0` or newer. Install Notifications migrations if you want the admin inbox to keep these alerts.
- See [UPGRADING.md](UPGRADING.md).

## [1.32.0] - 2026-12-22

### Added
- Operations-only diagnostic endpoints `api_diagnostics.failing_endpoints`, `api_diagnostics.errors`, `api_diagnostics.latency`, `api_diagnostics.recent_requests`, and `api_diagnostics.credentials`. Each is a read-only `GET` on the operations API, needs `view` on the site admin root, and stays off the public API.
- `RecordingStudioApi::McpCopy` registers those five endpoints as MCP tools when Recording Studio MCP is loaded. `McpCopy.tool_names(api: :operations)` also lists the nine `api_requests-*` and `api_keys-*` metric tools. Other APIs get `[]`.
- Optional `api_key` filter on `api_requests.*` metrics so a caller can read one named API.

### Upgrade notes
- Bump to `1.32.0`. No migration.
- Hosts that configure an `operations` API get the diagnostic endpoints automatically. Public routes, auth, and payloads are unchanged.
- To expose the tools on an operations MCP, splat `RecordingStudioApi::McpCopy.tool_names(api: :operations)` into that MCP `include_tools` list. Do not add those names to the public MCP.
- Existing metric queries keep working. Pass `filters: { api_key: "public" }` or `"operations"` only when you want one named API.
- See [UPGRADING.md](UPGRADING.md).

## [1.31.1] - 2026-12-22

### Changed
- Browser screens no longer read `anchor_url` or `close_url`, and page nav no longer renders a Close control. Finish after creating a key opens the API keys screen on the mounted Admin surface, or the engine key list when that surface is not mounted. Finish after rotating a key opens that key. Revoking an admin credential returns to the credentials screen for that API, or the admin dashboard when the Admin surface is not mounted.

### Upgrade notes
- Bump to `1.31.1`. No migration.
- Stop passing `anchor_url` and `close_url` into API screens, forms, and Admin links. Back still returns to the dashboard or key list.
- JSON API routes, auth, and payloads are unchanged.
- See [UPGRADING.md](UPGRADING.md).

## [1.31.0] - 2026-12-16

### Added
- Output types are declared once, on `output_keys` or on a field (`type`, `items`, `properties`, and the other JSON Schema keys the docs publish). Record serializers, REST docs, and `RecordingStudioApi.lookup` read that declaration. Nested arrays and objects use `items` and `properties`.
- `assert_output_schema(recordable_type, operation, count: false)` in `RecordingStudioApi::TestHelpers`. It checks a response against the declared output schema for show, index, create, update, and index `count: true`. A mismatch names the path and the expected and actual types.

### Changed
- `details_schema` is input only. It no longer types response fields. A field `openapi` hash is no longer an output schema. Declare the type on the field.
- A custom relationship types its output keys on `output_keys`. A children relationship uses the child type's output declaration for those keys.

### Upgrade notes
- Bump to `1.31.0`. No migration.
- Move response types off `details_schema` and field `openapi` onto `output_keys` or the field. Keep `details_schema` for create and update input.
- An output field with no type still warns, and still raises in the test environment when `raise_on_untyped_output_fields` is true.
- See [UPGRADING.md](UPGRADING.md).

## [1.30.0] - 2026-12-16

### Fixed
- Index lookup output schema is the list response or the count. The list is `{ resource, type, records, meta }`. `count=true` is `{ total_count }`. `meta` requires `limit`, `sort`, `order`, `has_more`, and `next_pagination_token`. Show, create, update, and destroy stay the record schema. REST docs use the same builder.
- An output field with no declared type is no longer documented as a string. The schema has no `type` and the description `This field is untyped.` Building that schema warns with the recordable type and the field name. A custom relationship declares those types on its `openapi` `details_schema`.

### Added
- `config.raise_on_untyped_output_fields`. When true, an untyped output field raises `ConfigurationError` instead of warning. The default is true in the test environment and false otherwise.

### Upgrade notes
- Bump to `1.30.0`. No migration.
- Index tools and MCP clients should read the list or the count from lookup. A single record schema on index is wrong.
- Declare output field types on `details_schema` or field `openapi`. A missing type used to be published as a string.
- Set `raise_on_untyped_output_fields` to false when a test environment should warn instead of raise. Other environments already warn.
- See [UPGRADING.md](UPGRADING.md).

## [1.29.0] - 2026-12-09

### Added
- `input_contract_for:` on `register_capability_action`. The callable receives `type:` and returns that recordable type's input contract. Return nil to keep the static `input_contract`. A value that does not respond to `call` raises `ConfigurationError`.
- Lookup, the documentation catalog, and OpenAPI use that type's contract. The catalog entry includes the resolved `input_contract`. A per-type request schema replaces merged request properties, so a type does not publish fields it does not accept.
- `RecordingStudioApi.lookup(...).input_contract_for(type)` returns that type's field hash, or nil when the hook is absent or returns nil. The hash has the same shape as `input_contract`.

### Upgrade notes
- Bump to `1.29.0`. No migration. Registrations that omit `input_contract_for:` behave as they did in 1.28.0.
- `returns: :record` and `target: :public_published` are unchanged.
- See [UPGRADING.md](UPGRADING.md) and [docs/input-contract.md](docs/input-contract.md).

## [1.28.0] - 2026-12-08

### Added
- `target: :public_published` on `register_capability_action` and on a recording-scoped `register_endpoint`. A caller can run that action against a kept recording in another root when the type's gem registered a check for that API. The default is unchanged.
- `RecordingStudioApi.register_public_target_check` stores one check per recordable type per API. No check, a false check, a check that raises, the wrong type, a trashed recording, and an unpublished recording are the same 404. A raised check logs the error class.
- `HandlerGuard.resolve_target!` is the lookup `capability!` and `endpoint!` use. MCP calls it instead of copying the rule. The check API is the access grant's API. A different `api:` raises `ArgumentError`. A cross-root target is read-only. `context.public_target?` is true only in that case. The caller's root stays the parent for creates.
- Catalog entries include `target: "public_published"`. OpenAPI operations include `x-target: "public_published"`.

### Upgrade notes
- Bump to `1.28.0`. No migration. Existing registrations behave as they did in 1.27.0.
- Opt in with `target: :public_published` and register a check for the type and API. Do not combine the flag with `owns_scoping: true` or `include_trashed: true`.
- A handler may create the caller's own records. It must not update or destroy the cross-root target. Those writes raise `ActiveRecord::ReadOnlyRecord`.
- `HandlerGuard::Result` now includes `public_target` (false unless the target was resolved outside the caller's root). `ActionContext` and `RegisteredEndpointContext` accept `public_target` and answer `public_target?`.
- See [UPGRADING.md](UPGRADING.md) and [docs/public-published-target.md](docs/public-published-target.md).

## [1.27.0] - 2026-12-08

### Added
- `returns: :record` on `register_capability_action` and `register_endpoint`. Lookup uses that type's record schema instead of `{ type: "object" }`. A named endpoint's documentation catalog entry and OpenAPI 200 response do the same. Pass `recordable_type:` for an endpoint, and pass it to `lookup` for an action. A 200 schema in `openapi:` replaces the record schema. The JSON body is unchanged.
- Capability actions that omit `returns:` keep the record schema in the documentation catalog and in OpenAPI. Their lookup schema stays `{ type: "object" }`.

### Fixed
- A capability action that declares its own 200 `application/json` schema keeps that schema in the documentation catalog and in OpenAPI. Record fields are no longer merged into it. Description, other status codes, parameters, and tags still merge. An action with no 200 schema still uses the record schema.

### Upgrade notes
- Bump to `1.27.0`. No migration.
- Opt in with `returns: :record` where a handler returns the record and clients or MCP should see the record schema.
- OpenAPI and the documentation catalog for an action with a declared 200 schema now match that schema exactly.
- See [UPGRADING.md](UPGRADING.md).

## [1.26.5] - 2026-12-07

### Changed
- Not-found copy no longer says "API scope". `HandlerGuard::MISSING` is `We couldn't find that item, or you don't have access to it.` The parent variant is `We couldn't find that parent, or you don't have access to it.` A scoped lookup still appends the type/id hint after that sentence. Related-item misses use `We couldn't find that related item, or you don't have access to it.`
- A required role other than edit now uses `You need #{role} access to do this.` (admin example: `You need admin access to do this.`). The edit sentence is unchanged: `You only have view access, so you can't change this.`

### Upgrade notes
- Bump to `1.26.5`. No migration. Status codes, error codes, and method names are unchanged.
- Hosts or clients that match the old not-found or generic role-refusal text must update.
- See [UPGRADING.md](UPGRADING.md).

## [1.26.4] - 2026-12-04

### Changed
- A view-only token that tries an edit action now gets `You only have view access, so you can't change this.` instead of `This action needs a grant with the edit role or higher.` REST and MCP both use this string. Admin and other required roles keep the previous sentence.

### Upgrade notes
- Bump to `1.26.4`. No migration.
- Hosts or clients that match the old edit refusal text must update.
- See [UPGRADING.md](UPGRADING.md).

## [1.26.3] - 2026-12-02

### Changed
- The one-time secret on create and rotate is a read-only text field with a copy control. It sits in the first column of a two-column grid. The column is full width below the `md` breakpoint.
- Rotate shows the new client id in a second read-only copy field. The secret field's label is "New client secret".
- Leaving the page clears an input by emptying its value and removing the value attribute. Copy reads that value, so the old secret is not copied after the page is left.

### Upgrade notes
- Bump to `1.26.3`. No migration. The `flat_pack` floor stays `>= 0.1.356`.
- Create and rotate stay `201` with `Cache-Control: no-store`. Do not add `data-turbo="false"`.
- A host that replaced `_secret_reveal_scrubber` and renders an input must clear the input value. `textContent` does not change an input.
- See [UPGRADING.md](UPGRADING.md).

## [1.26.2] - 2026-12-02

### Changed
- Rotate and Revoke on the edit API key page sit in the top-right page actions. They leave the form column. Confirmations stay, and both stay hidden once the key is revoked.
- The one-time secret page after create and rotate stays a `201` HTML response. Turbo Drive 8 renders that body. A `200` with no redirect is refused (`Form responses must redirect to another location`) and the secret never appears.

### Upgrade notes
- Bump to `1.26.2`. No migration.
- Keep treating the HTML create and rotate screens as `201`. A client that requires `200` will not see the secret.
- A host that replaced `access_requests/edit` keeps its own Rotate and Revoke placement.
- See [UPGRADING.md](UPGRADING.md).

## [1.26.1] - 2026-12-01

### Changed
- The new and edit API key forms use a two-column grid. Every field sits in the first column, and the second column stays empty. Below the `md` breakpoint the form is one full-width column.
- Rotate and Revoke on the edit page sit on the trailing edge of that first column, in line with the form.
- The new-key form no longer posts `root_type`. The controller no longer permits it. The requests chart link no longer copies `root_type`.

### Upgrade notes
- Bump to `1.26.1`. No migration.
- Stop posting `api_client[root_type]` when creating a key. The current root still chooses the API.
- See [UPGRADING.md](UPGRADING.md).

## [1.26.0] - 2026-12-01

### Changed
- Each API declares `root_type`, the root recordable type its keys belong to. Every API must set one, including the public API. Two APIs cannot claim the same type. Boot raises `ConfigurationError` when a type is missing or duplicated.
- Creating a key uses the current root. The API is the one bound to that root's type. The API picker, the `api_key` parameter, and `api_management_authorization_required` are gone. Creation is refused when the owner cannot open that root.
- A token is accepted only when its client's access point sits under a root of that API's `root_type` and the human owner of the client still has access to that root.
- The API keys list, show, edit, update, revoke, and rotate stay on the current root. A key from another root is not found. The list says `API keys for <name>`. The admin credentials screen says `Review and revoke API keys.`

### Upgrade notes
- Bump to `1.26.0`. No migration. Remove `api_management_authorization_required`.
- Set `config.root_type` on the public API and `api.root_type` on each named API. A blank `root_type` raises at boot. Use a different root recordable type for each API.
- Stop sending `api:` to `ProvisionApiClient`, `ProvisionAccessRequest`, and `IssueTestCredential`, and stop posting `api_key` when creating a key.
- See [UPGRADING.md](UPGRADING.md).

## [1.25.0] - 2026-11-30

### Added
- `register_recordable_type_api` operations may carry `ui:` the same way endpoints and capability actions do. `RecordingStudioApi.ui_for` and `actions_for_ui` return that widget id. Lookups without `ui:` stay `nil`. Endpoints and capability actions are unchanged. Changing a widget id on reload raises `ConfigurationError` until the process restarts.

### Upgrade notes
- Bump to `1.25.0`. No migration. Existing `operations: %i[index show]` registrations stay the same.
- Pass a widget id on a resource operation when MCP Apps should open a card for that type's show (or another CRUD operation). MCP looks it up with the operation name and `recordable_type:`, not the MCP tool name.
- See [UPGRADING.md](UPGRADING.md).

## [1.24.1] - 2026-11-30

### Fixed
- The Admin API latency widget value is the numeric p95 duration in milliseconds. `metadata[:unit_label]` is `ms` and `metadata[:period_label]` stays `Last 4 weeks`, so Recording Studio Admin can compact the number.

### Upgrade notes
- Bump to `1.24.1`. No migration.
- Read the latency widget unit from `metadata[:unit_label]`. The value is the p95 duration as a number.
- See [UPGRADING.md](UPGRADING.md).

## [1.24.0] - 2026-11-26

### Added
- `owns_scoping: true` is allowed on an id write (`update`, a POST capability action with an edit role, a PATCH endpoint that captures a recording id). Dispatch skips `ScopedRecording.find!` so the handler receives the raw id. The guard still calls `authorize_recording!` on the grant anchor, the same path as an unscoped endpoint. A view-only token is HTTP 403. Nested relationship writes keep grant lookup. `create`, `destroy`, and a POST capability with no `required_role` still raise `ConfigurationError`.

### Upgrade notes
- Bump to `1.24.0`. No migration.
- Pass `owns_scoping: true` on a ticket-style write whose URL id is not the grant-scoped recording id. The handler must load that recording. The engine still authorizes the write role through Accessible before the handler runs.
- See [UPGRADING.md](UPGRADING.md).

## [1.23.0] - 2026-11-26

### Fixed
- A user OAuth token (`authorization_code`) now authorizes as the signed-in user. `AccessGrant#actor` and `#owner` are `authorized_by` when that record is present. If the token still has an `oauth_authorization` and `authorized_by` is missing, those principals stay blank and the write is refused. `authorize!` takes the lower of the token's grant role and `RecordingStudioAccessible.role_for` on that user. Writes use the user as the event actor and keep the API client as `impersonator`. `client_credentials` and API keys with no `authorized_by` are unchanged.

### Upgrade notes
- Bump to `1.23.0`. No migration.
- A delegated token can no longer write above the signed-in user's live Accessible role. Refusals stay HTTP 403 with `This action needs a grant with the <role> role or higher.`
- See [UPGRADING.md](UPGRADING.md).

## [1.22.0] - 2026-11-24

### Added
- A create can opt in to a server-chosen parent. `register_recordable_type_api(..., create_parent: :server, parent_resolver:)` is the built-in create path. `register_resource_handler(type, :create, parent: :server)` is the custom create handler path. `register_capability_action(..., creates: true, parent: :server)` is the same option for a creating capability action. The default is still the caller-supplied `parent_id`.
- When the option is set, the create request schema omits `parent_id`. The documentation catalog endpoint sets `parent` to `"server"`. The generated OpenAPI operation sets `x-parent` to `"server"`. A missing `parent_id` is not an error. A `parent_id` that is still sent is ignored and is left out of the idempotency fingerprint.
- The built-in path calls `parent_resolver` and loads that recording again inside the client's API scope and root. A parent outside that scope is HTTP 404 `not_found`. Registration without `parent_resolver` on the built-in path raises `RecordingStudioApi::ConfigurationError`. A custom create handler receives a nil parent recording and chooses the parent itself.

### Upgrade notes
- Bump to `1.22.0`. No migration. Creates that do not opt in are unchanged.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.7] - 2026-11-23

### Changed
- A scoped lookup that does not find the id still raises `NotFoundError` (HTTP 404 `not_found`). The default message keeps `Resource was not found in this API scope` and adds a generic hint that the id may belong to a different recording than the one this operation acts on, naming only the expected public type. It does not name the actual type of an out-of-scope id. A nested child id that is in the grant but is not a child of that parent uses the same generic hint. A nested child id that is in the grant and the wrong type uses the 1.21.6 type-mismatch wording.
- `AccessGrant#authorize!` still raises `AuthorizationError` (HTTP 403 `forbidden`). The message names the required Accessible role: `This action needs a grant with the admin role or higher.` Validation `error.message` is still `full_messages`. Authorization stays in Accessible.

### Upgrade notes
- Bump to `1.21.7`. No migration. HTTP statuses and error codes are unchanged.
- Clients that matched the exact strings `Resource was not found in this API scope` or `API access grant is not authorized for this capability` must match the new wording instead. Validation `error.message` is unchanged.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.6] - 2026-11-23

### Changed
- A scoped lookup whose id is in the grant but is the wrong recordable type still raises `NotFoundError` (HTTP 404 `not_found`). The message now names the expected public type, the public type of that id when it is in scope, and asks the caller to pass an id of the expected type. An unregistered type still uses the class name. A custom `type_mismatch:` string still wins.

### Upgrade notes
- Bump to `1.21.6`. No migration. HTTP status and error code stay `404` / `not_found`.
- Clients that matched `Resource type does not match Page` must match the new wording instead.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.5] - 2026-11-20

### Changed
- Document create-only inputs as a writable attribute that is also listed in `immutable_fields`. `RecordingStudioApi.lookup` already includes those names on `:create` and omits them on `:update`. Built-in create assigns them. Update ignores them. Put the field on `details_schema` when lookup should advertise a type other than string. There is no separate registration option.

### Upgrade notes
- Bump to `1.21.5`. No migration. Host apps are unchanged.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.4] - 2026-11-19

### Fixed
- A create that is missing `parent_id` names the registered public type (`parent_id is required for PressKit`), not the Ruby class (`RecordingStudioPresskits::PressKit`). The same wording is used when a create has no parent recording. An unregistered type still uses the class name.

### Upgrade notes
- Bump to `1.21.4`. No migration. Create validation still returns HTTP 422.
- Clients that matched the full class name in that error message must match the public type name instead.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.3] - 2026-11-19

### Added
- `RecordingStudioApi.lookup` create and update field hashes copy `enum` and nested `items` / `properties` from `DocumentationCatalog.attributes_schema_for`. Create marks `required` and `allow_blank: false` when `details_schema` lists the field as required (HTTP create rejects a missing Page title). Update always reports `required: false`. `allow_blank` is also false when the field schema has `minLength` of 1 or more. HTTP responses and OpenAPI documents are unchanged.

### Upgrade notes
- Bump to `1.21.3`. No migration. Host apps are unchanged.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.2] - 2026-11-19

### Fixed
- `config.hooks.extend_controller` now applies to `ActionController::API` controllers, including `RecordingStudioApi::ApiController`. The prepare hook only walked `ActionController::Base` descendants. `ActionController::API` does not inherit from `Base`, and those controllers are often loaded after that first prepare, so a rescue registered for `ApiController` never ran on a real API request.

### Upgrade notes
- Bump to `1.21.2`. No migration. Gemspec ranges stay as in `1.21.1`.
- An extension registered for `ApiController` now runs on API requests. Moveable's move conflict rescue returns 409 `conflict` instead of an unhandled 500 when `RecordingStudio::Moveable::Api::Conflict` is raised.
- Compare [v1.21.1...v1.21.2](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.1...v1.21.2).

## [1.21.1] - 2026-11-19

### Changed
- CI starts Redis 7 on port 6379 and sets `REDIS_URL` and `RECORDING_STUDIO_API_RATE_LIMIT_REDIS_URL` to `redis://127.0.0.1:6379/0`, so the idempotency Redis round-trip runs.
- CI passes the existing Actions secret `RAILS_MASTER_KEY` into the gem and dummy test steps. An empty value is unset, so those credential tests keep skipping and the job still passes.

### Upgrade notes
- Bump to `1.21.1`. No migration. Host apps are unchanged.
- See [UPGRADING.md](UPGRADING.md).

## [1.21.0] - 2026-11-19

### Changed
- Development and dummy Gemfiles pin Recording Studio `~> 7.8` / `v7.8.0`, FlatPack `~> 0.2` / `v0.2.0`, Accessible `~> 0.58` / `v0.58.0`, Cache `~> 0.8` / `v0.8.0`, Icons `~> 0.5` / `v0.5.0`, Logs `~> 0.9` / `v0.9.0`, Metrics `~> 0.10` / `v0.10.0`, Moveable `~> 6.1` / `v6.1.0`, Root Switchable `~> 0.17` / `v0.17.0`, and Trashable `~> 1.3` / `v1.3.0`. Admin stays `~> 2.19` / `v2.19.1`. Gemspec ranges are unchanged.

### Upgrade notes
- Bump to `1.21.0`. No migration in this gem. Host apps MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not.
- flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.
- Compare [v1.20.0...v1.21.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.20.0...v1.21.0).

## [1.20.0] - 2026-11-19

### Added
- `register_recordable_type_api` accepts `sensitive:` as operation names (`%i[destroy]`). Those names add to the named API's defaults and do not remove them. Public items default to not sensitive. Items registered only on an operations or other named API stay sensitive for every operation. `register_capability_action` and `register_endpoint` accept `sensitive: true` or `false`. An unknown operation name in `sensitive:` raises `ConfigurationError`. Repeat type registrations still merge with the existing explicit-set rules. The flag is omitted from registration `as_json` dumps and OpenAPI.
- `RecordingStudioApi.lookup(api:, recordable_type:, operation:, action:, endpoint:, version:)` returns the HTTP handler, input contract, output schema, effective sensitive flag, and the named APIs that expose that target. HTTP routes and OpenAPI are unchanged.

### Upgrade notes
- Bump to `1.20.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- Existing registrations keep their defaults. Pass `sensitive:` only when the default is wrong.
- See [UPGRADING.md](UPGRADING.md).

## [1.19.0] - 2026-11-18

### Added
- `IdempotencyStore.fetch` and `write` take an optional `fingerprint:`. `IdempotencyStore.fingerprint(method:, path:, params:)` is the SHA256 of the HTTP method, the path or resource type, and the request body with sorted keys. Headers are not included.
- `RecordingStudioApi::IdempotencyKeyMismatchError` (`idempotency_key_reused`). Built-in create returns 422 with that code and the message "Idempotency key already used with different parameters" when the same key is reused with a different fingerprint, and it does not create a record. The same key and fingerprint still replay. OpenAPI documents that 422 on create endpoints that accept `Idempotency-Key`.
- `Idempotency.replay` accepts `fingerprint:` and passes it to the store. A `creates: true` action hashes `input` and uses that same check. A different input raises `IdempotencyKeyMismatchError`.

### Upgrade notes
- Bump to `1.19.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- A stored entry with no fingerprint still replays for the rest of its 24 hours.
- A `creates: true` action that reused a key with different input now returns `idempotency_key_reused` instead of `invalid_input`.
- See [UPGRADING.md](UPGRADING.md).

## [1.18.0] - 2026-11-18

### Added
- `register_capability_action` and `register_resource_handler` accept `creates: true`. A flagged member action reads `Idempotency-Key`. The same key and the same input return the first response and the same record. A new key runs the action again. The same key with different input returns 422.
- `RecordingStudioApi::Idempotency.replay` is the shared replay entry point. `RecordingStudioApi::Idempotency.client_id` is the client id used in the store key. Pass `action`, `recording_id`, and `input` when replaying an action. Omit `input` for plain create, which still returns the first response when the body differs.
- Flagged actions list the `Idempotency-Key` header in the documentation catalog and OpenAPI.

### Changed
- A registered resource handler for `create` replays `Idempotency-Key` through `Idempotency.replay`. That includes a nested create handler.

### Upgrade notes
- Bump to `1.18.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.17.1] - 2026-11-18

### Changed
- Development and dummy Gemfiles pin Recording Studio `v7.7.2`, FlatPack `v0.1.379`, Accessible `v0.54.1`, Cache `v0.7.1`, Icons `v0.4.2`, Logs `v0.8.2`, Metrics `v0.9.2`, Moveable `v6.0.3`, Root Switchable `v0.16.1`, and Trashable `v1.2.3`. Admin stays `v2.19.0`. Gemspec ranges are unchanged.

### Upgrade notes
- Bump to `1.17.1`. No migration in this gem. Host apps MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations.
- See [UPGRADING.md](UPGRADING.md).

## [1.17.0] - 2026-11-18

### Added
- `default_order:` accepts a named order, `{ name: "position", order: ->(relation, direction) { relation } }`. `direction:` is optional and defaults to `asc`. Clients request that order with `sort=position` and `order=asc` or `order=desc`. The name is an allowed sort value and an OpenAPI `sort` enum entry. `id` breaks ties in the same direction. Omitting `sort` still uses the named order. A column default and an unnamed callable stay as they are.

### Upgrade notes
- Bump to `1.17.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.16.0] - 2026-11-18

### Added
- `register_recordable_type_api` accepts `default_order:`. Pass a column and direction, `{ name: :asc }`, or a callable that takes the authorized relation and returns an ordered relation. A list uses that order when the client omits `sort`. An explicit `sort` still wins. `id` breaks ties. A type that omits `default_order` still sorts by `created_at`.
- `IdempotencyStore` logs one warning the first time a key is stored in a process-local cache (`MemoryStore` or `NullStore`) because Redis is unavailable. Replay is unchanged.

### Upgrade notes
- Bump to `1.16.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.15.0] - 2026-11-18

### Changed
- `AccessGrant#authorize!` reads the owner's role with `RecordingStudioAccessible.role_for` on the recording being checked, including a trashed recording. `role_for` walks that recording and its ancestors. `include_trashed` still decides whether a trashed recording is in scope.
- `AccessManagementPolicy#maximum_assignable_role_for` is that same `role_for`. `can_assign_role?` is an early hint for forms and provisioning: the actor can manage the recording, and Accessible's role ceiling allows the role. `GrantRecordingAccess` and `UpdateRecordingAccess` still refuse a higher role.

### Upgrade notes
- Bump to `1.15.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.50.0`, `< 2.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.14.4] - 2026-11-17

### Removed
- Pre-production migrations that created the mobile OAuth tables, backfilled credential, access-token, and client-access recordings with raw inserts, and created then dropped request-log summary tables.
- `drop_table` calls in `remove_mobile_oauth_from_recording_studio_api`. Those OAuth tables are not created. The migration still removes `oauth_grant_session_id` from request logs and deletes leftover mobile OAuth recordings and events.
- `RecordingStudioApi::Services::BackfillApiRequestLogClassifications` and `recording_studio_api:api_request_logs:backfill_classifications`.
- `config.logs_summaries_enabled`.
- The Logs `aggregatable:` column list on API request logs. Logs screens and jobs read registered aggregations, and this gem registers none.

### Upgrade notes
- Bump to `1.14.4`. No new migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.14.3] - 2026-11-17

### Changed
- Kept checks call `Recording#kept?`. Relation filters stay on `Recording.kept`.
- Root resolution calls `Recording#root_recording_or_self`.
- An Access recording's access point is `parent_recording`.

### Upgrade notes
- Bump to `1.14.3`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.14.2] - 2026-11-17

### Fixed
- API key authentication requires the credential recording to exist and stay kept. `ApiCredential#active_for_authentication?` checks `recording&.kept?`. A trashed or missing credential recording is inactive.

### Upgrade notes
- Bump to `1.14.2`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.14.1] - 2026-11-17

### Fixed
- A root is a recording whose type is declared `root: true` and whose `root_recording_id` is its own id. A parentless recording of any other type is an orphan. Those orphans also store `root_recording_id = id`, so a missing parent is not enough.
- `ApiAccessClientsQuery` root type filters select `root_recording_id = id` and only declared root types.
- `recording_studio_api:provision_admin` uses that same rule, so it does not provision under an orphan.
- The API keys list accepts a root scope only when `Recording#root?` is true. When the single access point is not a root, the subtitle names that access point.

### Upgrade notes
- Bump to `1.14.1`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.14.0] - 2026-11-17

### Changed
- Root checks call Recording Studio. `Recording#root?` decides a root. `root_recording_or_self` resolves the root recording. Token scope uses `RecordingStudio.root_recording_id_for`. A root access point is still labeled by its type. A nested access point is still labeled by its name.
- A `root_type` filter still selects parentless recordings of that type. Core 7.7.0 has no roots scope.
- List `filter`, `q`, and recordable `sort` still join the recordable table in this gem. `recordable_filters` and `recordable_order` are arguments to `recordings_query` on a root. They are not scopes on an authorized relation.

### Upgrade notes
- Bump to `1.14.0`. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.13.0] - 2026-11-17

### Fixed
- Admin API authorization only reads. `ApiAuthorization.authorized?` and `recording_for` no longer create an `AdminApi` row or its recording. A missing recording denies the check. The admin screen returns 403 and names `provision!` and `recording_studio_api:provision_admin`.
- Provision the recording once with `RecordingStudioApi::Admin::ApiAuthorization.provision!`. `bin/rails recording_studio_api:provision_admin` does that for every admin root and every configured API. A second call returns the same recording.
- Saving an API key onto another access point creates a new client there through `ProvisionApiClient`, then revokes the old Access grant and the old client's credentials and access tokens in the same transaction. A refused revoke rolls the move back. The save action is unchanged. The new secret is shown once.

### Upgrade notes
- Bump to `1.13.0`. No migration.
- Run `bin/rails recording_studio_api:provision_admin` once per admin root, or call `provision!`. An authorization check will not create that recording.
- A key moved to another folder is a new client. The old Access grant is revoked with the old secret. Copy the new secret from the confirmation screen.
- See [UPGRADING.md](UPGRADING.md).

## [1.12.0] - 2026-11-17

### Removed
- This gem no longer defines `RecordingStudio::Access`. Boot uses Accessible's model, including its creation guard and recordable name. Create grants with `RecordingStudioAccessible.grant_access`.
- `RecordingStudioApi::AccessPolicy` is gone. `AccessManagementPolicy#authorized_for_root_recording?` is gone.
- Unsalted SHA256 credential and access-token digests are gone. `token_digest_legacy_verify`, rehash-on-use, `TokenDigest.legacy_digest`, and `digest_candidates` are gone. Digests are HMAC-SHA256 with the pepper.
- `RecordingStudioApi::Admin::SelectFilterDefaultPatch` is gone. Select filters use Admin's `default:`.

### Changed
- A missing or invalid `config/recording_studio_api.yml`, and a failure while reading `config.x.recording_studio_api`, raise while the engine loads.
- Actor access lists use `RecordingStudioAccessible.access_grants_for`. Require `recording_studio_accessible` `>= 0.50.0`, `< 2.0`. Development and dummy pins are tag `v0.50.0`.
- `recording_studio_admin` stays optional. Loading a copy older than `2.19.0` raises. Development and dummy Gemfiles pin tag `v2.19.0`. Select filters use that release's `default:`.

### Upgrade notes
- Bump to `1.12.0`. No migration.
- See [UPGRADING.md](UPGRADING.md).

## [1.11.0] - 2026-11-17

### Changed
- `DELETE` follows the recordable type. A type with Trashable enabled is moved to the trash with `recording_studio_trashable_trash!`. Trashable checks permission, writes the events, and includes children. `deleted_via` is `trashed`. The recording stays, so default lists omit it and show returns 404.
- Any other type is destroyed with `Recording#destroy!`. Core refuses a recording that still has children, and the API returns 422 with that message. Core removes that recording's events. The recordable snapshot stays. `deleted_via` is `destroyed`.
- `DELETE` still requires the edit role. It no longer destroys the recordable, and it does not rescue `ActiveRecord::ReadOnlyRecord`.

### Upgrade notes
- Bump to `1.11.0`. No migration.
- Permanent deletion is Trashable's `trashable_purge` action, which requires admin. This gem does not add a second purge route.
- See [UPGRADING.md](UPGRADING.md).

## [1.10.0] - 2026-11-17

### Fixed
- The admin API keys list asks Accessible which recordings the actor can manage. For each workspace from `root_recording_ids_for`, it calls `authorized_recordings` once at `access_management_edit_role` and keeps keys whose access point is in that set. A folder admin sees keys on that folder and its descendants. A sibling folder stays out, including when the actor can view the workspace. A dependent grant follows the manager chain. A workspace admin still sees every key in that workspace. A root scope uses `RecordingStudio.root_recording?`.

### Upgrade notes
- Bump to `1.10.0`. No migration.
- See [UPGRADING.md](UPGRADING.md).

## [1.9.0] - 2026-11-17

### Fixed
- Access management checks the recording. `can_view_recording?` and `can_manage_recording?` call `authorized_for_recording?`, which uses `RecordingStudioAccessible.authorized?`. A folder admin can manage API clients and grants on that folder and its descendants. A sibling folder and the workspace root stay out. A viewer cannot provision. Lists of recordings someone can manage use `authorized_recordings` and `authorized_recording_ids`.

### Upgrade notes
- Bump to `1.9.0`. No migration.
- See [UPGRADING.md](UPGRADING.md).

## [1.8.0] - 2026-11-17

### Fixed
- An unscoped registered endpoint authorizes the key before the handler runs. `HandlerGuard.endpoint!` calls `access_grant.authorize!` on the grant anchor with the endpoint's `authorization_role`. Membership uses the `authorized_recordings` relation for that anchor. The effective role is the lower of the key grant and the owner's current role. A view key is refused on an unscoped write. A key whose owner lost access is refused. The response is the same 403 a collection index uses for that anchor.

### Changed
- A non-GET endpoint with `scope_id: false` must pass `required_role`. Registration raises when it is missing. GET still defaults to `:view`. Every other verb still defaults to `:edit`.

### Upgrade notes
- Bump to `1.8.0`. No migration.
- Users `>= 0.33.0` and Notifications `>= 0.19.3` already declare `required_role` on their `scope_id: false` writes. Older Notifications releases need `required_role: :view` on `mark_read`, `mark_unread`, `archive`, `unarchive`, and PATCH preferences to keep view-key access.
- See [UPGRADING.md](UPGRADING.md).

## [1.7.0] - 2026-11-17

### Changed
- List and relationship collection queries use `authorized_recordings(actor:, root:, scope:)` for the key's owner and grant anchor. The endpoint's scope is passed through, then the keyset, order, and limit run on that relation. A nested anchor is no longer an id list from a descendant walk.
- Require `recording_studio` `>= 7.7.0`, `< 8.0` and `recording_studio_accessible` `>= 0.49.0`, `< 2.0`. Development and dummy pins are core `v7.7.0` and Accessible `v0.49.0`.

### Upgrade notes
- Bump to `1.7.0`. No migration in this gem. Install Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.49.0`, `< 2.0`, and run the core migrations through `7.7.0` (root invariant, then `index_rs_recordings_on_root_created_at_id`).
- Visible ids stay the owner's live access intersected with the grant anchor. `authorize!` is still the lower of the grant role and the owner's role. A key with no owner still sees nothing.
- See [UPGRADING.md](UPGRADING.md).

## [1.6.0] - 2026-11-17

### Added
- `public_name:` on `register_recordable_type_api`. `registration.public_name` is that string, or the class name without its namespace when the argument is blank. `RecordingStudioApi.recordable_type_for_public_name(name, api: :public)` returns the registered type for one named API, or nil. It checks the public name first, then the exact full class name.
- Boot validation raises `ConfigurationError` when one named API has two types with the same public name. The error names both classes and the public name.

### Upgrade notes
- Bump to `1.6.0`. No migration. Payloads, auth, routes, and OpenAPI stay the same.
- Set `public_name:` when two types in the same named API would share a short name. See [UPGRADING.md](UPGRADING.md).

## [1.5.0] - 2026-11-17

### Added
- Registered billing denials render as HTTP 402 in the standard error envelope. Built-in codes are `paywall_locked`, `plan_limit_reached`, `meter_limit_reached`, and `seat_limit_reached`. Hosts and gems add more with `config.register_billing_code`.
- A denial is a denied `RecordingStudio::GateDecision` with a code, or a raised error that `is_a?(RecordingStudio::Denial)`. The response `details` keep `message`, `feature`, `limit`, `fix_path`, and `fixable_by`. Text fields are length-capped strings. `limit` is an integer. `fix_path` is a relative path with a safe character set. Stripe ids are dropped.
- `require "recording_studio_api/test_helpers"` and `assert_billing_denial` for gems and hosts. A denied gate with an unknown or missing code renders 403 with no details. A raised error with an unknown code warns in development and stays on today's 403 or `invalid_input` response.

### Upgrade notes
- Bump to `1.5.0`. No migration. Require `recording_studio` `>= 7.6.0`, `< 8.0`.
- See [UPGRADING.md](UPGRADING.md).

## [1.4.0] - 2026-11-17

### Changed
- Collection and member scope uses Accessible `authorized_recording_ids` for the API key's owner, limited to the grant anchor. A root grant uses that method's fast path (`Recording.within`).
- A token's effective role is the lower of the grant role and the owner's role. When the owner loses access, the token loses it on the next request. A key with no owner sees nothing.
- A kept recording under a trashed ancestor stays in the default scope when the owner can still view it.

### Upgrade notes
- Bump to `1.4.0`. Run the API client owner migration, then Recording Studio `7.4.0`'s recordings index migration.
- Set `owner` on each existing API client to the person whose access the key should follow.
- Require `recording_studio` `>= 7.4.0`, `< 8.0` and `recording_studio_accessible` `>= 0.46.0`, `< 2.0`. Development is pinned to Accessible `0.47.0`. That release returns the same ids. A child grant walks the seeded subtree.
- Conditional GET stays out. A freshness aggregate on a root still scans the matching rows. That scan costs more than the index read of one page, so an ETag check is not cheaper than returning the page.
- See [UPGRADING.md](UPGRADING.md).

## [1.3.0] - 2026-11-16

### Changed
- List `meta.total_count` is omitted unless the request passes `include_total=true`. `count=true` still returns only `{ total_count }`.
- Included child collections load from the current page's recording ids. Each parent returns at most 100 children, or the relationship `limit` when that is lower.

### Upgrade notes
- Bump to `1.3.0`. No migration.
- Clients that read `meta.total_count` on every list pass `include_total=true`.
- Included relationships never return more than 100 children per parent.
- See [UPGRADING.md](UPGRADING.md).

## [1.2.2] - 2026-11-16

### Fixed
- Member actions authorize before the input contract runs. A token in the same workspace that lacks the action's role gets 403. The contract does not run, so host contract code does not see that input. Route keys (`api_key`, `api_version`, `member_action`) are omitted before that contract on both the capability action and the per-type handler.
- A disabled member action is checked after the recording is found and before `authorize!`. A token that would get 404 or 403 gets that response. An authorized token still gets `unsupported_action`.

### Upgrade notes
- Bump to `1.2.2`. No migration. Routes stay the same.
- `HandlerGuard.capability!` order is lookup, optional `before_authorize`, `authorize!`, then the block. An `owns_scoping` read still yields nil and skips lookup, `before_authorize`, and `authorize!`. See [UPGRADING.md](UPGRADING.md).

## [1.2.1] - 2026-11-16

### Changed
- Runtime Recording Studio and Flatpack gemspec ranges use the tested floor and a major cap. `flat_pack` is `>= 0.1.356`, `< 2.0`. Accessible, Logs, and Metrics caps are `< 2.0`. Moveable is `>= 5.0`, `< 7.0`. Core stays `>= 7.1.0`, `< 8.0`. Trashable stays `>= 0.17.0`, `< 2.0`.

### Upgrade notes
- Bump to `1.2.1`. No migration. Payloads, auth, and routes stay the same.
- Development and dummy Gemfiles still check out the same tags. See [UPGRADING.md](UPGRADING.md).

## [1.2.0] - 2026-11-16

### Added
- `RecordingStudioApi::HandlerGuard` scopes and authorizes a recording before a custom resource handler, capability action, or registered endpoint runs. REST controllers call it. A dispatcher that runs those handlers itself calls the same methods. `resource!`, `capability!`, and `endpoint!` return `recording` and `parent_recording`. They raise `NotFoundError` and `AuthorizationError` the same way those REST routes do.

### Upgrade notes
- Bump to `1.2.0`. No migration. REST payloads, auth, and routes stay the same.
- Call `HandlerGuard` before a handler you dispatch yourself. Nested relationship handlers stay in `RelationshipResourcesController`. See [UPGRADING.md](UPGRADING.md).

## [1.1.1] - 2026-11-16

### Fixed
- Request completion clears the admin credential query cache only when Recording Studio Admin is loaded. Hosts without that gem no longer rescue and log a missing constant on every request.
- Eager load declares `RecordingStudioApi::AdminApi` only when a configured admin root class is loaded. Hosts without that root no longer clear `admin_root_recordable_type_names` or register the type themselves.

### Upgrade notes
- Bump to `1.1.1`. No migration.
- Delete workarounds that set `admin_root_recordable_type_names` to `[]` and add `RecordingStudioApi::AdminApi` to `recordable_types` only to satisfy eager load. With no admin root class loaded, API does not declare or register `AdminApi`. Leaving it in `recordable_types` without a declaration fails `validate_recordable_declarations!`.
- See [UPGRADING.md](UPGRADING.md).

## [1.1.0] - 2026-11-16

### Added
- `trashed_semantics: :restore` or `:destroy` on `register_capability_action`, `register_resource_handler`, and `register_endpoint`. A custom-named POST can pass `include_trashed: true` when it declares that. Registration rejects the declaration on a GET, with `required_role: :view`, and with `owns_scoping: true`. Dispatch checks the effective role again. The lookup still uses `ScopedRecording` and `authorize!`, and the role must be `:edit` or higher.

### Changed
- `recording_studio_trashable` is `>= 0.17.0`, `< 2.0`.

### Upgrade notes
- Bump to `1.1.0`. No migration. Payloads, auth, and routes for existing registrations stay the same.
- Trashable `trashable_restore` passes `trashed_semantics: :restore` and `required_role: :edit`. `trashable_purge` passes `trashed_semantics: :destroy` and `required_role: :admin`. Pass the same declaration on the resource handler. Register the capability action first. See [UPGRADING.md](UPGRADING.md).

## [1.0.0] - 2026-11-16

### Changed
- Services inherit `RecordingStudio::Services::BaseService`. `call` still returns `RecordingStudio::Services::BaseService::Result`.
- `before_service`, `after_service`, and `around_service` run on `RecordingStudio.configuration.hooks`.
- Issued tokens, refresh tokens, authorization codes, client secrets, and credential records are left out of those hook payloads. The caller still receives them.
- A registered Core `around_service` hook wraps API authentication. A hook that raises returns 500 and fails closed.
- `RecordingStudioApi.configuration.hooks` is a `RecordingStudio::Hooks` instance for lifecycle hooks and model or controller extensions.

### Removed
- `RecordingStudioApi::Hooks` and `RecordingStudioApi::Services::BaseService`.

### Upgrade notes
- Bump to `1.0.0`. No migration in this gem.
- Require `recording_studio` `>= 7.1.0`, `< 8.0` (tag `v7.1.0`).
- See [UPGRADING.md](UPGRADING.md).

## [0.26.0] - 2026-11-16

### Fixed
- Registered handlers no longer run for a route id outside the token's scope.
  Resource, member, nested, and registered-endpoint handlers resolve that id
  through `accessible_recordings` before the handler runs. A foreign id, a
  wrong type, or a trashed recording returns 404. The handler does not run.
- The root fallback in member-handler authorization is gone. A missing member
  id is 404, not a check against the token's root.
- This gem calls `access_grant.authorize!` on the resolved recording.
  `index` and `show` require `:view`. `create`, `update`, and `destroy`
  require `:edit`. A member action keeps its `required_role`. A registered
  endpoint uses `:view` for GET and `:edit` for every other verb.
- A nested index or create scopes `parent_id` from the route. A flat create
  does not scope `parent_id` from the body. Move destinations and other body
  ids stay the handler's job.

### Added
- `include_trashed: true` on `register_resource_handler`,
  `register_capability_action`, and `register_endpoint`. The route lookup
  and `authorize!` include trashed recordings. The default is kept
  recordings only.
- `owns_scoping: true` skips that lookup and `authorize!` only for a GET,
  or built-in index or show, whose effective role is `:view`. A POST with
  `required_role: :view` is rejected. Dispatch checks the effective role
  again. Support uses it for public published help pages. There is no
  write opt-out.
- `include_trashed: true` is rejected unless the action is a read, restore,
  or destroy.
- `recordable_type:` on `register_endpoint`. A path `:id` or `:recording_id`
  is scoped to that type. Registration raises when the path captures one of
  those ids and `recordable_type` is missing. Pass `scope_id: false` when
  the capture is not a recording.
- `required_role:` on `register_endpoint`. GET defaults to `:view`. Every
  other verb defaults to `:edit`.
- Registered nested handlers call `authorize_relationship!` before the
  handler runs.
- Handler contexts now include the resolved `recording` and, on nested
  routes, `parent_recording`. `id`, `parent_id`, `relationship_id`, and
  `params` stay set.

### Upgrade notes
- Read `context.recording` or `context.parent_recording`. Do not load a
  route id with `Recording.find`.
- A handler that previously loaded an arbitrary id now gets 404 before it
  runs. Commentable destroy passes `include_trashed: true` on the destroy
  action. Trashable's custom POST names cannot until 1.1.0. Support public
  reads pass `owns_scoping: true`.
  Support operations writes now 404 outside the token. There is no write
  opt-out.
- An endpoint whose `:id` or `:recording_id` is a recording passes
  `recordable_type:`. Pass `scope_id: false` when the capture is not a
  recording.
- Bump to `0.26.0`. No migration in this gem.

## [0.25.0] - 2026-11-16

### Fixed
- Rejected bearer tokens count on an IP limit. The failed-authentication limit defaults to 20 requests in 60 seconds. A request with no token still counts on the unauthenticated IP limit. A token that authenticates skips both IP limits.
- `api_read` and `api_write` stay limited when Redis is unavailable. The HTTP limiter counts them on a per-process window, logs that fallback, and reports it. OAuth, unauthenticated IP, and failed-authentication limits still fail closed.

### Upgrade notes
- Bump to `0.25.0`. No migration in this gem.
- New settings and defaults are `rate_limit_api_failed_auth_enabled` true, `rate_limit_api_failed_auth_requests` 20, and `rate_limit_api_failed_auth_period_seconds` 60. A named API inherits them from the public configuration and can override them on its definition.
- `rate_limit_fail_closed_buckets` defaults to `%w[oauth api_pre_auth api_failed_auth]`. The previous `api` entry matched no bucket. An initializer that still lists `api` keeps the in-process fallback for read and write. `api_failed_auth` fails closed when `rate_limit_fail_closed` is true, even if the host list omits that name.
- While Redis is down, each process enforces its own read and write limit. Set `config.action_dispatch.trusted_proxies` to the proxies the host runs. The IP buckets use `request.remote_ip`.

## [0.24.1] - 2026-11-16

### Changed
- `AccessGrant#accessible_recordings` filters through the accessible-recording subquery, so the id list stays in the database. `accessible_recording_ids` still returns the same ids.
- List responses preload each row's recordable before serialization. The JSON body is unchanged.
- `meta.total_count` uses `COUNT(*)` when the list query has no join, no eager load, no referenced include, no custom `FROM`, and is not already distinct. Search, attribute filters, and any other join still use `COUNT(DISTINCT id)`.

### Upgrade notes
- Bump to `0.24.1`. No migration in this gem.
- No request or response change.
- Callers of `accessible_recordings` still receive the same recordings. Callers of `accessible_recording_ids` still receive the id list.

## [0.24.0] - 2026-11-15

### Changed
- Require `recording_studio` `>= 7.0`, `< 8.0`. Development and dummy Gemfiles pin tag `v7.0.0`.
- Runtime dependencies use an open lower bound and a cap: Accessible `>= 0.44.0`, `< 1.0`; Logs `>= 0.8.0`, `< 1.0`; Metrics `>= 0.9.0`, `< 1.0`; Moveable `>= 5.0`, `< 6.0`; Trashable `>= 0.17.0`, `< 1.0`.
- Development and dummy pins that accept core 7: Accessible `v0.44.0`, Trashable `v0.17.0`, Root Switchable `v0.16.0`, Moveable `v5.0.0`, Admin `v2.16.0`, Metrics `v0.9.0`, and Logs `v0.8.0`. Icons stay `v0.2.1`. Cache stays `v0.6.3`. FlatPack stays `v0.1.356`.
- The dummy metrics setup creates an admin root with `RecordingStudio.create_root_recording!(recordable, actor:)`. `root_recording_for` only finds a root.
- The dummy `authorize_write` callback checks the actor and the action. The dummy does not set `allow_unauthorized_writes`.
- Site metrics authorize through `RecordingStudioAccessible.admin_root`. The dummy names that root with `config.admin_root_resolver`. `RecordingStudioAdmin` `site_admin_recording_resolver` is gone.

### Upgrade notes
- Bump to `0.24.0`. No migration in this gem.
- Require Recording Studio `>= 7.0`, `< 8.0` (tag `v7.0.0`), Accessible `>= 0.44.0`, `< 1.0` (tag `v0.44.0`), Logs `>= 0.8.0`, `< 1.0` (tag `v0.8.0`), Metrics `>= 0.9.0`, `< 1.0` (tag `v0.9.0`), Moveable `>= 5.0`, `< 6.0` (tag `v5.0.0`), and Trashable `>= 0.17.0`, `< 1.0` (tag `v0.17.0`). Keep `require "recording_studio_trashable/query"`.
- `RecordingStudio.root_recording_for` only finds a root and returns nil when there is none. Create a root with `RecordingStudio.create_root_recording!(recordable, actor:)`. API creates still need a parent and still go through `Recording#record`.
- Set `config.authorize_write`. Do not set `allow_unauthorized_writes`.
- Moveable `move_to!` still takes `new_parent:`, `actor:`, and `metadata:`, and still locks with `RecordingStudio.lock_for_move!`. This gem does not call `move_to!`. The registered move action is still Moveable's handler. Core raises `SlotTaken` from that lock only when the moved type is a declared single child. This gem does not declare one.
- Set `RecordingStudioAccessible` `config.admin_root_resolver` to the site admin root. Site metrics call `RecordingStudioAccessible.admin_root`. Do not set `site_admin_recording_resolver`.

## [0.23.4] - 2026-11-14

### Changed
- Kept-recording filters use `Recording.kept` and `RecordingStudio.kept_sql`.
  `include_trashed: true` still includes trashed rows. A trashed recording
  authorized that way is still checked through its kept parent.
- Runtime dependency `recording_studio` is `>= 6.14.0`. Development and
  dummy Gemfiles pin tag `v6.14.0`.
- Runtime dependency `recording_studio_trashable` is `>= 0.16.0`.
  Development and dummy Gemfiles pin tag `v0.16.0`. The query-only require
  stays `recording_studio_trashable/query`.
- Runtime dependency `recording_studio_accessible` is `>= 0.42.0`.
  Development and dummy Gemfiles pin tag `v0.42.0`.

### Upgrade notes
- Bump to `0.23.4`. No migration in this gem.
- Require Recording Studio `>= 6.14.0`, Trashable `>= 0.16.0`, and
  Accessible `>= 0.42.0`. Accessible `0.41.0` and earlier still call
  `recording_studio_trashable_kept_sql`, which Trashable `0.16.0` removed.
  `recording_studio_trashable_kept_sql`, `recording_studio_trashable_active`,
  `recording_studio_trashable_including_trashed`, and
  `recording_studio_trashable_trashed_sql` are gone. Call `Recording.kept`
  or `RecordingStudio.kept_sql`.
- Copy core migration
  `20261114090000_add_root_recording_id_to_recording_studio_events` when
  the host events table has no `root_recording_id`.

## [0.23.3] - 2026-11-14

### Changed
- The v1 resources controller no longer keeps unused private helpers for
  destroy, method dispatch, and capability actions. Member actions stay on
  the member actions controller. Destroy stays on the resource operation.

### Upgrade notes
- Bump to `0.23.3`. No host migration.
- No public API change. The removed methods were private and had no callers.

## [0.23.2] - 2026-11-14

### Fixed
- Resource create goes through `Recording#record` on the parent's root
  recording. The write records the same actor, impersonator, and metadata
  as an update, and it runs core's write authorisation, record hooks, and
  the created event. Idempotency and parent checks stay in place.
- A create with no parent recording is rejected. Core's `root_recording_for`
  inserts a root row without that record flow, so the API does not use it.
- Editing an API client's role calls `UpdateRecordingAccess` with the
  manager actor. Moving the access point grants a new access recording,
  re-links the API client, and revokes the old access in one transaction.
  A refused grant or revoke rolls the change back and shows the service
  error on the form. The move voids dependent grants on the old access.
  The API client name and credential expiry stay on this gem's tables.

### Upgrade notes
- Bump to `0.23.2`. No host migration.
- Create requests need a parent recording. A root type with no parent id
  still uses the caller's access scope when that scope is a legal parent.
  A create with no parent at all returns an input error.
- Role and access-point edits now require Accessible to accept the grant,
  update, or revoke. A refusal is shown on the edit form and nothing is saved.

## [0.23.1] - 2026-11-13

### Fixed
- OpenAPI content-type overrides merge into the generated string key. A
  registration symbolizes `application/json`, and the document keeps that
  name as a string. Both keys now collapse, so the schema and the examples
  stay together and the JSON encoder can write the document.

### Upgrade notes
- Bump to `0.23.1`. No host migration.
- Hosts that pass `application/json` examples on a recordable `openapi:`
  hash keep those examples next to the generated schema. The document
  encodes as one content type.

## [0.23.0] - 2026-11-13

### Added
- `register_capability_action` accepts optional `openapi_for:`. The callable
  receives `type:` and `action:` and returns a Hash (or nil). When the
  catalog builds each type's capability-action entry, present keys from that
  Hash overlay the registered `openapi:` hash. Missing or nil keys keep the
  global title, summary, description, and other OpenAPI fields. OpenAPI and
  the MCP documentation catalog both use that merged hash.

### Upgrade notes
- Bump to `0.23.0`. No host migration.
- Addon gems that already keep per-type OpenAPI copy should pass
  `openapi_for:` when they register the action. The callable must accept
  `type:` and `action:` keywords. Return only the keys that change, or the
  full document; nil values are skipped.
- Types without an overlay keep the global `openapi:` hash.

## [0.22.1] - 2026-11-13

### Added
- `RecordingStudioApi::RateLimit` is the shared fixed-window counter.
  `check` builds the key, increments it, and returns whether the call is
  allowed, plus the count, limit, remaining, retry-after, and reset time.
  `key` builds the counter key. `limits` reads the configured window for a
  policy. The HTTP limiter uses this same counter.
- `RateLimit.check` takes `fail_closed:`. It must be nil, true, or false.
  nil reads `config.rate_limit_check_fail_closed`, which must be true or
  false and defaults to false. When it is true and Redis is missing, or a
  Redis or connection error is raised, `check` logs a warning, resets the
  shared client, and returns a limited decision (`allowed?` false, `count`
  0, `remaining` 0). Other errors propagate. A limit or period that is not
  positive still returns nil. The HTTP limiter passes `fail_closed: false`,
  so this setting does not change request limiting. It is separate from
  `rate_limit_fail_closed`, which stays the HTTP limiter's bucket policy.

### Deprecated
- `RecordingStudioApi::Concerns::RateLimiting::RATE_LIMIT_INCR_EXPIRE_SCRIPT`
  remains as an alias of `RecordingStudioApi::RateLimit::INCR_EXPIRE_SCRIPT`.
  Call `RateLimit.check` instead of evaluating the script.

### Upgrade notes
- Bump to `0.22.1`. No host migration.
- Redis keys stay `{namespace}:{kind}:{identifier}:{window}`. The default
  namespace is still `recording_studio_api`. Existing counters keep working.
- Gems that copied the private key layout or Redis script should call
  `RecordingStudioApi::RateLimit.check` instead. The old script constant
  still resolves.
- `check` returns nil when Redis is missing and fail closed is off. That
  nil means the counter did not move. Allow the call, or reject it, in the
  caller. Set `fail_closed: true` or `config.rate_limit_check_fail_closed`
  when a missing Redis should count as limited. The default is false, so
  current callers keep the nil result.

## [0.22.0] - 2026-11-13

### Added
- Generated OpenAPI path parameters for `register_endpoint` take
  `description` and other documentation keys from a matching
  `openapi: { parameters: [...] }` entry (`name` plus `in: "path"`).
  The document lists each path parameter once. Query and header
  parameters still append.

### Upgrade notes
- Bump to `0.22.0`. No host migration.
- Describe a path token by passing `openapi: { parameters: [{ name:,
  in: "path", description: }] }`. `name`, `in`, and `required` on that
  entry do not replace the generated path parameter. MCP already reads
  `openapi_path_parameters[:description]`.

## [0.21.4] - 2026-11-12

### Fixed
- Stop shipping a copy of Admin's `screens/_filter_fields` and stop
  prepending this gem's view path onto Admin's ScreensController. Admin
  screens render Admin's own partial, so host gems keep Admin's filter
  labels and options.
- Credential and request select filters omit `placeholder: nil`, so Admin
  v2.13.0 shows each filter's `blank_label` (All roots, All root types,
  All API clients, All API keys).

### Upgrade notes
- Bump to `0.21.4`. No host migration.
- Development and dummy Gemfiles pin Admin `v2.13.0`.
- Admin screen filters follow the host's `recording_studio_admin` version.
  This gem no longer replaces that partial. Hosts that mount Admin should
  use Admin `v2.13.0` so `blank_label` wins over a missing placeholder.

## [0.21.3] - 2026-11-12

### Changed
- Admin date-range filters use the Admin v2.11.0 preset list. Last 30 days
  and Last 4 weeks show on every Admin screen, because this override
  replaces Admin's partial. The picker posts `date_range_preset` through
  Flatpack `preset_name`. Select filters still accept callable options,
  Hash and Array options, `blank_label`, `humanize_options: false`, and
  `placeholder:` including `nil`. A filter that omits `placeholder:` shows
  All.

### Upgrade notes
- Bump to `0.21.3`. No host migration.
- Development and dummy Gemfiles pin Admin `v2.11.0`.
- Hosts that mount Admin should use Admin `v2.11.0` so `last_4_weeks` stays
  the 27-day window. The 0.18.1 four-week mismatch does not apply at that
  pin.

## [0.21.2] - 2026-11-12

### Fixed
- Create idempotency and index pagination no longer call `api_client.id`
  when the access grant has an actor and no API client. In-process callers
  such as MCP tools can create with an `Idempotency-Key` and list resources.
  Requests that include an API client keep the same idempotency and cursor
  keys as before.

### Upgrade notes
- Bump to `0.21.2`. No host migration.
- API-client idempotency keys stay
  `{namespace}:idempotency:{api}:{api_client.id}:{digest}`. Pagination cursors
  for those requests stay scoped to `client:{api_client.id}`.
- A grant with no API client uses `actor:{ActorType}:{actor id}` as the
  idempotency client slot and as the pagination scope. Storage looks like
  `{namespace}:idempotency:{api}:actor:User:<uuid>:{digest}`. The cursor
  scope is `actor:User:<uuid>`. Actor type is the record's polymorphic name.
  Existing client keys and cursors stay valid.
- A request with neither an API client nor an actor raises
  `AuthorizationError`. Idempotency is not skipped, and list cursors do not
  fall back to a shared anonymous scope.

## [0.21.1] - 2026-11-11

### Fixed
- On a read-only API, the index/show default applies only to a type's first
  registration. A later call without operations keeps the established set
  instead of raising.

### Upgrade notes
- Bump to `0.21.1`. No host migration.
- Addon gems can attach OpenAPI tags on a later
  `register_recordable_type_api` without re-sending operations. Authorization
  is unchanged.

## [0.21.0] - 2026-11-11

### Added
- `RecordingStudioApi::RequestPayload.call(context)` reads the request body
  the same way builtin resource operations do: `request_params` when present,
  otherwise `params`, then `to_unsafe_h` or `to_h`. Addon gems can call this
  instead of copying that lookup. An empty `request_params` hash is used as
  the body; it does not fall back to `params`.
- `RecordingStudioApi::InvalidParentInput.call(message, recordable_type:)`
  builds the same `InvalidActionInputError` builtin create uses for a
  disallowed parent (`parent_id`, type `:invalid`). Addon gems can raise it
  instead of copying that detail.

### Upgrade notes
- Bump to `0.21.0`. No host migration.
- Builtin resource operations still use the same payload. Call
  `RecordingStudioApi::RequestPayload.call(context)` from addon handlers that
  previously duplicated it.

## [0.20.0] - 2026-11-11

### Changed
- Builtin resource updates now write as `access_grant.actor` (the signed-in
  user on an OAuth user token). Host `authorize_write` policies that call
  Accessible on that actor see the person, not the OAuth app. The API client
  is stored as Recording Studio's event `impersonator` when it is not the
  write actor, so history can show the user via the app. `authorized_by`
  metadata and token scopes are unchanged.
- A `client_credentials` grant with no user still writes as the API client
  and does not set an impersonator, including when the request's API client
  class is a different Ruby class for the same `api_clients` row.
- Create and destroy still authorize through `AccessGrant` (the signed-in
  user or client on that grant) before they insert or delete. They do not
  call `record!` / `revise`, so they do not pass an event actor or
  impersonator.

### Upgrade notes
- Bump to `0.20.0`. No host migration.
- OAuth user writes that previously stored the OAuth app as `Event#actor`
  now store the access-grant actor there and the app as `Event#impersonator`.
- Host write policies that check Accessible against the event actor now
  match the signed-in user's role. An app cannot do more than that user
  can. `client_credentials` with no user is unchanged.

## [0.19.0] - 2026-11-10

### Added
- Member capability actions registered with a `capability:` (for example
  `:movable`) are offered and routable on every API-registered type that
  declares that Recording Studio capability, even when the type's explicit
  `capability_actions` list does not name them. OpenAPI, Scalar, and
  `capability_actions_for` include those auto-enabled actions. Authorization
  is unchanged: `required_role` and handler checks still run.
- `auto_capability_actions:` on `register_recordable_type_api` defaults to
  `true`. Set it to `false` to treat that type's `capability_actions` list as
  an allowlist again.
- Explicit `capability_actions` lists still enable named extra member actions
  the same way. Conflicting supplied lists still raise on registry merge.

### Upgrade notes
- Bump to `0.19.0`. No host migration.
- Capability-owner gems register the action once with
  `RecordingStudioApi.register_capability_action(:move, capability: :movable, ...)`.
  Type gems do not repeat those names in `capability_actions`.
- A type that has a mixin for UI but should not expose that mixin’s API
  actions can set `auto_capability_actions: false`. Then only names in
  `capability_actions` are offered. Listing a name is still valid. Member
  actions whose capability is not on the type stay unavailable via
  `applicable_to?`.

## [0.18.6] - 2026-11-10

### Security
- Member actions that dispatch a registered `resource_handler` now run the
  same `authorize_action!` required-role check as shared capability handlers.
  A client below the action's required role receives 403 instead of skipping
  that check.

### Upgrade notes
- Bump to `0.18.6`. No host migration.
- Handler-backed member actions now 403 when the access grant is below the
  action's required role, matching the shared handler path.

## [0.18.5] - 2026-11-09

### Changed
- Generated OpenAPI summaries and descriptions for standard resource
  operations now say what the endpoint returns, list registered fields,
  filters, `include` values, pagination, `count=true`, create idempotency, and
  permanent delete. Index and show say results are scoped to caller access.
  Create and update say they require edit access. Per-action `openapi`
  `summary` and `description` still replace the generated text.
- Resource `openapi` `parameters` overrides add to the built-in parameters
  and win on the same `name` + `in` (a blank `in` matches query). They can no
  longer remove built-ins: `parameters: []` keeps pagination, filters, and
  `include`.
- Operation metadata may pass through `deprecated` and `externalDocs`.
- Registrations may set `openapi: { tag: { group: "..." } }`. When any
  registration does, the document emits `x-tagGroups` for Scalar nested
  sections. Ungrouped tags share one group named `API`, listed first. Named
  groups follow. No group declarations omits `x-tagGroups`.
- Scalar docs `customCss` indents tag items 12px under each `x-tagGroups`
  sidebar header (`.group/sidebar-section > ul`). Headers stay flush. Nested
  operations keep Scalar's own indent relative to their tag.

### Upgrade notes
- Bump to `0.18.5`. No host migration. Runtime API request and response
  behaviour is unchanged.
- A registration `parameters` override now adds to the built-in params and
  can no longer remove them (`parameters: []` keeps them).
- Scalar copy for generated CRUD operations is richer. Hosts that snapshot
  OpenAPI JSON should refresh those snapshots. Existing per-action `openapi`
  `summary` and `description` still win.

## [0.18.4] - 2026-11-05

### Changed
- Dummy app and tests set `authorize_write` and explicit actors; no lib change.

## [0.18.3] - 2026-11-04

### Security
- Lockfiles stay on `view_component` 4.22.0 (`>= 4.14`, `< 5`) so
  GHSA-8qw7-6phv-7q6p (`view_component` `<= 4.13.0`) stays patched. Flatpack
  stays `v0.1.341`.

### Upgrade notes
- Bump to `0.18.3`. No host migration.
- Keep `view_component` at `>= 4.14`, `< 5`. Do not stay on `4.12.x`.

## [0.18.2] - 2026-11-04

### Changed
- Development and dummy Gemfiles pin Recording Studio `v6.3.0`, Accessible
  `v0.24.0`, Logs `v0.7.3`, Metrics `v0.7.2`, Trashable `v0.12.2`, Moveable
  `v4.1.0`, Root Switchable `v0.11.4`, Cache `v0.6.2`, and Icons `v0.2.0`.
  Admin stays `v2.7.0`. Flatpack stays `v0.1.341`. Gemspec floors are
  unchanged.

### Upgrade notes
- Bump to `0.18.2`. No host migration.
- Refresh companion GitHub tags to match the development Gemfile. Admin and
  Flatpack pins are unchanged.

## [0.18.1] - 2026-11-03

### Changed
- `flat_pack` is `>= 0.1.341`. Development and dummy Gemfiles pin GitHub tag
  `v0.1.341`.
- Legacy API logs date-range filter submits on FlatPack Apply `change` through
  `flat-pack--auto-submit` only. The dummy click hook is gone so Apply does not
  double-submit.
- Admin `_filter_fields` still posts `date_range_preset` with a hidden field.
  FlatPack `preset_name:` only fills that field when start and end match a
  picker preset. Admin `last_4_weeks` is a four-week duration, not the picker's
  named 27-day `last_4_weeks`.

### Upgrade notes
- Bump to `0.18.1`. No host migration.
- Pin Flatpack `v0.1.341` (`>= 0.1.341`). Reload kit JavaScript. Do not rebuild
  Tailwind. Do not rerun the install generator.

## [0.18.0] - 2026-10-27

### Changed
- `recording_studio_moveable` is a runtime dependency (`~> 4.0`). Development
  and dummy Gemfiles pin GitHub tag `v4.0.1`.
- Default `:move` capability action uses Moveable's
  `RecordingStudio::Moveable::Api::MoveRecording` handler and registration.
  `RecordingStudioApi::Services::MoveRecording` is gone.

### Upgrade notes
- Bump to `0.18.0`. No host migration.
- Pin Moveable `v4.0.1` (`~> 4.0`). Hosts that already had Moveable as a
  companion gem should move the pin to `v4.0.1`.
- Do not call `RecordingStudioApi::Services::MoveRecording`. Move HTTP and
  MCP actions still live at `POST .../actions/move` with `parent_id`,
  `destination_id`, or `new_parent_id`.
- Moveable v4 layout/nav breaking changes apply only to Moveable's own
  screens, not this gem's HTTP API.
- API-visible move differences from Moveable's handler: a missing destination
  is `unsupported_action` (`parent_id is required for move`) instead of
  `invalid_input`. OAuth move events stamp `authorized_by_type` /
  `authorized_by_id` via Moveable `>= 4.0.1` (`context.with_authorized_by`).

## [0.17.1] - 2026-10-27

### Changed
- Development and dummy Gemfiles pin `flat_pack` to GitHub tag `v0.1.320`,
  `recording_studio_accessible` to `v0.22.1`, `recording_studio_trashable`
  to `v0.12.0`, and `recording_studio_root_switchable` to `v0.11.0`.
  Development/test also pin `recording_studio_cache` to `v0.6.0`. Gemspec
  floors are unchanged (`flat_pack >= 0.1.315`,
  `recording_studio_accessible ~> 0.11`, `recording_studio_trashable ~> 0.10`).
- Dummy copies Accessible access-request migrations.

### Upgrade notes
- Bump to `0.17.1`. No host migration.
- Pin Flatpack `v0.1.320`, Accessible `v0.22.1`, Trashable `v0.12.0`,
  Root Switchable `v0.11.0`, and Cache `v0.6.0` (development/test git pin;
  not a gemspec dependency).
- Dummy only: it copies Accessible access-request migrations. Host apps
  do not need `rails generate recording_studio_accessible:migrations`
  from this bump.

## [0.17.0] - 2026-10-27

### Changed
- `recording_studio` is `>= 6.1.0`. Development and dummy Gemfiles pin GitHub tag `v6.1.0`.
- `flat_pack` is `>= 0.1.315`. Development and dummy Gemfiles pin commit `1fcbafe94f8eb118f0a22182f63f5110fcc97a56` (`0.1.319`).
- `view_component` is `>= 4.14, < 5`.
- Development and dummy Gemfiles pin `recording_studio_admin` to GitHub tag `v2.7.0`. The dummy admin initializer sets `config.layout` (`config.engine_layout` is gone).
- Engine and dummy screens use `recording_studio_layout` and `config.layout`. `UsesDefaultLayout` and hardcoded `layout "recording_studio/default_layout"` are gone.
- Page headings come from `content_for :title` and `content_for :subtitle`. Back and close use `flat_pack_page_nav`. Page actions use `register_page_nav` or `recording_studio_page_nav_right`.

### Upgrade notes
- Bump to `0.17.0`. No migration.
- Pin Recording Studio `v6.1.0`, Flatpack `0.1.319` (`ref: "1fcbafe94f8eb118f0a22182f63f5110fcc97a56"`), and `recording_studio_admin` `v2.7.0`. Flatpack `v0.1.315` is the minimum.
- Rename host `config.engine_layout` to `config.layout`. Admin `v2.7.0` resolves section and screen headings, back, close, and actions itself.
- Set `config.layout` to `nil`, `false`, a layout name, or `->(controller:) { ... }`. `config.layout_name = "name"` still assigns `config.layout`.
- `config.admin_layout_name` still selects the admin shell. `api.documentation_layout_name` still selects embedded Scalar docs. A blank value uses `config.layout`.
- Replace `recording_studio_page_nav` and inline page titles. The default layout renders one heading. See [UPGRADING.md](UPGRADING.md).

## [0.16.0] - 2026-10-22

### Added
- OAuth-authenticated writes add `authorized_by_type` and `authorized_by_id` to event metadata. The actor stays the OAuth client or API client. API-key writes do not set `authorized_by`.
- Write metadata drops client-sent `authorized_by_type` and `authorized_by_id`, including string and symbol copies, on OAuth, client_credentials, and API-key writes. Only the server value is stored.

### Upgrade notes
- Bump to `0.16.0`. No migration.
- Hosts that read event metadata can use `authorized_by_type` and `authorized_by_id` when the request was an OAuth token with a manager. API keys do not set those keys.

## [0.15.1] - 2026-10-22

### Changed
- The Metrics and Logs gemspec ceilings are now `< 1.0` (`recording_studio_logs`
  `>= 0.4.1, < 1.0` and `recording_studio_metrics` `>= 0.3.0, < 1.0`)
  (CI tested with Logs `0.5.0` and Metrics `0.5.0`). No code change.

### Upgrade notes
- Bump to `0.15.1`. No migration. No code change.

## [0.15.0] - 2026-10-21

### Changed
- API still registers raw request logs with Recording Studio Logs (root
  column, unpartitioned) but no longer writes or reads Logs summary
  tables. Nightly maintain still rolls `api_daily_metrics`.
  `PruneApiRequestLogs` still deletes raw rows by
  `api_request_log_retention_days`. Logs retention is `:indefinite`
  because Logs will not prune a log that has no aggregations.
- `config.logs_summaries_enabled` is deprecated and unused. Host
  initializers may still set it; it has no effect.

### Upgrade notes
- Bump to `0.15.0`. Run migrations; it drops the unused summary tables
  and view (derived data only; raw `api_request_logs` untouched).
- `config.logs_summaries_enabled` is a no-op. Remove it when convenient.
- Keep scheduling `recording_studio_api:api_metrics:maintain`. Do not
  schedule Logs aggregation or partition jobs for API request logs.

## [0.14.1] - 2026-10-20

### Changed
- The `recording_studio_logs` gemspec pin is `>= 0.4.1, < 0.6`. Development
  and dummy Gemfiles pin GitHub tag `v0.5.0`. `config.logs_summaries_enabled`
  still defaults to false.

### Upgrade notes
- Bump to `0.14.1`. No migration.
- Pin `recording_studio_logs` to GitHub tag `v0.5.0` (allowed range
  `>= 0.4.1, < 0.6`). Leave `config.logs_summaries_enabled` false.

## [0.14.0] - 2026-10-20

### Changed
- Admin API **Expiring soon** and **Stale keys** widgets sit on their own
  compact row above the other section widgets. Each has a one-line caption
  from `Metrics::EXPIRING_SOON_WINDOW` and `Metrics::STALE_AFTER`
  ("Expire in the next 30 days" / "Unused for 90+ days") and a distinct
  icon (`clock` / `pause`).
- Site-wide API credentials has a chart of the same filtered rows as the
  table, so health (and the other screen filters) change both the count
  and the chart.
- Site-wide API performance adds `date_range` and `group_by` filters, and
  the latency chart uses the same request scope as the table. Those
  filters stay inline (no Filter button).
- Site-wide failing endpoints shows every filter inline. The Filter button
  that hid those inputs is gone.

### Upgrade notes
- Bump to `0.14.0`. No migration.

## [0.13.2] - 2026-10-20

### Fixed
- Admin API **Expiring soon** and **Stale keys** widgets count the same rows
  as `/admin/screens/admin_api_credentials` with the current API and default
  `status=active`. They no longer read the site-wide `api_keys.*` metrics.

### Upgrade notes
- Bump to `0.13.2`. No migration.

## [0.13.1] - 2026-10-20

### Changed
- The `recording_studio_metrics` gemspec pin is `>= 0.3.0, < 0.6`. Development
  and dummy Gemfiles pin GitHub tag `v0.5.0`. This gem does not remap
  `RecordingStudioMetrics::Admin.chart_series`; Metrics 0.5.0 already returns
  `{ x:, y: }` points.

### Upgrade notes
- Bump to `0.13.1`. No migration.
- Pin `recording_studio_metrics` to GitHub tag `v0.5.0` (allowed range
  `>= 0.3.0, < 0.6`).

## [0.13.0] - 2026-10-19

### Added
- RecordingStudioLogs `v0.4.1` registration for raw API request logs
  (`partition_interval: nil`) and two ordinary daily summary tables:
  `recording_studio_api_api_request_day_summaries` (`api/request_counts`)
  and `recording_studio_api_api_request_latency_day_summaries`
  (`api/request_latency`). Run tables install on the logging database.
- `rake recording_studio_api:api_request_logs:backfill_summaries` rebuilds
  those summaries for an inclusive UTC `FROM`/`TO` range.

### Changed
- `config.logs_summaries_enabled` still defaults to false. When true,
  nightly maintain rebuilds Logs summaries (not the legacy daily tables),
  Admin request metrics mix covered summaries, leftover raw days, and
  legacy rollups without overlap, latency charts use histogram labels
  (including overflow `30000`) for covered days, and raw prune uses Logs
  arrival-watermark coverage for this gem's two aggregations only. A day
  with no summary, raw, or legacy rows is omitted, not reported as zero.
  Do not schedule Logs partition jobs. Recording Studio Metrics still owns
  `api_requests.*`. Logs may also publish `api_request_counts` and
  `api_request_latency`. Those are not a substitute for the authorized
  operations metrics.

## [0.12.0] - 2026-10-19

### Added
- `arrived_at` and `latency_bucket_ms` on `recording_studio_api_api_request_logs`.
  New inserts stamp `arrived_at` with PostgreSQL `clock_timestamp()`. Latency
  uses the existing histogram labels, with `30000` as the overflow label for
  durations above `10000`.
- One classifier for sync, queued, batched, enqueue-failure, bulk insert, and
  backfill. Blank API names become `public`. Blank routes become `unknown`.
  Queued payloads that omit the new fields still classify on write.
- `rake recording_studio_api:api_request_logs:backfill_classifications` for
  historical rows in bounded batches.
- `config.logs_summaries_enabled` (default false). Unused until summary
  cutover.

## [0.11.5] - 2026-10-19

### Added
- Site-wide Failing endpoints accepts an exact `request_path` filter, the
  same control as API requests. The table and the failure-rate chart both
  honor it.
- Site-wide API performance accepts exact `request_method` and
  `request_path` filters. The latency chart uses the same values. The
  table free-text search is gone because the path filter replaces it.

## [0.11.4] - 2026-10-19

### Added
- Admin API section number widgets for `api_keys.expiring_soon` and
  `api_keys.stale`. Both read `RecordingStudioMetrics` and link to the
  API credentials screen with a `health` filter (`expiring_soon` or
  `stale`). Status and health stay on the credentials page, not only
  in the filter modal. The Admin API section links to API performance
  so the latency widget can open that screen. No migrations. Admin
  stays an optional host dependency.

## [0.11.3] - 2026-10-16

### Fixed
- Create `Idempotency-Key` retries no longer duplicate when Redis is down.
  `IdempotencyStore` keeps the first response with Redis `SET NX`, or with
  `Rails.cache` `unless_exist` when Redis is missing or raises
  `Redis::BaseError`. It logs one warning when it uses the cache.

## [0.11.2] - 2026-10-16

### Fixed
- A `limit` that is present and is not a whole number from 1 through the
  configured maximum is `422` `invalid_input`. An omitted or blank `limit`
  still uses the default. A value above the maximum is still capped.
- Recordable metric JSON omits `filters`. That key was always `{}` because
  execute does not take the metrics engine `filters` object. Sending
  `filters[...]` is `422` `invalid_input`.
- OpenAPI catalog items include `unit`, `title`, `timezone`, and `freshness`.
- Stacked `metrics.json.json` still 404s. The check matches two or more
  `.json` suffixes on the catalog segment.
- `GET /metrics?resource=` and `GET /:resource/metrics` return `404`
  `not_found` when no metric is registered for that resource. A known
  resource with no authorized metrics is still `200` `{ "metrics": [] }`.

### Changed
- List `filter` values that are unknown or not a single scalar have been
  `422` since 0.11.0. That belongs in these notes as well as the README.

## [0.11.1] - 2026-10-15

### Added
- `api_keys.expiring_soon` (count): active API keys whose `expires_at` falls
  within the next 30 days.
- `api_keys.stale` (count): active API keys not used in 90 days, or never
  used and created over 90 days ago.
- Both are point-in-time counts with Metrics 0.3 catalog metadata (`unit`,
  `title`, `description`, `group_by`, `date_range`, `timezone`,
  `freshness`). No window, `group_by`, or filters. Not cached. Same
  `api_authorize` as `api_keys.active`. No migration.

### Changed
- The `recording_studio_metrics` gemspec pin is `>= 0.3.0, < 0.4`.

## [0.11.0] - 2026-10-15

### Added
- Recordable metrics. An owning gem passes `metrics:` to
  `register_recordable_type_api`. `RecordingStudioApi.metrics_for` returns
  each allowlisted metric's name, description, unit, title, timezone,
  freshness, and parameters from the live `RecordingStudioMetrics`
  definition. `GET /<resource>/metrics` lists them.
  `GET /<resource>/metrics/<name>` runs one. The count matches the list for
  the same grant and filters. A scope proc, a non-root blast radius, and a
  disabled index are rejected. Types with no allowlist are unchanged, and
  the operations metrics endpoints are unchanged. MCP `v0.14.4` still caps
  this gem below `0.11`. Oauth `v0.12.2` allows it.

## [0.10.0] - 2026-10-14

### Added
- `api_requests.rate_limited_over_time`: daily timeseries of requests rejected
  by the rate limiter (`rate_limited_count` from `ApiDailyMetric`), unit
  `count`, with a title and description. Takes `from` / `to` / `interval`
  and `group_by` on `route_name` or `request_method` (groups under
  `min_group_size` 5 fold into `other`). No migration.

## [0.9.0] - 2026-10-14

Adds `api_requests.server_errors_over_time` and moves to Recording Studio
Metrics `~> 0.3`.

### Added
- `api_requests.server_errors_over_time`: a daily timeseries of 5xx responses
  (`server_error_count` from `ApiDailyMetric`), unit `count`, with a title and
  description. It supports `from` / `to` / `interval` and `group_by` on
  `route_name` or `request_method`. 4xx responses are not counted.

### Changed
- Requires `recording_studio_metrics` `~> 0.3`. Development and dummy Gemfiles
  pin tag `v0.3.1`.
- Metrics 0.3 rejects `group_by` on metrics that do not declare it (`422`
  `invalid_input`). Before, the API ignored it.

### Changed
- Dummy and development Gemfiles pin RecordingStudio git tag `v4.2.2`
  (`036686aa4eaf4f945f920cf4b11be4e842de0aac`). Lockfiles resolve the gem as
  `4.2.1` (that tag's `RecordingStudio::VERSION`). Gemspec stays `~> 4.2`.

## [0.8.0] - 2026-10-13

Paginated lists include `total_count`. Metrics accept `from` / `to`,
`group_by`, and resource-first paths.

### Added
- List `meta.total_count` is the number of recordings that match the same
  relation, authorization scope, and filters as the page. The count runs
  before the pagination token and before `limit + 1`. A filter join that
  repeats a recording counts distinct recording ids.
- `count=true`, `count=1`, and `count=TRUE` return `{ "total_count": N }`
  and do not serialize records. `count=false`, `count=0`, a blank value,
  and an omitted `count` still return the list. Any other value is `422`
  `invalid_input` with the message `count must be true or false`.
- `from` and `to` fold into `start` and `end`. `start` wins over
  `start_at`, which wins over `from`. `end` wins over `end_at`, which
  wins over `to`.
- `GET /metrics?resource=` and `GET /:resource/metrics` list one resource.
  An unknown resource is `200` `{ "metrics": [] }`.
  `GET /:resource/metrics/:name` matches `GET /metrics/:resource/:name`.
- When two registered templates match one path, the earliest literal
  segment wins. Ties keep registration order.
- OpenAPI list `200` responses are `oneOf` titled `Resource list` and
  `Count`. Meta requires `total_count`. The `count` query parameter is
  defined once and used by top-level and nested index.

### Upgrade notes
- Bump to `0.8.0`. No migration. Hosts still call
  `RecordingStudioMetrics::Api.register!`.
- Custom index handlers do not gain `total_count` or `count=true`.
- Nested metrics URLs are served only when the first segment is not a
  recordable on that API.
- `group_by` stays on the params hash. `recording_studio_metrics` 0.2.2
  `ExecuteHandler` ignores it. When that handler passes `group_by` into
  `execute`, bump the pin.
- `PaginateResourceCollection` returns `Page` or `TotalCount`.
- Nested `total_count` counts `child_scope` before per-child authorize
  hooks.

## [0.7.0] - 2026-10-13

Trash keep/trash checks go through Recording Studio Trashable's query-only
sibling API instead of raw `trashed_at` column access, without loading the
Trashable engine.

### Changed
- Runtime dependency `recording_studio_trashable` `~> 0.10` (GitHub tag
  `v0.10.0`, commit `6f590d0`). The library loads
  `require "recording_studio_trashable/query"` only (Gemfile pins use
  `require: false`). Predicates use
  `recording_studio_trashable_kept?` / `recording_studio_trashable_trashed?`.
  Relation filters and CTE fragments that used `where(trashed_at: nil)` /
  `trashed_at IS NULL` now use additive
  `where(recording_studio_trashable_kept_sql(...))` / `kept_sql` so hosts
  with a `trashed_at` default_scope keep main's filter semantics. This gem
  does not call `recording_studio_trashable_active` (that scope unscopes
  first) and does not call `void_recording!` (no local soft-void write
  path). Full-engine side effects stay unloaded: no importmap pin /
  modulepreload, no `:trashable` capability, no trash lifecycle methods,
  no CopyHelper, no `trash.*` metrics.

### Upgrade notes
- Bump to `0.7.0`. No migration in this gem.
- Add `recording_studio_trashable` at tag `v0.10.0`. Prefer
  `require "recording_studio_trashable/query"` (or Gemfile `require: false`
  plus that require) when you only need keep/trash helpers.
- Prefer Trashable predicates / `kept_sql` over raw `trashed_at` next to
  this gem's auth and access lookups.

See [UPGRADING.md](UPGRADING.md).

## [0.6.16] - 2026-10-10

`api_requests.errors_over_time` uses the same date window as
`api_requests.over_time`.

### Fixed
- `api_requests.errors_over_time` is a standard time series on
  `metric_date`. It sums `client_error_count + server_error_count` and
  follows the requested window, interval, timezone, and zero-fill.
  Days with no rows are `0`. Rows outside the window are left out.
  An empty table returns the window's buckets, including today on the
  default window.

### Upgrade notes
- Bump to `0.6.16`. No migration.
- Require `recording_studio_metrics` `>= 0.2.2` (GitHub tag `v0.2.2`).
  That release keeps a `date` column on its own calendar day and includes
  the day that contains `end_at`, so the default window includes today.
- Callers that omitted `start_at` and `end_at` now receive the default
  day window (about the last 30 days), not every stored day.

See [UPGRADING.md](UPGRADING.md).

## [0.6.15] - 2026-10-09

Site admins can read operations API usage metrics before the Admin API
record exists.

### Fixed
- `:api_requests` and `:api_keys` `api_authorize` checks
  `access_management_view_role` on the site admin root recording.
  The check uses `site_admin_recording_resolver`, then
  `access_recording_resolver`, with a nil controller. A resolver that
  raises, or a blank actor or recording, denies the metric. Workspace
  admins do not receive these site-wide metrics, and the metrics GET
  does not create an Admin API record.

### Upgrade notes
- Bump to `0.6.15`. No migration.
- Point `RecordingStudioAdmin` `site_admin_recording_resolver` (or
  `access_recording_resolver`) at the site admin root.

See [UPGRADING.md](UPGRADING.md).

## [0.6.14] - 2026-10-09

Site-wide API usage metrics register with Recording Studio Metrics for the
operations API.

### Added
- `RecordingStudioApi::Metrics.register!` registers `:api_requests` on
  `ApiDailyMetric` and `:api_keys` on `ApiCredential` (`blast_radius: :site`).
  Metrics: `api_requests.over_time` (sum of `request_count` by
  `metric_date`), `api_requests.errors_over_time` (client plus server
  errors), `api_requests.by_status_class` (sum of `request_count`),
  `api_requests.rate_limited` (sum of `rate_limited_count`), and
  `api_keys.active` (`ApiCredential.active`). Each is exposed on
  `:operations` only. `api_authorize` reuses
  `RecordingStudioApi::Admin::ApiAuthorization.authorized?` with the
  access-management view role.
- Runtime dependency `recording_studio_metrics` `~> 0.2` (GitHub tag `v0.2.0`).

### Upgrade notes
- Bump to `0.6.14`. No migration.
- Add `recording_studio_metrics` at tag `v0.2.0`.
- This gem does not call `RecordingStudioMetrics::Api.register!`. The host
  registers Metrics endpoints once:

```ruby
RecordingStudioMetrics::Api.register!(api: :operations)
```

## [0.6.11] - 2026-10-09

Optional `ui:` widget id on existing API registrations.

### Added
- `register_endpoint` and `register_capability_action` accept optional
  `ui:` and store it as a string widget id on the existing registration.
- `RecordingStudioApi.ui_for(action_name, api:, version:)` returns that
  string or `nil`.
- `RecordingStudioApi.actions_for_ui(widget_id, api:, version:)` returns
  the matching capability actions and named endpoints for that widget id.
  Both lookups reuse named API surfaces and version profiles.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.11`.
- No migrations. Omit `ui:` and current registrations stay the same.
- This gem stores a string only. Widget HTML stays in MCP UI.

See [UPGRADING.md](UPGRADING.md).

## [0.6.9] - 2026-10-08

Registered per-type handlers skip this gem's scoped record lookup.

### Changed
- Member `show` / `update` / `destroy`, member actions such as `move`, and
  nested relationship routes call a registered handler without loading the
  recording from the API client's tree or authorizing the parent first.
- Handler context includes the raw route ids (`id`, `parent_id`,
  `relationship_id`) plus `params`, `api_client`, `access_grant`, and
  `actor`. `recording` and `parent_recording` are unset on that path.
- Types and routes without a handler keep the existing scoped lookup and
  404 with "not found in this API scope".

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.9`.
- No migrations. Unregistered types are unchanged.
- A handler must load the record from `context.id` (member),
  `context.parent_id` / `context.relationship_id` (nested), or
  `context.id` (member actions) and check access itself.

See [UPGRADING.md](UPGRADING.md).

## [0.6.8] - 2026-10-08

Per-type resource handlers also run on nested relationship routes.

### Added
- `RelationshipResourcesController` looks up
  `RecordingStudioApi.resource_handler(relationship.child_type, action, api:)`
  for nested `index`, `show`, `create`, `update`, and `destroy`.
- A registered handler receives the relationship operation context with
  `parent_recording` set and returns `{ json:, status: }`. It owns access
  checks. The nested role check is skipped, matching collection and member
  dispatch.
- Nested routes without a handler keep the shared `ResourceOperations` and
  inline index/show path.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.8`.
- No migrations. Types and nested routes without a handler are unchanged.
- Register the same handler you already use for collection/member routes.
  Nested create, update, and destroy call it too.

See [UPGRADING.md](UPGRADING.md).

## [0.6.7] - 2026-10-08

A gem can register its own handler for one recordable type and action. Types
without a handler keep the shared resource and capability handlers.

### Added
- `RecordingStudioApi.register_resource_handler(recordable_type, action, api: :public, handler:)`
  stores a handler for that API, recordable type, and action.
- `RecordingStudioApi.resource_handler(recordable_type, action, api: :public)`
  returns the handler, or `nil` when none is registered.
- Dispatch uses the registered handler for `index`, `show`, `create`,
  `update`, `destroy`, and capability actions such as `move`. Collection
  actions take the type from the resource name. Member actions take it from
  the recording. The handler receives the same context object and returns
  `{ json:, status: }`.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.7`.
- No migrations. Unregistered types, built-in handlers, auth, and response
  shapes are unchanged.
- A registered handler owns access checks for that type and action.

See [UPGRADING.md](UPGRADING.md).

## [0.6.6] - 2026-10-08

Companion pin bumps for dummy and development Gemfiles (#25).

### Changed
- RecordingStudio Admin `v2.0.6` and FlatPack `v0.1.207`.

### Upgrade notes
- Update companion pins to Admin `v2.0.6` and FlatPack `v0.1.207` when
  matching the dummy or development Gemfiles.
- No API or behavior changes in this gem.

## [0.6.5] - 2026-10-08

Registered endpoints dispatch on path **and** HTTP verb. The same path can
register `GET` and `POST` (or `GET` and `PATCH`) without one handler stealing
the other.

### Changed
- `registered_endpoint_request_match` uses
  `RegisteredEndpointRegistry#match(path:, http_verb:)`.
- A registered path with no handler for the request verb returns **405**
  Method Not Allowed, with an `Allow` header of the verbs that path
  accepts. Previously the first path match ran, then 422
  `unsupported_action`.
- Route constraints still match on path so a wrong-verb request reaches
  that 405 instead of falling through to recordable CRUD.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.5`.
- No migrations. `register_endpoint` still requires `http_verb`. Recordable
  CRUD and capability actions keep their existing verbs (index/show `GET`,
  create `POST`, update `PATCH`, destroy `DELETE`, actions as declared).
- Clients that treated a wrong verb on a named endpoint as 422 should
  expect 405 and read `Allow`.

See [UPGRADING.md](UPGRADING.md).

## [0.6.4] - 2026-10-07

The new API key form can open from an admin root on the public API.

### Added
- When an admin root has no access point for the selected API, the form
  lists manageable roots that do. A public key opened from an admin root asks
  for a workspace and is created on that workspace. The admin root stays the
  page's navigation root. The key is not nested under it.
- A root that already has an access point for that API is unchanged. A
  workspace keeps the in-tree access point field. Operations on an admin root
  does not ask for a workspace.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.4`.
- No migrations. No change to provisioning rules: the access point must still
  be a type that API allows, and the person must be allowed to manage it.

See [UPGRADING.md](UPGRADING.md).

## [0.6.2] - 2026-10-05

Companion pin bumps only. No Accessible or role-ranking changes.

### Changed
- Dummy and development Gemfiles pin RecordingStudio Admin `v2.0.4`,
  Moveable `v3.0.3`, and Root Switchable `v0.5.3`. Lockfiles resolve those
  gems as `2.0.2`, `3.0.1`, and `0.5.1` (each tag's declared VERSION).
- RecordingStudio, Accessible, Icons, and FlatPack pins are unchanged from
  `0.6.1`.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.2`.
- Match dummy/dev companion tags: Admin `v2.0.4`, Moveable `v3.0.3`, Root
  Switchable `v0.5.3`.
- No migrations. No API or Accessible changes in this gem.

See [UPGRADING.md](UPGRADING.md).

## [0.6.1] - 2026-10-05

Authorization ranking uses Accessible 0.11's public `AccessRoles` API. This
gem no longer reads `RecordingStudio::Access.roles`.

### Changed
- Requires Recording Studio Accessible `~> 0.11` (tested against git tag
  `v0.11.1`). Dummy and development Gemfiles pin that tag.
- Role checks call `RecordingStudio::AccessRoles.value_for`,
  `AccessRoles.satisfies?`, `AccessRoles.names_at_or_above`, and
  `AccessRoles::ORDER`. They do not reconstruct the enum map or patch
  `RecordingStudio::Access`.
- Admin client visibility SQL matches string roles with
  `names_at_or_above` instead of integer `role >=`.
- Dummy includes Accessible's invitation table and role-column migrations
  (`0.10` / `0.11`).
- The engine's fallback `RecordingStudio::Access` model no longer declares an
  integer `enum :role`. Role ranking is `AccessRoles`, not `Access.roles`.

### Removed
- `RecordingStudioApi::Configuration::ACCESS_ROLE_RANKS`. Ranked role names
  come from `RecordingStudio::AccessRoles::ORDER`.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.1`.
- Upgrade Accessible to `0.11.0` or newer (`~> 0.11`) first. Matching dummy
  tag is `v0.11.1`.
- Run Accessible's migration generator, then `bin/rails db:migrate`, so
  `recording_studio_accesses.role` is a string and invitations exist.
- Delete any host or companion `RecordingStudio::Access.define_singleton_method(:roles)`
  shim. This gem does not provide one.

See [UPGRADING.md](UPGRADING.md).

## [0.6.0] - 2026-10-05

Handler contexts accept an optional progress reporter so a caller such as
RecordingStudio MCP can stream progress from a real API handler. REST
construction does not pass a reporter.

### Added
- `progress_reporter` on `ActionContext`, `ResourceOperationContext`, and
  `RegisteredEndpointContext`. The field defaults to `nil`. Existing
  constructors keep working without it.
- `context.progress(current:, total: nil, message: nil)` and
  `context.cancelled?`. With no reporter, progress is a no-op and
  `cancelled?` is `false`. With a reporter, both delegate. A reporter is any
  object that responds to `progress(current:, total:, message:)` and
  `cancelled?`. This gem does not know about MCP, SSE, JSON-RPC, or progress
  tokens.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.6.0`.
- No migrations. No REST, auth, or registration changes. Handlers that never
  call `progress` or `cancelled?` behave as before.
- Pass a reporter only from a non-REST caller that builds the context. Do not
  add one in the mounted API controllers.

See [UPGRADING.md](UPGRADING.md).

## [0.5.6] - 2026-09-18

Bearer auth accepts a public Oauth client on a named API resource path.
Machine `client_credentials` clients stay bound to one API.

### Fixed
- `TokenAuthenticationBase` asks `api_client.registered_for_api?(api_key)` when
  that method exists. RecordingStudio Oauth `0.2.2` public clients
  (`api_key=public`) now pass `GET /recording_studio_api/apis/<name>/v1/...`
  after a delegated grant. Clients without that method still require an exact
  `api_key` match.
- Confidential Oauth clients bound to another API still fail. Public
  `client_credentials` tokens still fail on named APIs.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.5.6`.
- Pin `recording_studio_oauth` to `~> 0.2.2` so Connect can mint the token
  this bearer check now accepts.
- No migrations. No new grant hooks.

See [UPGRADING.md](UPGRADING.md).

## [0.5.5] - 2026-09-15

Member capability actions registered with `http_verb: :get` are routable on
the same member-action paths as mutating verbs.

### Fixed
- Public, version-alias, and named-API member-action routes accept `GET` when
  the registered action declares `http_verb: :get`. Action routes are declared
  before relationship catch-alls so `GET …/actions/:name` reaches
  `MemberActionsController` instead of a relationship show. The short-action
  constraint skips unknown resources so relationship 404s stay intact.
- `MemberActionsController` still rejects verb mismatch. `GET` against a
  `POST`-only action returns `unsupported_action` as before.

### Upgrade notes
- Update the host pin to `recording_studio_api`, `~> 0.5.5`.
- No migration or registration changes. Soft-registered GET actions such as
  Embeddable `:embed` become callable when the host allowlists them in
  `capability_actions`.
- Companion pins are unchanged from `0.5.4`.

See [UPGRADING.md](UPGRADING.md).

## [0.5.4] - 2026-09-09

Hosts can register JSON endpoints that are not a tree collection. Tree CRUD
and capability actions are unchanged.

### Added
- `RecordingStudioApi.register_endpoint` for named routes that sit beside
  `/pages` and other recordable collections. Bearer auth and named APIs still
  apply. OpenAPI lists these under the `Endpoints` tag.

### Upgrade notes
- Call `RecordingStudioApi.register_endpoint` from an initializer when a host
  needs a path that is not a recordable. Do not add a fake recordable or a
  one-off API controller.
- Dummy registers `GET /recording_studio_api/api/v1/ping` as a proof hook.
  Hosts should register their own endpoints.

See [UPGRADING.md](UPGRADING.md).

## [0.5.3] - 2026-09-03

Cloud Agent Builds for this gem now match Billing 0.9.13. Boot files are
tracked. A warm snapshot skips provision and still fetches skills. Product
is unchanged.

### Added
- `.cursor/install.sh`, `.cursor/start.sh`, and `.cursor/environment.json` so
  Cloud Agent Builds run `.cursor/fetch-skills.sh`. Install skips apt,
  ruby-build, db:prepare, and tailwind when Ruby, bundle, and Postgres are
  already usable. A skippable provision failure does not fail the Build.
  Fetch-skills always runs last, not `|| true`. Start only brings PostgreSQL
  up.

### Upgrade notes
- No host or schema changes. Rebuild the Cloud Agent environment with Draft
  off so Build loads the pack.

## [0.5.2] - 2026-09-02

### Added
- `RecordingStudioApi.register_oauth_grant(grant_type, handler:)` and `RecordingStudioApi.oauth_grants` so another gem can plug `authorization_code` and `refresh_token` into the existing public and named-API token endpoints

### Changed
- Unknown `grant_type` values on token issuance now return `invalid_grant` instead of `unsupported_grant_type`

See [UPGRADING.md](UPGRADING.md) for the grant hook and the `invalid_grant` error code.

## [0.5.1] - 2026-09-02

### Changed
- Pins Recording Studio Accessible to `~> 0.9` (tested against `0.9.0`). Recording Studio stays `~> 4.2`
- Dummy and development Gemfiles pin Accessible `v0.9.0`. Companion pins are unchanged: RecordingStudio `v4.2.0`, Admin `2.0.1`, Moveable `3.0.0`, Root Switchable `v0.5.0`, and FlatPack `v0.1.143`
- Dummy includes Accessible's `depends_on_recording_id` migration (from Accessible 0.8) so the host schema matches 0.9

See [UPGRADING.md](UPGRADING.md) for the Accessible 0.9 host pin.

## [0.5.0] - 2026-08-31

### Changed
- **Breaking dependency floor:** requires RecordingStudio `~> 4.2` (tested against `4.2.0`) and RecordingStudio Accessible `~> 0.7` (tested against `0.7.0`)
- Dummy and development Gemfiles pin RecordingStudio `v4.2.0`, Accessible `v0.7.0`, Admin `2.0.1`, Moveable `3.0.0`, Root Switchable `v0.5.0`, and FlatPack `v0.1.143`
- Dummy app uses `RecordingStudio::UsesDefaultLayout` from Recording Studio 4.2 as-is (no vendored `default_layout` copy). Rounded theme is applied on `html` and `body`; API-key pages do not render RootSwitchDropdown
- Dummy seeds bootstrap the first owner with `bootstrap_owner_access!`, then use `grant_access` for later grants
- API client provision persists the client before `grant_access` so Accessible 0.7 actor persistence checks pass (`access_recording_id` may be null until the grant is written)

See [UPGRADING.md](UPGRADING.md) for the Recording Studio 4.2 host pin.

## [0.4.0] - 2026-08-15

### Added
- Optional `Idempotency-Key` header on resource creates (Redis-backed, scoped per API client)
- Collection index `filter[...]` exact-match filters and `q` substring search over sortable/writable attributes
- Install generator ships `lib/tasks/flat_pack_tailwind_assets.rake` plus `gem_sources.css` / Grid utility safelist guidance for host Tailwind builds

### Changed
- **Breaking (pre-production):** `token_digest_legacy_verify` defaults to `false`; enable temporarily while rehashing pre-pepper digests
- **Breaking (pre-production):** `token_digest_pepper` no longer falls back to a hardcoded string; set `RECORDING_STUDIO_API_TOKEN_DIGEST_PEPPER`, `config.token_digest_pepper`, or rely on `Rails.application.secret_key_base`
- **Breaking (pre-production):** authenticated API rate limiting defaults to enabled; `rate_limit_fail_closed_buckets` includes `api`
- Named API `default_access` defaults to `:read_only` (opt into writes via registration/`read_write`)
- Credential rotation locks the API client and active credential rows and treats uniqueness races as retryable failures
- Accessible recording authorization uses SQL `EXISTS` / subquery membership instead of materializing full id arrays for every check
- OpenAPI documents hard-delete semantics, collection filters/search, and `Idempotency-Key`
- Admin credential revoke remains intentionally AdminRoot / named-API scoped (not limited to the selected workspace root)

### Removed
- Placeholder `RecordingStudioApi::Services::ExampleService` and its tests

### Fixed
- Dummy/host Tailwind scanning for FlatPack Grid (`md:grid-cols-*`, `lg:grid-cols-*`) and icon sizing utilities when gems live outside vendor Docker paths

See [UPGRADING.md](UPGRADING.md) for digest, rate-limit, delete, and client migration steps.

## [0.3.0] - 2026-08-14

### Changed
- **Breaking (pre-production):** API responses now use the flat recording contract. Former
  `attributes` values are top-level, relationship values have no `relationships` or `data` wrapper,
  and `actions` is removed. Upgrade consumer snapshots, fixtures, and tests; no runtime legacy
  response compatibility is provided.
- Replaced recordable serializers and the child-only relationship DSL with explicit `output_keys`,
  `fields`, and named `children`/`custom` relationship sources
- Flattened API record responses and generated OpenAPI schemas; timestamps are now canonical
  response keys and collection entries are exposed as `records`
- Added generic named relationship endpoints and request-driven relationship expansion

See [UPGRADING.md](UPGRADING.md) for the required registration, client-response, request-body, and
relationship migration steps.

## [0.2.0] - 2026-08-03

### Added
- Configurable Scalar API documentation generator with named API support, customizable OpenAPI paths, and optional test-auth pages
- API client management policies and administration controls for API credentials and client access
- API settings, request context, and route helpers for isolated named API deployments
- Recording-level API-key support and access-control helpers for protected API resources

### Changed
- Hardened API documentation and test-credential workflows, including credential issuance and rotation
- Expanded OpenAPI documentation and API resource behavior for named APIs and access requests

## [0.1.0] - 2026-07-15

### Added
- OAuth2 `client_credentials` authentication with Recording Studio-backed API clients, credentials, and access tokens
- Capability-backed API action registration, versioned contribution contracts, and access-grant authorization
- Recordable resource lookup, nested resource routing, structured action input contracts, and OpenAPI documentation
- Configurable API version profiles and runtime dispatch to the newest compatible contribution contract
- Configurable pre-auth IP rate limiting for `/api/v1` requests
- FlatPack-based administration screens for API clients, credentials, access tokens, and request logs
- Install generator, Rails engine configuration, hooks, and a Minitest-covered dummy application integration

### Changed
- Renamed live engine surfaces from `gem_template` to `recording_studio_api`
- Replaced placeholder documentation with the RecordingStudio API architecture and integration guide

### Removed
- Built-in mobile OAuth authorization-code, PKCE, and refresh-token support; host applications can integrate external bearer-token authenticators instead

[Unreleased]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.25.0...HEAD
[1.25.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.24.1...v1.25.0
[1.24.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.24.0...v1.24.1
[1.24.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.23.0...v1.24.0
[1.23.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.22.0...v1.23.0
[1.22.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.7...v1.22.0
[1.21.7]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.6...v1.21.7
[1.21.6]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.5...v1.21.6
[1.21.5]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.4...v1.21.5
[1.21.4]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.3...v1.21.4
[1.21.3]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.2...v1.21.3
[1.21.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.1...v1.21.2
[1.21.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.0...v1.21.1
[1.21.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.20.0...v1.21.0
[1.17.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.17.0...v1.17.1
[1.0.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.26.0...v1.0.0
[0.26.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.25.0...v0.26.0
[0.25.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.24.1...v0.25.0
[0.24.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.24.0...v0.24.1
[0.24.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.23.4...v0.24.0
[0.23.4]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.23.3...v0.23.4
[0.23.3]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.23.2...v0.23.3
[0.23.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.23.1...v0.23.2
[0.23.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.23.0...v0.23.1
[0.23.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.22.1...v0.23.0
[0.22.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.22.0...v0.22.1
[0.22.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.21.4...v0.22.0
[0.21.4]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.21.3...v0.21.4
[0.21.3]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.21.2...v0.21.3
[0.21.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.21.1...v0.21.2
[0.21.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.21.0...v0.21.1
[0.21.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.20.0...v0.21.0
[0.20.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.19.0...v0.20.0
[0.19.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.6...v0.19.0
[0.18.6]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.5...v0.18.6
[0.18.5]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.4...v0.18.5
[0.18.4]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.3...v0.18.4
[0.18.3]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.2...v0.18.3
[0.18.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.1...v0.18.2
[0.18.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.18.0...v0.18.1
[0.18.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.17.1...v0.18.0
[0.17.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.17.0...v0.17.1
[0.17.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.16.0...v0.17.0
[0.16.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.15.1...v0.16.0
[0.15.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.15.0...v0.15.1
[0.15.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.14.1...v0.15.0
[0.14.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.14.0...v0.14.1
[0.14.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.13.2...v0.14.0
[0.13.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.13.1...v0.13.2
[0.13.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.13.0...v0.13.1
[0.13.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.12.0...v0.13.0
[0.12.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.11.5...v0.12.0
[0.11.5]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.11.4...v0.11.5
[0.11.4]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.11.3...v0.11.4
[0.11.3]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.11.2...v0.11.3
[0.11.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.11.1...v0.11.2
[0.8.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.7.0...v0.8.0
[0.7.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.6.18...v0.7.0
[0.6.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.6.0...v0.6.1
[0.6.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.6...v0.6.0
[0.5.6]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.5...v0.5.6
[0.5.5]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.4...v0.5.5
[0.5.4]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.3...v0.5.4
[0.5.3]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.2...v0.5.3
[0.5.2]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.1...v0.5.2
[0.5.1]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.5.0...v0.5.1
[0.5.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.4.0...v0.5.0
[0.4.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.3.0...v0.4.0
[0.3.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.2.0...v0.3.0
[0.2.0]: https://github.com/bowerbird-app/RecordingStudio_api/compare/v0.1.0...v0.2.0
[0.1.0]: https://github.com/bowerbird-app/RecordingStudio_api/releases/tag/v0.1.0
