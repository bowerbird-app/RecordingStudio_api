# Upgrading RecordingStudioApi

## Upgrading to 1.34.0

Dependency pins only. JSON API routes, authentication, and payloads are unchanged. No migration in this gem. Gemspec ranges stay the same. Metrics `0.12.0` updates the OpenAPI `from` query description.

1. Bump the host gem to `1.34.0`.
2. Development and dummy pins move to Recording Studio `~> 7.17` / `v7.17.0`, Accessible `~> 0.71` / `v0.71.0`, Admin `~> 2.34` / `v2.34.1`, Notifications `~> 0.32` / `v0.32.2`, Logs `~> 0.10` / `v0.10.0`, Metrics `~> 0.12` / `v0.12.0`, Orderable `~> 0.12` / `v0.13.0`, Trashable `~> 1.3` / `v1.4.0`, Icons `~> 0.6` / `v0.6.0`, Moveable `~> 6.1` / `v6.2.0`, Root Switchable `~> 0.23` / `v0.23.0`, Cache `~> 0.11` / `v0.11.0`, and FlatPack `~> 0.5` / `v0.5.42`.
3. Hosts on API `1.26` or newer still need `config.root_type` (for example `"Workspace"`) and must not set `api_management_authorization_required`.
4. Compare [v1.33.0...v1.34.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.33.0...v1.34.0).

If you are still on `1.33.0` or older, complete
[Upgrading to 1.33.0](#upgrading-to-1330) first.

## Upgrading to 1.33.0

Admin error notifications are optional. JSON API routes, authentication, and payloads are unchanged. No migration in this gem.

1. Bump the host gem to `1.33.0`. Gemspec ranges stay the same. `recording_studio_admin` and `recording_studio_notifications` stay optional.
2. If the host loads Admin, use `2.34.0` or newer. Development and dummy pins are tag `v2.34.0`. Drop `root_section` from `recording_studio_admin_for`. Open an API section at `/sections/:key` under that mount. The mount root is the Admin home. Saving home widgets needs Orderable `0.12.4` or newer, the Orderable position column, and an `AdminHomeWidget` recordable on the admin root.
3. If the host loads Notifications, use `0.32.0` or newer. Development and dummy pins are tag `v0.32.0`. Run the Notifications migrations if admin recipients should keep these alerts.
4. FlatPack `0.5.10` or newer is required by Admin `2.34.0`. Development and dummy pins are tag `v0.5.26`.
5. Leave `admin_error_notifications_enabled` at the default `true`, or set it to `false` to skip the admin send. Request logging stays independent. Handled 4xx exceptions do not notify. Unhandled exceptions report status 500.
6. Compare [v1.32.0...v1.33.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.32.0...v1.33.0).

If you are still on `1.32.0` or older, complete
[Upgrading to 1.32.0](#upgrading-to-1320) first.

## Upgrading to 1.32.0

Operations diagnostics and an `api_key` metric filter. No migration.

1. Bump the host gem to `1.32.0`. Gemspec ranges stay the same. This gem still does not depend on `recording_studio_mcp`.
2. If the host already configures an `operations` API, the engine registers `GET diagnostics/failing_endpoints`, `GET diagnostics/errors`, `GET diagnostics/latency`, `GET diagnostics/recent_requests`, and `GET diagnostics/credentials` on that API. Public API routes stay the same.
3. Call those endpoints with an operations token whose root is the site admin root and whose owner has `view` on that root. A token on another root gets `404`. The handler returns `403` when the actor lacks `view`.
4. `recent_requests` and `credentials` omit secrets, request params, IP, user agent, and raw error messages.
5. `api_requests.*` metrics accept optional `filters[api_key]`. Existing queries without that filter still sum every named API.
6. When Recording Studio MCP is loaded, splat `RecordingStudioApi::McpCopy.tool_names(api: :operations)` into the operations MCP `include_tools` list. `tool_names(api: :public)` is `[]`.
7. Compare [v1.31.1...v1.32.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.31.1...v1.32.0).

If you are still on `1.31.1` or older, complete
[Upgrading to 1.31.1](#upgrading-to-1311) first.

## Upgrading to 1.31.1

Browser screens no longer take a close or anchor URL. No migration.

1. Bump the host gem to `1.31.1`. Gemspec ranges stay the same.
2. Stop appending `anchor_url` or `close_url` to API key screens, admin screens, and forms. Page nav no longer renders a Close control from those parameters.
3. Finish after creating a key opens the API keys screen for the Admin surface whose root section matches that API. When that surface is not mounted, Finish opens the engine key list.
4. Finish after rotating a key opens that key.
5. Revoking an admin credential returns to the credentials screen for that API. When the Admin surface is not mounted, it returns to the admin dashboard.
6. JSON API routes, authentication, and payloads are unchanged.
7. Compare [v1.31.0...v1.31.1](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.31.0...v1.31.1).

If you are still on `1.31.0` or older, complete
[Upgrading to 1.31.0](#upgrading-to-1310) first.

## Upgrading to 1.31.0

Response field types live on the field declaration. `details_schema` stays the create and update input schema. No migration.

1. Bump the host gem to `1.31.0`. Gemspec ranges stay the same.
2. Declare each output type on `output_keys` or on the field. Use `type`, `items`, and `properties` for nested arrays and objects. Record serializers, the documentation catalog, and `RecordingStudioApi.lookup` read that declaration.
3. Stop putting response types in `openapi` `details_schema` or in a field `openapi` hash. `details_schema` still types writable input, including `required` and `minLength`. A field that passes `openapi:` raises `ConfigurationError`.
4. A children relationship lists output key names. Types come from the child type's declaration. A custom relationship declares types on its own `output_keys` hash.
5. An output key with no type still warns, and still raises when `raise_on_untyped_output_fields` is true. That flag still defaults to true in the test environment and false otherwise.
6. Domain gems check a real response with `assert_output_schema` from `RecordingStudioApi::TestHelpers`. Pass the recordable type and `:show`, `:index`, `:create`, or `:update`. Pass `count: true` for an index count.
7. Compare [v1.30.0...v1.31.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.30.0...v1.31.0).

If you are still on `1.30.0` or older, complete
[Upgrading to 1.30.0](#upgrading-to-1300) first.

## Upgrading to 1.30.0

Index lookup describes the list response, and untyped output fields are no longer strings. No migration.

1. Bump the host gem to `1.30.0`. Gemspec ranges stay the same.
2. `RecordingStudioApi.lookup(recordable_type:, operation: :index)` returns a schema with `oneOf`. One branch is `{ resource, type, records, meta }`. The other is `{ total_count }` for `count=true`. `meta` requires `limit`, `sort`, `order`, `has_more`, and `next_pagination_token`. `total_count`, `filter`, and `q` stay optional properties. Show, create, update, and destroy still use the record schema.
3. REST docs use that same schema. A resource index includes `meta.filter` and `meta.q`. A nested child index does not.
4. An output field with no type in field `openapi` and no `details_schema` entry is untyped. Its schema has no `type` and the description `This field is untyped.` The gem logs a warning that names the recordable type and the field. A custom relationship has no child type. Declare its output keys on the relationship `openapi` `details_schema`, or the same warning applies.
5. `config.raise_on_untyped_output_fields` raises `ConfigurationError` instead of warning. It defaults to true when `Rails.env.test?` and false otherwise. Declare the type, or set the flag false, when a test should keep building the schema.
6. Compare [v1.29.0...v1.30.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.29.0...v1.30.0).

If you are still on `1.29.0` or older, complete
[Upgrading to 1.29.0](#upgrading-to-1290) first.

## Upgrading to 1.29.0

A capability action can publish a different input contract for each recordable type. No migration. Registrations that omit `input_contract_for:` keep the static `input_contract`.

1. Bump the host gem to `1.29.0`. Gemspec ranges stay the same.
2. Pass `input_contract_for:` when one type accepts fields another type must not list. The callable receives `type:` and returns a contract hash, an `ActionInputContract`, or nil. Nil keeps `input_contract`. A non-callable raises `ConfigurationError` at registration.
3. Read the resolved fields from `RecordingStudioApi.lookup`. `input_contract` is the contract for the `recordable_type` you passed, or the static contract when you omit the type or the hook returns nil. `input_contract_for(type)` returns that type's field hash, or nil when the hook is absent or returns nil. MCP should call `input_contract_for(type)` and use `input_contract` when the method returns nil.
4. The documentation catalog and OpenAPI request body use the same contract. A returned per-type contract replaces the request schema, including properties merged in from `openapi:` or `openapi_for:`. A nil hook keeps the previous merge.
5. `returns: :record` and `target: :public_published` stay as they were in 1.28.0. A declared 200 schema still replaces the record schema.
6. Compare [v1.28.0...v1.29.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.28.0...v1.29.0).

Details and the hook signature are in [docs/input-contract.md](docs/input-contract.md).

If you are still on `1.28.0` or older, complete
[Upgrading to 1.28.0](#upgrading-to-1280) first.

## Upgrading to 1.28.0

A caller can run an opted-in action on a published recording in another root. No migration. Registrations that omit `target:` stay scoped to the caller's root.

1. Bump the host gem to `1.28.0`. Gemspec ranges stay the same.
2. Leave existing actions alone. `target:` defaults to nil.
3. The gem that owns the recordable registers the published check for each API that should allow the cross-root read. Press kits pass `PublishedKits.readable?`. A press center passes its own check. A missing check is a 404.

   ```ruby
   RecordingStudioApi.register_public_target_check(
     "PressKit",
     api: :public,
     check: ->(recording) { PublishedKits.readable?(recording) }
   )

   RecordingStudioApi.register_capability_action(
     :contact,
     capability: :contactable,
     required_role: :edit,
     target: :public_published,
     handler: PressCenter::Contact
   )
   ```

4. Do not pass `owns_scoping: true` or `include_trashed: true` with `target: :public_published`. Registration raises `ConfigurationError`. An endpoint must already scope a recording.
5. Authorize the action's role against the caller's workspace. The guard does this when the target is outside that workspace. Do not authorize against the target.
6. Handlers may create the caller's own records under `context.root_recording`. `context.public_target?` is true for a cross-root target. That recording is read-only. `update!` and `destroy!` raise, and the row is unchanged. Do not write the target.
7. Read `target` from the Documentation Catalog and `x-target` from OpenAPI. MCP should call `HandlerGuard.capability!`, `HandlerGuard.endpoint!`, or `HandlerGuard.resolve_target!`. The check API comes from the access grant. Pass `api:` only when it is that same API. A different value raises `ArgumentError`. Do not reimplement the lookup.
8. Compare [v1.27.0...v1.28.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.27.0...v1.28.0).

If you are still on `1.27.0` or older, complete
[Upgrading to 1.27.0](#upgrading-to-1270) first.

## Upgrading to 1.27.0

Actions and named endpoints can document a record response. No migration. Response bodies stay the same.

1. Bump the host gem to `1.27.0`. Gemspec ranges stay the same.
2. Pass `returns: :record` on `register_capability_action` when the handler returns the record and `lookup` should use that type's record schema. Pass `recordable_type:` to `RecordingStudioApi.lookup` for that action.
3. Pass `returns: :record` and `recordable_type:` on `register_endpoint` when the endpoint returns that type's record. Lookup, the documentation catalog, and the OpenAPI 200 response use the record schema.
4. Leave `returns:` unset to keep today's lookup schema, `{ type: "object" }`, when no 200 schema is declared. Capability-action catalog and OpenAPI entries that already use the record schema still do.
5. A declared 200 schema on a capability action is the catalog and OpenAPI schema exactly. Record fields are not merged into it, with or without `returns: :record`. Description, other status codes, parameters, and tags still merge.
6. Any other `returns:` value raises `ConfigurationError`. An endpoint that opts in without `recordable_type:` raises `ConfigurationError`.
7. Compare [v1.26.5...v1.27.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.26.5...v1.27.0).

If you are still on `1.26.5` or older, complete
[Upgrading to 1.26.5](#upgrading-to-1265) first.

## Upgrading to 1.26.5

Not-found and generic role-refusal sentences use plain words. No migration. Status codes, error codes, and method names are unchanged.

1. Bump the host gem to `1.26.5`. Gemspec ranges stay the same.
2. `HandlerGuard::MISSING` is `We couldn't find that item, or you don't have access to it.` Do not look for `Resource was not found in this API scope`.
3. A missing parent is `We couldn't find that parent, or you don't have access to it.`
4. A missing related item is `We couldn't find that related item, or you don't have access to it.`
5. A scoped lookup that still appends the type/id hint reads `We couldn't find that item, or you don't have access to it. This id may belong to a different recording than the one this operation acts on. Pass the id of a #{expected_name}.` (`MISSING` already ends with a period; the hint is a second sentence.)
6. A required role other than edit is `You need #{role} access to do this.` Admin example: `You need admin access to do this.` Do not look for `This action needs a grant with the #{role} role or higher.` The edit sentence stays `You only have view access, so you can't change this.`
7. Compare [v1.26.4...v1.26.5](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.26.4...v1.26.5).

If you are still on `1.26.4` or older, complete
[Upgrading to 1.26.4](#upgrading-to-1264) first.

## Upgrading to 1.26.4

The edit-role refusal sentence no longer mentions grants or roles. No migration.

1. Bump the host gem to `1.26.4`. Gemspec ranges stay the same.
2. When an action needs `:edit` (or `"edit"`), the message is `You only have view access, so you can't change this.` REST and MCP both return it. Do not look for `This action needs a grant with the edit role or higher.`
3. Other required roles, including `:admin`, still use `This action needs a grant with the <role> role or higher.`
4. Compare [v1.26.3...v1.26.4](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.26.3...v1.26.4).

If you are still on `1.26.3` or older, complete
[Upgrading to 1.26.3](#upgrading-to-1263) first.

## Upgrading to 1.26.3

The one-time secret on create and rotate is a read-only text field. No migration. The response stays HTTP 201.

1. Bump the host gem to `1.26.3`. Gemspec ranges stay the same. The `flat_pack` requirement stays `>= 0.1.356`, `< 2.0`.
2. The HTML create, rotate, and access-point-move responses stay `201 Created` with `Cache-Control: no-store`. Do not add `data-turbo="false"`. Flatpack 0.2.20 shows this `201` body while Turbo is on. A `200` with no redirect still skips the secret.
3. The secret is still only in that response body. It is not in the URL, the flash, the session, a log, a hook payload, or a `data-` attribute.
4. The secret field is a read-only `FlatPack::TextInput` with a copy control, in column 1 of a two-column grid. On rotate, the new client id is a second read-only copy field. A host that replaced `access_requests/create` or `access_requests/rotate` keeps its own markup.
5. Leaving the page clears an input by setting its value to empty and removing the value attribute. Copy reads the input value. A host that replaced `access_requests/_secret_reveal_scrubber` and renders an input must clear `value`. Setting `textContent` leaves the secret in the field, and copy can still read it.
6. Compare [v1.26.2...v1.26.3](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.26.2...v1.26.3).

If you are still on `1.26.2` or older, complete
[Upgrading to 1.26.2](#upgrading-to-1262) first.

## Upgrading to 1.26.2

Rotate and Revoke move to the top-right page actions. No migration. The one-time secret screens stay HTTP 201.

1. Bump the host gem to `1.26.2`. Gemspec ranges stay the same.
2. The HTML create, rotate, and access-point-move responses stay `201 Created`. Do not look for `200`. Turbo Drive 8 (turbo-rails 2.0.23) shows the secret from the `201` body. The same form posted to a `200` with no redirect raises `Form responses must redirect to another location` and leaves the person on the form, so the secret is skipped.
3. The secret is still only in that response body. It is not in the URL, the flash, the session, or a later page. The response still sends `Cache-Control: no-store`.
4. On the gem edit page, Rotate and Revoke are page actions in the layout's top-right slot. They still confirm. They stay hidden when the key is already revoked. A host that replaced `access_requests/edit` keeps its own buttons.
5. Compare [v1.26.1...v1.26.2](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.26.1...v1.26.2).

If you are still on `1.26.1` or older, complete
[Upgrading to 1.26.1](#upgrading-to-1261) first.

## Upgrading to 1.26.1

The new and edit key forms are a two-column grid. Fields sit in the first column. No migration.

1. Bump the host gem to `1.26.1`. Gemspec ranges stay the same.
2. Stop posting `api_client[root_type]` on the new-key form. The current root still chooses the API. A posted `root_type` is ignored. The requests chart link no longer keeps a `root_type` query.
3. Rotate and Revoke on the gem edit page sit with the form, on the trailing edge of the first column. A host that replaced `access_requests/edit` keeps its own actions.
4. Compare [v1.26.0...v1.26.1](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.26.0...v1.26.1).

If you are still on `1.26.0` or older, complete
[Upgrading to 1.26.0](#upgrading-to-1260) first.

## Upgrading to 1.26.0

Keys follow the root they were created in. No migration. `api_management_authorization_required` is gone.

1. Bump the host gem to `1.26.0`. Gemspec ranges stay the same.
2. Declare one root recordable type on every API, including the public API. The public API uses `config.root_type`. A named API uses `api.root_type`. A blank `root_type` raises `ConfigurationError` at boot. Two APIs cannot use the same type.

   ```ruby
   RecordingStudioApi.configure do |config|
     config.root_type = "Workspace"

     config.api :operations do |api|
       api.root_type = "AdminRoot"
     end
   end
   ```

3. Delete `config.api_management_authorization_required` and `api.api_management_authorization_required`.
4. Stop passing `api:` to `ProvisionApiClient`, `ProvisionAccessRequest`, and `IssueTestCredential`. The access point's root type chooses the API. Stop accepting `api_key` on the new-key form.
5. A token works only while its human owner can still open that root, and only on the API bound to that root's type. Creating a key runs that same check and refuses when the owner cannot open the root. A key list on one root does not show keys from another.
6. Compare [v1.25.0...v1.26.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.25.0...v1.26.0).

If you are still on `1.25.0` or older, complete
[Upgrading to 1.25.0](#upgrading-to-1250) first.

## Upgrading to 1.25.0

Resource operations may name a widget id. No migration. Registrations that omit `ui:` stay as they were in 1.24.0.

1. Bump the host gem to `1.25.0`. Gemspec ranges stay the same.
2. Pass `ui:` on a resource operation when an MCP App should open a widget for that type's CRUD operation. A list of symbols is still valid and stores no widget id:

   ```ruby
   RecordingStudioApi.register_recordable_type_api(
     "PressKit",
     operations: {
       index: true,
       show: { ui: "presskits.card" }
     }
   )
   ```

3. Look the string up with the operation name, the recordable type, and the same named API as other lookups. Version profiles do not apply to resource operations:

   ```ruby
   RecordingStudioApi.ui_for(:show, api: :public, recordable_type: "PressKit")
   RecordingStudioApi.actions_for_ui("presskits.card", api: :public)
   ```

4. MCP named tools still have their own names (`show_press_kit`). `ui_for` keys off the API operation (`:show`) plus `recordable_type:`, not the MCP tool name. Endpoints and capability actions keep looking up by their registered names.
5. Changing a widget id on a resource operation on reload raises `ConfigurationError` until the process restarts.
6. Do not put widget HTML or component classes in this gem.
7. Compare [v1.24.1...v1.25.0](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.24.1...v1.25.0).

If you are still on `1.24.0` or older, complete
[Upgrading to 1.24.1](#upgrading-to-1241) first.

## Upgrading to 1.24.1

The Admin API latency widget reports p95 as a number. No migration.

1. Bump the host gem to `1.24.1`. Gemspec ranges stay the same.
2. `widgets.recording_studio_api.admin.api_latency_last_four_weeks` returns the p95 duration as a number. The unit is `metadata[:unit_label]` (`ms`). `period_label` stays `Last 4 weeks`. Recording Studio Admin compacts that number and shows the unit beside it.
3. Compare [v1.24.0...v1.24.1](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.24.0...v1.24.1).

## Upgrading to 1.24.0

Id writes can pass `owns_scoping: true`. No migration. Reads stay as they were in 1.23.0.

1. Bump the host gem to `1.24.0`. Gemspec ranges stay the same.
2. Registration accepts `owns_scoping: true` on `update`, on a POST/PATCH/PUT capability action with an edit role, and on a POST/PATCH/PUT endpoint that captures a recording id. Dispatch skips `ScopedRecording.find!`. The handler receives a nil recording and the raw route id. The guard still runs `authorize_recording!` on the grant anchor, the same way `authorize_unscoped_endpoint!` does. Auth goes through Accessible. A view-only token is HTTP 403 before the handler runs.
3. The handler must load the recording (for Support, `TicketAccess.find_recording!`). An unowned or unknown id is HTTP 404 from the handler.
4. Nested relationship writes keep grant lookup. `create` and `destroy` still raise `ConfigurationError`. A GET, or built-in index or show, whose effective role is later `:edit` still uses grant lookup. `required_role: :view` on POST is still rejected for `owns_scoping`. `trashed_semantics` is still rejected with `owns_scoping`.
5. Compare [v1.23.0...v1.24.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.23.0...v1.24.0).

```ruby
RecordingStudioApi.register_resource_handler(
  "RecordingStudioSupport::SupportTicket",
  :update,
  owns_scoping: true,
  handler: RecordingStudioSupport::Api::TicketUpdate
)
```

## Upgrading to 1.23.0

Delegated OAuth tokens authorize the signed-in user. No migration.

1. Bump the host gem to `1.23.0`. Gemspec ranges stay the same.
2. On an `authorization_code` token, `AccessGrant#actor` is `authorized_by` (the person who signed in). `#owner` is that same person, not `api_client.owner` and not the app's `RecordingStudio::Access` actor. `authorize!` still takes the lower of the token grant role and `RecordingStudioAccessible.role_for`. Writes use that user as the event actor and keep the API client as `impersonator`.
3. `client_credentials` and API-key tokens with no `authorized_by` are unchanged. `AccessGrant#actor` stays the access recording actor. `#owner` still prefers `api_client.owner`.
4. An `authorization_code` token that still has an `oauth_authorization` but no `authorized_by` (the signed-in user was deleted) does not fall back to the app actor or `api_client.owner`. `#actor` and `#owner` stay blank and the write is refused.
5. Compare [v1.22.0...v1.23.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.22.0...v1.23.0).

## Upgrading to 1.22.0

Server-chosen create parent. No migration. Creates that do not opt in are unchanged.

1. Bump the host gem to `1.22.0`. Gemspec ranges stay the same.
2. Pass `create_parent: :server` and a `parent_resolver:` callable on `register_recordable_type_api` when the built-in create should choose the parent. The resolver receives the resource operation context and returns a recording or an id. The engine loads that recording again from the client's accessible scope and root. A result outside that scope is HTTP 404 `not_found`, the same as an out-of-scope `parent_id`. Omit `parent_resolver` and registration raises `RecordingStudioApi::ConfigurationError`.
3. Pass `parent: :server` on `register_resource_handler(type, :create, ...)` when a custom create handler chooses the parent. No resolver. The handler's `context.parent_recording` is nil on a top-level create. A nested create still passes the parent from the URL.
4. Pass `parent: :server` on `register_capability_action(..., creates: true)`. `parent: :server` without `creates: true` raises `ConfigurationError`. `parent_id` is dropped from that action's request schema and ignored if a client still sends it.
5. OpenAPI and `DocumentationCatalog` omit `parent_id` from that create body. The catalog endpoint includes `parent: "server"`. The OpenAPI operation includes `x-parent: "server"`. MCP should drop `parent_id` from the tool schema when it reads that flag. `root_allowed?` alone still treats a non-root type as requiring `parent_id`.
6. A client `parent_id` on an opted-in create is ignored. It does not change the parent and it does not change the idempotency fingerprint. Ignoring it keeps a client from placing the record somewhere else, and it lets a caller that still sends the old required field succeed. The resolved parent is checked against the grant, so the ignored value cannot widen access.
7. Compare [v1.21.7...v1.22.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.7...v1.22.0).

```ruby
RecordingStudioApi.register_recordable_type_api(
  "Note",
  create_parent: :server,
  parent_resolver: ->(context) { context.root_recording },
  serializer: ->(note, **) { { body: note.body } },
  output_keys: %i[body],
  writable_attributes: %i[body]
)

RecordingStudioApi.register_resource_handler(
  "RecordingStudioSupport::SupportTicket",
  :create,
  handler: RecordingStudioSupport::Api::TicketOpen,
  parent: :server
)
```

## Upgrading to 1.21.7

Clearer API error wording. No migration. HTTP statuses and error codes stay the same.

1. Bump the host gem to `1.21.7`. Gemspec ranges stay the same.
2. A scoped id that is not in the grant still returns HTTP 404 `not_found`. The message still starts with `Resource was not found in this API scope` and now adds that the id may belong to a different recording than the one this operation acts on, naming only the expected public type. It does not say what an out-of-scope id actually is. A nested child route that is given a parent or other in-scope recording of the wrong type uses the 1.21.6 type-mismatch wording. A nested child id that is the right type but not a child of that parent uses the generic hint only.
3. An Accessible role that is too low still returns HTTP 403 `forbidden`. The message names the role the action requires (`This action needs a grant with the admin role or higher.`), not the grant's own role. Role checks stay in Accessible; this gem only changes the wording. Validation `error.message` is still `full_messages`.
4. Compare [v1.21.6...v1.21.7](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.21.6...v1.21.7).

## Upgrading to 1.21.6

Wrong-type scoped ids keep HTTP 404. The message names public types. No migration.

1. Bump the host gem to `1.21.6`. Gemspec ranges stay the same.
2. `ScopedRecording.find!` still raises `NotFoundError` when the id is in the grant but the recordable type does not match. The default message now uses the registered public type (the same fallback as a missing `parent_id` on create), names the type of the given id when that recording is in scope, and tells the caller to pass an id of the expected type. Pass `type_mismatch:` to keep a custom string. Authorization is still Accessible.
3. Compare [v1.21.5...v1.21.6](https://github.com/bowerbird-app/RecordingStudio_API/compare/v1.21.5...v1.21.6).

## Upgrading to 1.21.5

Create-only inputs use the existing writable and immutable lists. No migration. Registration options stay the same.

1. Bump the host gem to `1.21.5`. Gemspec ranges stay the same.
2. A create-only input is a name in `writable_attributes` and `immutable_fields`. `RecordingStudioApi.lookup` shows it on `:create` and omits it on `:update`. Built-in create assigns it with the other writable attributes. Update ignores it. Put the field on `details_schema` when the create contract should copy a type. Authorization stays in Accessible.
3. Compare [v1.21.4...v1.21.5](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.4...v1.21.5).

```ruby
RecordingStudioApi.register_recordable_type_api(
  "RecordingStudioPresskits::CreditLine",
  writable_attributes: %i[role credit_id],
  immutable_fields: %i[credit_id],
  openapi: {
    details_schema: {
      type: "object",
      properties: {
        role: { type: "string" },
        credit_id: { type: "string" }
      }
    }
  }
)
```

## Upgrading to 1.21.4

Create `parent_id` errors name the public type. No migration. HTTP status stays 422.

1. Bump the host gem to `1.21.4`. Gemspec ranges stay the same.
2. A top-level create that is missing `parent_id` now says `parent_id is required for PressKit` (the registered `public_name`) instead of `parent_id is required for RecordingStudioPresskits::PressKit`. The create-with-no-parent message uses the same public name. An unregistered type still uses the class name.
3. Compare [v1.21.3...v1.21.4](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.3...v1.21.4).

## Upgrading to 1.21.3

Additive lookup metadata. No migration. HTTP responses and OpenAPI stay the same.

1. Bump the host gem to `1.21.3`. Gemspec ranges stay the same.
2. `RecordingStudioApi.lookup` create and update field hashes now copy `enum` and nested `items` / `properties` from `DocumentationCatalog.attributes_schema_for` (the same write schema OpenAPI already uses). Create sets `required: true` and `allow_blank: false` when `details_schema` lists the field as required. Update always reports `required: false`. `allow_blank` is also false when the field schema has `minLength` of 1 or more. Fields without that schema stay `{ type: :string, required: false, allow_blank: true }`.
3. A field listed in `details_schema`'s `required` list is now advertised to MCP as required on create.
4. Compare [v1.21.2...v1.21.3](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.2...v1.21.3).

## Upgrading to 1.21.2

Controller extensions reach `ActionController::API` controllers. No migration. Routes, parameters, and authentication are unchanged.

1. Bump the host gem to `1.21.2`. Gemspec ranges stay as in `1.21.1`.
2. `config.hooks.extend_controller` applies to `ActionController::Base` and `ActionController::API`, including `RecordingStudioApi::ApiController`. Register the extension before that controller loads. Prepare applies it to controllers already loaded, and autoload applies it when the controller loads.
3. A rescue registered for `:ApiController` now handles API requests. Moveable's move conflict rescue returns 409 with code `conflict` instead of an unhandled 500 when `RecordingStudio::Moveable::Api::Conflict` is raised.
4. Compare [v1.21.1...v1.21.2](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.1...v1.21.2).

## Upgrading to 1.21.1

CI only. No migration. Host apps are unchanged.

1. Bump the host gem to `1.21.1`. Gemspec ranges stay the same.
2. Compare [v1.21.0...v1.21.1](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.21.0...v1.21.1).

## Upgrading to 1.21.0

Dependency pins only. No migration in this gem. Behavior of this gem is unchanged.

1. Bump the host gem to `1.21.0`. Gemspec ranges stay Recording Studio `>= 7.7.0`, `< 8.0`, Accessible `>= 0.50.0`, `< 2.0`, Logs `>= 0.8.0`, `< 2.0`, Metrics `>= 0.9.0`, `< 2.0`, Moveable `>= 5.0`, `< 7.0`, Trashable `>= 0.17.0`, `< 2.0`, and FlatPack `>= 0.1.356`, `< 2.0`.
2. Development and dummy pins are Recording Studio `~> 7.8` / `v7.8.0`, FlatPack `~> 0.2` / `v0.2.0`, Accessible `~> 0.58` / `v0.58.0`, Cache `~> 0.8` / `v0.8.0`, Icons `~> 0.5` / `v0.5.0`, Logs `~> 0.9` / `v0.9.0`, Metrics `~> 0.10` / `v0.10.0`, Moveable `~> 6.1` / `v6.1.0`, Root Switchable `~> 0.17` / `v0.17.0`, and Trashable `~> 1.3` / `v1.3.0`. Admin stays `~> 2.19` / `v2.19.1`.
3. Host apps MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations if they have not. The dummy app already includes those migrations. Do not add another copy.
4. flat_pack 0.2.0 is supported; hosts moving to 0.2 must remove the manual `flat_pack/heroicons` importmap pin and any `flat-pack--icon` controller registration.
5. Compare [v1.20.0...v1.21.0](https://github.com/bowerbird-app/RecordingStudio_api/compare/v1.20.0...v1.21.0).

## Upgrading to 1.20.0

Additive. No migration. HTTP responses and OpenAPI stay the same.

1. Bump the host gem to `1.20.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. Pass `sensitive: %i[destroy]` on `register_recordable_type_api` to add those operations to the named API's defaults. Public registrations stay not sensitive except the listed names. An operations or other named API stays sensitive for every operation. Pass `sensitive: true` or `false` on `register_capability_action` and `register_endpoint`. Omit the keyword to keep the default: not sensitive on the public API, sensitive on an operations or other named API.
3. An unknown operation name in `sensitive:` raises `RecordingStudioApi::ConfigurationError` at registration.
4. Call `RecordingStudioApi.lookup` to read the registered handler, input contract, output schema, sensitive flag, and named APIs for a type operation, capability action, or named endpoint. Dispatch still goes through that handler so Accessible authorization is unchanged.

```ruby
RecordingStudioApi.register_recordable_type_api(
  "Page",
  operations: %i[index show create update destroy],
  sensitive: %i[destroy],
  serializer: ->(page, **) { { title: page.title } },
  output_keys: %i[title]
)

RecordingStudioApi.lookup(api: :public, recordable_type: "Page", operation: :destroy)
RecordingStudioApi.lookup(api: :public, action: :publish)
RecordingStudioApi.lookup(api: :public, endpoint: :ping)
```

## Upgrading to 1.19.0

Built-in create now compares a request fingerprint. No migration. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.

1. Bump the host gem to `1.19.0`.
2. A built-in create that repeats an `Idempotency-Key` with the same HTTP method, path, and body still returns the stored response for 24 hours.
3. A repeat with a different body returns 422 and does not create a record. The body is `{ "error": { "code": "idempotency_key_reused", "message": "Idempotency key already used with different parameters" } }`.
4. Create entries stored before this version have no fingerprint. They still replay until they expire, including when the new request body differs.
5. `Idempotency.replay` passes its digest to `IdempotencyStore.fetch`. A `creates: true` action that reused a key with different input now raises `RecordingStudioApi::IdempotencyKeyMismatchError` (`idempotency_key_reused`) instead of `invalid_input`.
6. Other gems call `RecordingStudioApi::IdempotencyStore.fetch` and `write` with `fingerprint:`. Compute a request digest with `IdempotencyStore.fingerprint(method:, path:, params:)`, or pass `fingerprint:` to `Idempotency.replay`. A mismatch raises `IdempotencyKeyMismatchError`. Rescue that class and pass `code` and `message` through. Omit `fingerprint:` to keep the previous replay behavior.
7. Keys stay isolated per API and client. A `register_resource_handler` for `create` still replays without comparing the body.

## Upgrading to 1.18.0

Additive for existing actions. No migration. An action that does not pass `creates: true` ignores `Idempotency-Key`. Plain create still returns the first stored response when a retry sends a different body.

1. Bump the host gem to `1.18.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. Pass `creates: true` on a capability action that creates a record. Pass it on `register_resource_handler` when that handler is the member action. The member path replays when either registration sets the flag.
3. Send `Idempotency-Key`. The same key and the same input return the first successful JSON and status for 24 hours. The same key with different input returns 422 `invalid_input`. A new key runs the action again.
4. A `register_resource_handler` for `create`, including a nested create, now replays that header. The handler runs once. The retry returns the stored JSON. The body is not compared, matching plain create.
5. MCP should call `RecordingStudioApi::Idempotency.replay` for an action. `client_id` comes from `RecordingStudioApi::Idempotency.client_id`. Pass `action`, `recording_id`, and `input`. The block returns `{ json:, status: }`. Omit `input` only when a different body should still replay the first response. Omit `action` and `recording_id` only for the plain create key.

```ruby
RecordingStudioApi.register_capability_action(
  :attach,
  capability: :attachable,
  creates: true,
  handler: AttachFile
)

RecordingStudioApi::Idempotency.replay(
  api: context.api_key,
  client_id: RecordingStudioApi::Idempotency.client_id(api_client: context.api_client, actor: context.actor),
  key: context.idempotency_key,
  action: "attach",
  recording_id: context.recording&.id,
  input: context.params
) { { json: payload, status: :created } }
```

## Upgrading to 1.17.1

Dependency pins only. No migration in this gem. Behavior of this gem is unchanged.

1. Bump the host gem to `1.17.1`. Gemspec ranges stay Recording Studio `>= 7.7.0`, `< 8.0`, Accessible `>= 0.50.0`, `< 2.0`, Logs `>= 0.8.0`, `< 2.0`, Metrics `>= 0.9.0`, `< 2.0`, Moveable `>= 5.0`, `< 7.0`, Trashable `>= 0.17.0`, `< 2.0`, and FlatPack `>= 0.1.356`, `< 2.0`.
2. Development and dummy pins are Recording Studio `v7.7.2`, FlatPack `v0.1.379`, Accessible `v0.54.1`, Cache `v0.7.1`, Icons `v0.4.2`, Logs `v0.8.2`, Metrics `v0.9.2`, Moveable `v6.0.3`, Root Switchable `v0.16.1`, and Trashable `v1.2.3`. Admin stays `v2.19.0`.
3. Host apps MUST run the Recording Studio 7.4, 7.5 and 7.7 migrations. The dummy app already includes those migrations. Do not add another copy.

## Upgrading to 1.17.0

Additive. No migration. A column `default_order` and an unnamed callable keep their current behavior.

1. Bump the host gem to `1.17.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. Pass a name when clients should request a computed order. `order` takes the authorized relation and a direction, `"asc"` or `"desc"`. `direction:` is optional and defaults to `asc`. That direction is used when the client omits `order`.

```ruby
RecordingStudioApi.register_recordable_type_api(
  "RecordingStudioPresskits::KitSection",
  default_order: {
    name: "position",
    order: ->(recordings, direction) {
      sql_direction = direction == "desc" ? "DESC" : "ASC"
      recordings.joins(<<~SQL.squish)
        LEFT OUTER JOIN section_positions
          ON section_positions.recording_id = recording_studio_recordings.id
      SQL
      .reorder(Arel.sql("section_positions.position #{sql_direction}"))
    }
  }
)
```

3. `sort=position&order=desc` runs that callable inside the already authorized relation. The list intersects the result with those authorized ids. `id` is the tiebreaker in the same direction. Pages use an offset cursor, the same cursor an unnamed callable uses.
4. Omitting `sort` still applies the named order. `order=desc` without `sort` changes its direction. An unnamed callable still returns 422 for `order` without `sort`, and still appends `id` ascending.
5. The name is added to the allowed sort values and to the OpenAPI `sort` enum. An unknown sort is still 422 with `sort must be one of: ...`.
6. Registration raises `ConfigurationError` for an invalid name, a reserved name (`created_at` or `default_order`), a name that is already a sortable attribute, a direction other than `asc` or `desc`, or a callable that does not take the relation and a direction.

## Upgrading to 1.16.0

Additive. No migration. Lists that do not declare `default_order` still sort by `created_at`. Idempotent creates still replay the first response.

1. Bump the host gem to `1.16.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. Pass `default_order:` to `register_recordable_type_api` when a collection should not default to `created_at`. A column is `{ name: :asc }` or `{ created_at: :desc }`. A column on the recording is ordered there. `recording_studio_orderable` stores position on the recording as `recording_studio_orderable_position`, so `{ recording_studio_orderable_position: :asc }` is enough when that column exists. Any other column must be on the recordable table. A callable receives the already authorized relation and returns an ordered relation of the same model. Use a callable to join a position that is not a column on the recording. This gem does not depend on orderable.
3. An explicit `sort` query parameter replaces `default_order`. For a column default, an `order` parameter without `sort` changes that column's direction. For a callable, pass `sort` before `order`. Sending `order` alone returns 422.
4. `id` is the tiebreaker, in the same direction as a column sort. A callable gets `id` ascending after its own order. Column sorts keep keyset pagination. A callable uses an offset cursor so the page stays on that order.
5. The order runs on the relation the list already authorized. A callable that drops those filters is intersected back to that relation. A record outside the grant stays out of the list. Show of that record is still 404. A view key is still 403 on a write.
6. OpenAPI sets the `sort` and `order` defaults from a column `default_order` when that column is a client sort field. A callable removes the `created_at` default and says the registered order applies when `sort` is omitted. The response `meta.sort` is `default_order` in that case. Pass that value back, or omit `sort`, to keep the callable order.
7. When Redis is unavailable and `Rails.cache` is `MemoryStore` or `NullStore`, the first idempotency read or write logs: `[RecordingStudioApi] idempotency keys are not durable. Redis is unavailable (Redis client is missing) and Rails.cache is ActiveSupport::Cache::MemoryStore, which is process-local and keeps keys in this process only.` A reachable Redis client does not log it. `NullStore` still cannot replay.

## Upgrading to 1.15.0

Behavior change. No migration. A role is read on the recording being checked.

1. Bump the host gem to `1.15.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.50.0`, `< 2.0`.
2. A token's effective role is still the lower of the grant role and the owner's role. The owner's role is `RecordingStudioAccessible.role_for` on that recording. `role_for` walks the recording and its ancestors, so a grant several levels up still applies, including when the recording or an ancestor is trashed. A direct grant on the trashed recording counts. `include_trashed: true` is still required for that recording to be in scope. Without it, kept lookups stay empty and show returns 404.
3. `AccessManagementPolicy#maximum_assignable_role_for` returns `role_for`. `can_assign_role?` still requires the actor to manage that recording, and it refuses a role Accessible's role ceiling would refuse. Creating or updating a grant still goes through `GrantRecordingAccess` and `UpdateRecordingAccess`.

## Upgrading to 1.14.4

Deletion only. The project is pre-production, so regenerate the schema instead of keeping the removed migrations. Tokens and credentials stay recordings. `ApiDailyMetric` and the admin widgets are unchanged.

1. Bump the host gem to `1.14.4`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Logs `>= 0.8.0`, `< 2.0`.
2. Delete installed copies of these migrations: `backfill_recording_studio_api_credential_recordings`, `backfill_recording_studio_api_access_token_recordings`, `create_recording_studio_api_oauth_clients`, `create_recording_studio_api_oauth_authorization_codes`, `backfill_recording_studio_api_oauth_authorization_code_recordings`, `create_recording_studio_api_oauth_grant_sessions`, `create_recording_studio_api_oauth_session_access_tokens`, `create_recording_studio_api_oauth_refresh_tokens`, `isolate_recording_studio_api_client_access_recordings`, `create_api_request_log_summaries`, and `drop_api_request_log_summaries`.
3. Keep `remove_mobile_oauth_from_recording_studio_api`. It removes `oauth_grant_session_id` from `recording_studio_api_api_request_logs` (that column is created with the log table) and deletes leftover mobile OAuth recordings and their events. It does not drop OAuth tables. Those tables are not created.
4. A fresh migrate does not create the mobile OAuth tables or the summary tables. The resulting schema matches a database that already ran the old create-and-drop pair. If `recording_studio_api_api_request_day_summaries`, `recording_studio_api_api_request_latency_day_summaries`, or `recording_studio_api_api_request_day_metric_rollups` are still present, drop them.
5. Delete `config.logs_summaries_enabled` from the initializer. The setter is gone. A YAML key with that name is ignored.
6. Delete any schedule for `recording_studio_api:api_request_logs:backfill_classifications`. New request logs already store arrival time, latency bucket, and names.
7. API request logs still register with Logs (root column, no partitions, indefinite retention) and do not declare aggregatable columns. Do not schedule Logs aggregation jobs for that table. Nightly `recording_studio_api:api_metrics:maintain` is unchanged.

## Upgrading to 1.14.3

No behavior change beyond 1.14.2. No migration.

1. Bump the host gem to `1.14.3`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. Authentication and access checks call `Recording#kept?`. That includes the credential recording check from 1.14.2, the access recording, the API client recording, and the root. Relation filters stay on `Recording.kept`. SQL filters stay on `RecordingStudio.kept_sql`.
3. A root is `root_recording_or_self`. An Access recording's access point is its parent.

## Upgrading to 1.14.2

Behavior change. No migration. An API key whose own recording is trashed no longer authenticates.

1. Bump the host gem to `1.14.2`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. `ApiCredential#active_for_authentication?` requires the credential recording to exist and `Recording#kept?` to be true. A trashed or missing credential recording is inactive, including when the access recording and the API client recording are still kept. Rotate or restore that credential before the key can sign in again.

## Upgrading to 1.14.1

Behavior change. No migration. A missing parent is not a root.

1. Bump the host gem to `1.14.1`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. A root is a recording whose type is declared `root: true` and whose `root_recording_id` equals its id (`Recording#root?`). A parentless recording of any other type is an orphan. Core writes `root_recording_id = id` on every parentless insert, so that column alone does not make a root.
3. A `root_type` filter and `bin/rails recording_studio_api:provision_admin` select `root_recording_id = id` among declared root types only. An orphan is skipped. A configured admin root type that is not declared `root: true` is skipped.
4. An API keys list `root_recording_id` must pass `root?`. An orphan returns 403. When that list has one access point and the access point is not a root, the subtitle names the access point.

## Upgrading to 1.14.0

No behavior change for declared roots. No migration.

1. Bump the host gem to `1.14.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`.
2. A recording is a root when `root?` is true. Token authentication loads that root with `RecordingStudio.root_recording_id_for` and still rejects a trashed root. Access-point labels for a root still use the recordable type. A nested access point still uses its name.
3. A `root_type` filter still matches parentless recordings of that type. Core 7.7.0 does not ship a roots scope, so that query stays here.
4. List `filter`, `q`, and recordable `sort` are unchanged. Core's `recordable_filters` and `recordable_order` run inside `recordings_query` on a root. They do not apply to an already authorized relation, and they do not cover search or keyset order.

## Upgrading to 1.13.0

Behavior change. No migration. Authorization checks no longer write, and moving a key does not re-parent it.

1. Bump the host gem to `1.13.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.50.0`, `< 2.0`.
2. After the admin root recording exists, run `bin/rails recording_studio_api:provision_admin` once per admin root, or call `RecordingStudioApi::Admin::ApiAuthorization.provision!(api:, root_recording:, actor:)` for one API. The task calls `provision!` for every configured API. Calling it again returns the same recording. There is no generator and no boot-time write.
3. `authorized?` and `recording_for` only read. A missing recording denies the check. Admin screens, section visibility, documentation access, and protected-API provisioning no longer create it. The admin screen responds 403 and names `provision!` and `recording_studio_api:provision_admin`.
4. Changing an API key's access point creates a new client with `ProvisionApiClient` on the selected access point, then revokes the old Access grant and the old client's credentials and access tokens in that same transaction. A refused revoke rolls the new client back. The edit form still saves with the same fields. The response shows the new secret once.
5. `Recording#record` on Recording Studio `7.7.0` does not accept `idempotency_key`. Provisioning passes that key to `RecordingStudio.record!`, which is the write `Recording#record` wraps.

## Upgrading to 1.12.0

Behavior change. No migration. Accessible owns the Access model, and the legacy token digest is gone.

1. Bump the host gem to `1.12.0`. Require Accessible `>= 0.50.0`, `< 2.0`. Development and dummy pins are tag `v0.50.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0`. `recording_studio_admin` is not a gemspec dependency. When the host loads it, the version must be `>= 2.19.0`. Development and dummy pins are tag `v2.19.0`.
2. Delete any host copy of `RecordingStudio::Access`. This gem no longer defines that model. Accessible loads its own, including the creation guard. Create grants with `RecordingStudioAccessible.grant_access`. A direct `RecordingStudio::Access.create!` is invalid.
3. `RecordingStudioApi::AccessPolicy` and `AccessManagementPolicy#authorized_for_root_recording?` are gone. Recording checks stay on `authorized_for_recording?`, which calls `RecordingStudioAccessible.authorized?`.
4. Digests are HMAC-SHA256 with the pepper only. Remove `config.token_digest_legacy_verify`. Unsalted SHA256 digests no longer match and are not rewritten. Rotate those credentials before booting this version.
5. Add `config/recording_studio_api.yml` if the host does not have one. A missing file, invalid YAML, or a failure while reading `config.x.recording_studio_api` raises during boot. The install template is the starting point.
6. Delete any host prepend on `RecordingStudioAdmin::Filters::SelectFilter` that applied `default:`. Admin `2.19.0` does that. A missing param uses the default when it is allowed. A blank param, including All, means all. A loaded Admin gem older than `2.19.0` raises while this gem loads. A host that does not install Admin is unchanged.
7. `Integration.actor_access_recordings` and `AccessManagementPolicy#access_recordings` call `RecordingStudioAccessible.access_grants_for(actor:)`. That relation is the actor's kept Access recordings on every root.

## Upgrading to 1.11.0

Behavior change. No migration. `DELETE` follows the recordable type.

1. Bump the host gem to `1.11.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Trashable `>= 0.17.0`, `< 2.0`.
2. When `RecordingStudio.capability_enabled?(:trashable, for: type)` is true, `DELETE` calls `recording_studio_trashable_trash!` with the request actor and impersonator. Trashable checks permission, writes the trashed events, and includes children. The recording stays, with `trashed_at` set. Default lists omit it and show returns 404. The response `deleted_via` is `trashed`.
3. When the type is not trashable, `DELETE` calls `Recording#destroy!`. Core refuses a recording that still has children (`dependent: :restrict_with_error`). The API returns 422 with that message. Core removes that recording's events through the association `delete_all`. The immutable recordable snapshot stays. `deleted_via` is `destroyed`.
4. The edit role is still required before either path. A view key gets 403. `DELETE` does not call `recordable.destroy!` and does not rescue `ActiveRecord::ReadOnlyRecord`.
5. Permanent deletion is Trashable's `trashable_purge` action (`POST .../actions/trashable_purge`), which requires admin. This gem does not add a second purge route. Trashable registers that action when its engine is loaded. It is available on a trashable type when capability actions are automatic (the default) or the type lists `trashable_purge`. The item must already be in the trash.

## Upgrading to 1.10.0

Behavior change. No migration. The admin API keys list follows Accessible.

1. Bump the host gem to `1.10.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.49.0`, `< 2.0`.
2. The keys list, the requests screen, and the most-used widget use `root_recording_ids_for` and then one `authorized_recordings` call per workspace, at `access_management_edit_role`. Keys stay on access points in that set. A folder admin sees keys on that folder and its descendants. A sibling stays out. A workspace view grant does not add keys. A dependent grant follows the manager chain, including a role the manager no longer holds. A workspace admin still sees every key in the workspace.
3. A selected root is a root only when `RecordingStudio.root_recording?` says so. One selected root asks Accessible about that workspace only.

## Upgrading to 1.9.0

Behavior change. No migration. Access management follows the recording.

1. Bump the host gem to `1.9.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.49.0`, `< 2.0`.
2. `AccessManagementPolicy#can_view_recording?` and `#can_manage_recording?` authorize that recording through Accessible. A grant on one folder no longer manages API clients or grants for the rest of the workspace, and it no longer provisions on a recording the actor can only view.
3. `manageable_root_recordings` is the roots the actor can manage. `manageable_recordings` is every recording they can manage, from `authorized_recordings`. The new-key form, the API keys screen, and test-credential access points use that set. `can_manage_any_recording?` uses `authorized_recording_ids`.
4. An actor who can manage a folder still creates keys on that folder and its descendants. A workspace admin still manages the workspace. A viewer still cannot provision.

## Upgrading to 1.8.0

Behavior change. No migration. Unscoped registered endpoints check the key's role.

1. Bump the host gem to `1.8.0`. Stay on Recording Studio `>= 7.7.0`, `< 8.0` and Accessible `>= 0.49.0`, `< 2.0` from 1.7.0.
2. A registered endpoint with no `:id` or `:recording_id`, or with `scope_id: false`, calls `access_grant.authorize!` on the grant anchor before the handler. Membership is the 1.7.0 `authorized_recordings` relation for that anchor. The role is `authorization_role`: `:view` for GET, `:edit` for every other verb, or `required_role` when that is set. The effective role is the lower of the key grant and the owner's current role. A view key gets 403 on an unscoped write. A key whose owner lost access gets that same 403. The handler does not run. `recording` stays nil.
3. Pass `required_role:` on every non-GET endpoint that sets `scope_id: false`. Registration raises `ConfigurationError` when it is missing. GET still defaults to `:view`. A path with no recording id still defaults a non-GET to `:edit`.
4. Users `>= 0.33.0` and Notifications `>= 0.19.3` already declare those roles. Older Notifications releases need `required_role: :view` on `mark_read`, `mark_unread`, `archive`, `unarchive`, and PATCH preferences to keep view-key access. A write that should require edit passes `required_role: :edit`.

An `owns_scoping` read that captures a recording id still skips lookup and `authorize!` on that id. There is no write opt-out.

## Upgrading to 1.7.0

No migration in this gem. Lists read through Accessible `authorized_recordings`.

1. Bump the host gem to `1.7.0`.
2. Allow `recording_studio` `>= 7.7.0`, `< 8.0` and `recording_studio_accessible` `>= 0.49.0`, `< 2.0`. This release is developed against core `7.7.0` and Accessible `0.49.0`.
3. Run Recording Studio's migrations through `7.7.0`. That includes the `7.5.0` root invariant (`root_recording_id` not null, parent/root foreign key, parentless check) and the `7.7.0` replacement of `index_rs_recordings_on_root_recording` with `index_rs_recordings_on_root_created_at_id` on `(root_recording_id, created_at, id)`, newest first.

A token's visible recordings are `RecordingStudioAccessible.authorized_recordings` for the owner, rooted at the grant anchor, at view. The list passes its scope (resource type and filters) into that call. Pagination then applies the keyset, order, and limit. Included children use the same authorized relation. `authorize!` still uses the lower of the grant role and the owner's role. The key's own access row does not widen either set. Revoking or downgrading the owner changes the token on the next request. A key with no owner sees nothing.

The ids match `authorized_recording_ids` on valid `root_recording_id` data. A sibling of the grant anchor stays out.

## Upgrading to 1.6.0

Additive. No migration. Payloads, auth, routes, and OpenAPI stay the same.

1. Bump the host gem to `1.6.0`.
2. Pass `public_name:` to `register_recordable_type_api` when the short name should differ from the class name without its namespace.
3. Give two types in the same named API different public names when the short names match.

A blank or omitted `public_name:` uses the class name without its namespace. `RecordingStudioPresskits::PressKit` becomes `PressKit`. The value is a string identifier with no spaces.

`registration.public_name` reads that name. `RecordingStudioApi.recordable_type_for_public_name(name, api: :public)` returns the type string for that named API, or nil. It checks the public name first, then the exact full class name. The full class name still works with `recordable_registration_for`.

Boot validation raises `RecordingStudioApi::ConfigurationError` when one named API, including the public API, has two types with the same public name. The message names both classes and the public name. The same public name on two different named APIs is allowed. A later registration of the same type cannot replace an established public name with a different one.

## Upgrading to 1.5.0

No migration. Billing denials with a registered code render as 402 after the caller is authorized.

1. Bump the host gem to `1.5.0`.
2. Allow `recording_studio` `>= 7.6.0`, `< 8.0`. This release is developed against core `7.6.0`.
3. Teach a billing gate to return `GateDecision.deny(code:, details:)` or raise an error that includes `RecordingStudio::Denial` and calls `denial(code:, details:)`. Use a code from the registry.
4. Pass only `message`, `feature`, `limit`, `fix_path`, and `fixable_by` in `details`. `message` is a string of at most 500 characters. `feature` and `fixable_by` are strings of at most 100. `limit` is an integer. `fix_path` starts with one `/` and then only letters, digits, and `-._~/?=&`. A value that contains a Stripe id is dropped. Anything else is dropped.
5. Register a host or gem code with `config.register_billing_code(:storage_limit_reached)` before relying on 402.
6. In gem and host tests, `require "recording_studio_api/test_helpers"`, include `RecordingStudioApi::TestHelpers`, and call `assert_billing_denial`.

The API checks authentication, then `HandlerGuard` (or the equivalent `authorize!` on a nested route), then the handler. A caller who fails that check gets 403 or 404. The handler does not run, so its billing denial is not rendered.

A returned `GateDecision` that is denied, and whose code is missing or not registered, renders 403 with `error.code` `forbidden` and no details. A raised error with an unknown or missing code stays on the response it already had: 403 for `AuthorizationError`, `invalid_input` for `InvalidActionInputError`. `Stripe::StripeError` defines `#code` and is not a denial. Development logs a warning when a denial carries an unknown code.

A dispatcher that runs a handler itself, including MCP, calls `HandlerGuard` first and then `RecordingStudioApi::BillingDenial.interpret` on the handler result or the rescued denial. Render 402 only when `interpret` returns a payload. When the handler returns a denied `GateDecision` and `interpret` returns nil, render 403 with no details. Do not call `respond_to?(:code)`.

An `owns_scoping` read skips `authorize!`. That handler authorizes before it returns a billing denial.

## Upgrading to 1.4.0

Behavior change. Run two migrations. A token follows its owner's live access.

1. Bump the host gem to `1.4.0`.
2. Allow `recording_studio` `>= 7.4.0`, `< 8.0` and `recording_studio_accessible` `>= 0.46.0`, `< 2.0`. This release is developed against Accessible `0.47.0`. That release returns the same ids. A child grant walks the seeded subtree. Hosts on `0.46.0` still satisfy the dependency.
3. Run this gem's migration that adds `owner_type` and `owner_id` to `recording_studio_api_api_clients`.
4. Run Recording Studio `7.4.0`'s migration `AddRecordingStudioRecordingsRootTypeCreationIndex` (`index_rs_recordings_on_root_type_created_at_id` on `root_recording_id`, `recordable_type`, `created_at`, `id`).
5. Set `owner` on each existing API client to the person whose access the key should follow. A key with a null owner sees nothing. New keys store the manager who created them.

A token's visible recordings are `RecordingStudioAccessible.authorized_recording_ids` for that owner, limited to the grant anchor, at view. `authorize!` then uses the lower of the grant role and the owner's role on the recording. The key's own access row does not widen either set. Revoking or downgrading the owner changes the token on the next request. The key is not deleted.

Writes still use the API client as the actor. `HandlerGuard` is unchanged. Callers that authorize through it, including MCP, pick up the new ceiling.

A kept recording under a trashed ancestor stays visible when the owner can still view it. The trashed ancestor itself stays out of the default scope.

Conditional GET is not added. `MAX(updated_at)` on a root still scans the matching rows. The 7.4 index is ordered by `created_at`, and that scan costs more than the index read of one page, so an ETag check is not cheaper than returning the page.

## Upgrading to 1.3.0

No migration. List responses and included children change.

1. Bump the host gem to `1.3.0`.
2. Pass `include_total=true` when a client needs `meta.total_count`. It is omitted by default. `count=true` still returns only `{ "total_count": N }`.
3. Included child collections load from the current page's recording ids. Each parent returns at most 100 children, or the relationship `limit` when that is lower.

Custom index handlers are unchanged. They do not gain `total_count` or `count=true`.

## Upgrading to 1.2.2

No migration. Routes stay the same. Member actions authorize before the input contract runs.

1. Bump the host gem to `1.2.2`.
2. Keep input validation and handler context in the `capability!` block, or after `capability!` returns. The block runs only after `authorize!` succeeds.
3. Pass an enablement check as `before_authorize`. It runs after lookup and before `authorize!`. Use `recording.recordable_type` (falling back to the route type when the recording is nil).

`capability!` order is lookup, `before_authorize`, `authorize!`, then the block. A token whose role is too low gets `AuthorizationError` (403). The block does not run. A missing id is `NotFoundError` (404) from the lookup, before the check and before the contract.

`before_authorize` raises `UnsupportedActionError` when the action is disabled for the looked-up recording. If `authorize!` would fail, the response is that 403 instead, with the same error shape. If `authorize!` succeeds, the `UnsupportedActionError` is returned. A recording outside the token's scope never reaches the check.

An `owns_scoping` read still yields nil and returns before lookup, `before_authorize`, and `authorize!`. The handler owns scoping. The block still runs, with a nil recording, so a caller can build context for that read. There is no write opt-out.

A dispatcher that calls `capability!` without a block, then builds context from the returned recording, stays valid.

Both member-action paths omit `api_key`, `api_version`, and `member_action` before the input contract. A handler that read those keys from `params` should use the context instead.

## Upgrading to 1.2.1

No migration. Payloads, auth, and routes stay the same.

1. Bump the host gem to `1.2.1`.
2. Allow the runtime ranges below. Floors match the versions this gem tests.

| Gem | Requirement |
| --- | --- |
| `flat_pack` | `>= 0.1.356`, `< 2.0` |
| `recording_studio` | `>= 7.1.0`, `< 8.0` |
| `recording_studio_accessible` | `>= 0.44.0`, `< 2.0` |
| `recording_studio_logs` | `>= 0.8.0`, `< 2.0` |
| `recording_studio_metrics` | `>= 0.9.0`, `< 2.0` |
| `recording_studio_moveable` | `>= 5.0`, `< 7.0` |
| `recording_studio_trashable` | `>= 0.17.0`, `< 2.0` |

Development and dummy Gemfiles still check out the same tags.

## Upgrading to 1.2.0

Additive. No migration. REST responses stay the same.

1. Bump the host gem to `1.2.0`.
2. A dispatcher that runs a handler outside the REST controllers calls `RecordingStudioApi::HandlerGuard` before the handler.

`resource!` covers a flat resource handler. `capability!` covers a member action. Pass the resource-handler registration when a per-type handler supplies `include_trashed`, `owns_scoping`, or `trashed_semantics`; pass `registration: nil` when the capability action itself carries those flags. `endpoint!` covers a registered endpoint. Pass the id the endpoint captured.

Each method returns `recording` and `parent_recording`. Flat routes leave `parent_recording` nil. An `owns_scoping` read, a flat index or create, and an endpoint with `scope_id: false` or no recording id return a nil recording. `show`, `update`, `destroy`, capability actions, and id-scoped endpoints load through `ScopedRecording.find!` and `authorize!`. A blank id on those paths raises `NotFoundError`.

`capability!` accepts an optional block. From 1.2.2 the block runs after `authorize!`. See Upgrading to 1.2.2.

Nested relationship handlers still resolve the parent and child in `RelationshipResourcesController`. That path also authorizes the relationship.

## Upgrading to 1.1.1

No migration. Payloads, auth, and routes stay the same.

1. Bump the host gem to `1.1.1`.
2. Delete eager-load workarounds for `RecordingStudioApi::AdminApi`.

API declares and registers `AdminApi` only when a configured admin root class is loaded. The default name is `AdminRoot`. A host with no admin root does not set `admin_root_recordable_type_names` to `[]` and does not add `RecordingStudioApi::AdminApi` to `recordable_types`. A type left in that list without a declaration fails `RecordingStudio.validate_recordable_declarations!`.

Request completion clears the admin credential query cache only when Recording Studio Admin is loaded.

## Upgrading to 1.1.0

Additive. No migration. Existing registrations keep the same payloads, auth, and routes.

1. Bump the host gem to `1.1.0`.
2. Widen `recording_studio_trashable` to `>= 0.17.0`, `< 2.0`. Other dependency pins stay the same. Trashable 1.0.0 fits this range. The development Gemfile still checks out tag `v0.17.0` until that release is tagged.
3. A custom-named POST that must see a trashed recording declares `trashed_semantics`.

`:restore` and `:destroy` are the only values. The role must be `:edit` or higher, so purge keeps `required_role: :admin`. Registration rejects the declaration on a GET, with `required_role: :view`, and with `owns_scoping: true`. Dispatch checks the effective role again. A token whose role is only `:view` is refused. A trashed recording outside the token's scope is 404.

Trashable registers `trashable_restore` and `trashable_purge` as POST capability actions, then registers the same handlers on each trashable type. Register the capability action first. Pass the declaration on both calls.

```ruby
RecordingStudioApi.register_capability_action(
  :trashable_restore,
  capability: :trashable,
  version: RecordingStudioTrashable::Api::Catalog::ACTION_VERSION,
  http_verb: :post,
  required_role: :edit,
  handler: RecordingStudioTrashable::Api::Actions::Restore,
  serializer: nil,
  input_contract: RecordingStudioTrashable::Api::Catalog.contract_for(:trashable_restore),
  openapi: RecordingStudioTrashable::Api::Catalog.openapi_for(:trashable_restore),
  include_trashed: true,
  trashed_semantics: :restore,
  api: api_name
)

RecordingStudioApi.register_capability_action(
  :trashable_purge,
  capability: :trashable,
  version: RecordingStudioTrashable::Api::Catalog::ACTION_VERSION,
  http_verb: :post,
  required_role: :admin,
  handler: RecordingStudioTrashable::Api::Actions::Purge,
  serializer: nil,
  input_contract: RecordingStudioTrashable::Api::Catalog.contract_for(:trashable_purge),
  openapi: RecordingStudioTrashable::Api::Catalog.openapi_for(:trashable_purge),
  include_trashed: true,
  trashed_semantics: :destroy,
  api: api_name
)

RecordingStudioApi.register_resource_handler(
  recordable_type,
  :trashable_restore,
  api: api_name,
  handler: RecordingStudioTrashable::Api::Actions::Restore,
  include_trashed: true,
  trashed_semantics: :restore
)

RecordingStudioApi.register_resource_handler(
  recordable_type,
  :trashable_purge,
  api: api_name,
  handler: RecordingStudioTrashable::Api::Actions::Purge,
  include_trashed: true,
  trashed_semantics: :destroy
)
```

`ACTION_VERSION` is `"1.0.0"`. `contract_for` and `openapi_for` are the catalog methods Trashable already passes.

## Upgrading to 1.0.0

Breaking. No migration in this gem.

1. Bump the host gem to `1.0.0`.
2. Require `recording_studio` `>= 7.1.0`, `< 8.0` (tag `v7.1.0`).
3. Delete references to the removed constants.

   | Removed | Use |
   | --- | --- |
   | `RecordingStudioApi::Hooks` | `RecordingStudio::Hooks` |
   | `RecordingStudioApi::Hooks::HookError` | `RecordingStudio::Hooks::HookError` |
   | `RecordingStudioApi::Hooks.run` | `RecordingStudioApi.configuration.hooks.run` |
   | `RecordingStudioApi::Hooks.run_around` | `RecordingStudioApi.configuration.hooks.run_around` |
   | `RecordingStudioApi::Hooks.trigger` | `RecordingStudioApi.configuration.hooks.run` |
   | `RecordingStudioApi::Services::BaseService` | `RecordingStudio::Services::BaseService` |
   | `RecordingStudioApi::Services::BaseService::Result` | `RecordingStudio::Services::BaseService::Result` |

4. `RecordingStudioApi.configuration.hooks` is still there. It is a separate `RecordingStudio::Hooks` instance. Lifecycle hooks and `extend_model` / `extend_controller` stay on it. Moveable's `extend_controller(:ApiController)` call is unchanged.
5. Service hooks moved. Register `before_service`, `after_service`, and `around_service` on `RecordingStudio.configuration.hooks`. `after_service` and the `around_service` block receive a result with issued tokens, refresh tokens, authorization codes, client secrets, and credential records removed. `around_service` receives a copy of the service that answers `is_a?` and `kind_of?` for the real service class. That copy keeps an allowlist of request params (`grant_type`, `client_id`, `redirect_uri`, `scope`, `resource`, `token_type_hint`, `response_type`) and drops the rest. `call` still returns the real result, including the secret, once.
6. API authentication now runs inside every registered Core `around_service` hook. `AuthenticateOauthAccessToken.call` is the bearer check. A hook that raises is not an authentication failure. The request returns 500 and fails closed.
7. Dependents pin this gem `< 1.0` and Core `>= 7.0`. Widen the gemspec to `< 2.0` and pin Core `recording_studio` `>= 7.1.0`, `< 8.0`.

   | Gem | API pin now | Core pin now |
   | --- | --- | --- |
   | `recording_studio_agents` | `>= 0.24.0`, `< 1.0` | `>= 7.0`, `< 8.0` |
   | `recording_studio_attachable` | `>= 0.24.0`, `< 1.0` | `>= 7.0`, `< 8.0` |
   | `recording_studio_features` | `>= 0.24.0`, `< 1.0` | `>= 7.0`, `< 8.0` |
   | `recording_studio_mcp` | `>= 0.24.0`, `< 1.0` | `>= 7.0`, `< 8.0` |
   | `recording_studio_oauth` | `>= 0.24.0`, `< 1.0` | `>= 7.0`, `< 8.0` |
   | `recording_studio_publishable` | `>= 0.24`, `< 1.0` | `>= 7.0`, `< 8.0` |

## Upgrading to 0.26.0

Registered handlers receive the route recording already scoped to the token.
Bump to `0.26.0`. No migration. The API stays strict. There is no write
opt-out. Support re-registers its operations writes (help page update,
destroy, move, publish, ticket update) as admin-root-scoped endpoints
with recordable_type.

1. Read `context.recording` or `context.parent_recording` in a handler.
   Do not load a route `id`, `parent_id`, or `relationship_id` with
   `Recording.find`. Those raw ids are still on the context. An id in the
   body, such as a move destination, is still yours to scope.
2. A foreign id, a wrong type, or a trashed recording returns 404 before
   the handler runs. `index` and `show` require a view grant. `create`,
   `update`, and `destroy` require an edit grant. Member actions keep
   `required_role`. Nested handlers also run `authorize_relationship!`.
   The relationship must be a direct child collection, and its endpoints
   must include the operation.
3. Pass `include_trashed: true` only for a read, restore, or destroy
   action. Registration rejects it on other actions.
4. Pass `owns_scoping: true` only for a GET, or built-in index or show,
   whose effective role is `:view`. A POST with `required_role: :view` is
   rejected. Dispatch checks the effective role again.
5. An endpoint path that captures `:id` or `:recording_id` must pass
   `recordable_type:`. Pass `scope_id: false` when that capture is not a
   recording. A path cannot capture both `:id` and `:recording_id`.
   `:recording_id` is scoped like `:id`. Pass `required_role:`
   when the verb default is wrong. GET defaults to `:view`. Other verbs
   default to `:edit`.

Addons that must change for this release:

- Support re-registers its operations writes (help page update, destroy,
  move, publish, ticket update) as admin-root-scoped endpoints with
  recordable_type. There is no write opt-out.
- Support public help page show and public ticket show pass
  `owns_scoping: true` on the GET.
- Trashable `trashable_restore` and `trashable_purge` are POST actions with custom names. 0.26 rejects `include_trashed: true` on them. Declare `trashed_semantics` in 1.1.0.
- Commentable destroy passes `include_trashed: true`.

## Upgrading to 0.25.0

Bump to `0.25.0`. No migration in this gem.

1. Rejected bearer tokens use `rate_limit_api_failed_auth_requests` and
   `rate_limit_api_failed_auth_period_seconds`. Defaults are 20 and 60.
   `rate_limit_api_failed_auth_enabled` defaults to true. A named API can
   override the three settings on its definition.
2. `rate_limit_fail_closed_buckets` defaults to
   `%w[oauth api_pre_auth api_failed_auth]`. Delete the unused `api` name
   from a copied initializer. Leaving `api` in the list does not turn off
   the in-process read and write fallback. `api_failed_auth` fails closed
   when `rate_limit_fail_closed` is true, even if the list omits it.
3. While Redis is down, read and write limits are counted once per process.
4. Set `config.action_dispatch.trusted_proxies` to the proxies this host
   runs. IP buckets use `request.remote_ip`.

## Upgrading to 0.24.0

Recording Studio 7. `root_recording_for` only finds a root. No migration in this gem.

1. Bump the host gem to `0.24.0`.
2. Require `recording_studio` `>= 7.0`, `< 8.0` (tag `v7.0.0`),
   `recording_studio_accessible` `>= 0.44.0`, `< 1.0` (tag `v0.44.0`),
   `recording_studio_logs` `>= 0.8.0`, `< 1.0` (tag `v0.8.0`),
   `recording_studio_metrics` `>= 0.9.0`, `< 1.0` (tag `v0.9.0`),
   `recording_studio_moveable` `>= 5.0`, `< 6.0` (tag `v5.0.0`), and
   `recording_studio_trashable` `>= 0.17.0`, `< 1.0` (tag `v0.17.0`).
   Keep `require "recording_studio_trashable/query"` so the Trashable engine
   stays unloaded.
3. Lookup call sites keep `RecordingStudio.root_recording_for` and handle
   `nil`. A path that created a root by looking it up calls
   `RecordingStudio.create_root_recording!(recordable, actor:)`.
4. API creates still need a parent recording and still call `Recording#record`
   on that parent's root. A create with no parent returns an input error.
5. Set `config.authorize_write`. Do not set `allow_unauthorized_writes`.
   The callback receives the actor and the action. Users and API clients
   both write.
6. Moveable `move_to!(new_parent:, actor:, metadata:)` is unchanged. It
   still locks with `RecordingStudio.lock_for_move!`. Core raises
   `SlotTaken` from that lock only when the moved type is a declared
   single child. This gem does not declare one, and it does not call
   `move_to!`. The move action stays Moveable's handler.
7. Site metrics read `RecordingStudioAccessible.admin_root`. Set
   `RecordingStudioAccessible` `config.admin_root_resolver` to that
   kept root. `RecordingStudioAdmin.configuration.site_admin_recording_resolver`
   is gone. A resolver that raises, or a missing root, denies the metric.

## Upgrading to 0.23.4

Kept and trashed filtering uses Recording Studio `kept` and `kept_sql`.
No migration in this gem.

1. Bump the host gem to `0.23.4`.
2. Require `recording_studio` `>= 6.14.0` (tag `v6.14.0`),
   `recording_studio_trashable` `>= 0.16.0` (tag `v0.16.0`), and
   `recording_studio_accessible` `>= 0.42.0` (tag `v0.42.0`). Keep
   `require "recording_studio_trashable/query"` so the Trashable engine
   stays unloaded.
3. Relation filters call `Recording.kept`. SQL fragments and recursive
   walks call `RecordingStudio.kept_sql`. `include_trashed: true` still
   returns trashed rows. A trashed recording authorized with
   `include_trashed: true` is still checked through its kept parent.
4. Recording Studio 6.9+ stores `root_recording_id` on events. Copy core
   migration `20261114090000_add_root_recording_id_to_recording_studio_events`
   into the host if that column is not there yet.

## Upgrading to 0.23.3

No migration. No public API change.

1. Bump the host gem to `0.23.3`.
2. Capability actions are still called through the member actions route.
   Resource destroy is still the resource operation. Private helpers that
   duplicated those paths are gone.

## Upgrading to 0.23.2

API creates and API client access edits use Recording Studio's record flow
and Accessible's grant services. No migration.

1. Bump the host gem to `0.23.2`.
2. A create needs a parent recording. Pass `parent_id`, or omit it for a
   root type whose access scope is a legal parent. A create with no parent
   returns an input error. `RecordingStudio.root_recording_for` does not
   run the record flow, so the API does not call it for a new root.
3. Changing an API client's role or access point goes through Accessible.
   The signed-in manager is the actor on those events. A refused change
   stays on the edit form and does not save the name or expiry either.
4. Moving an API client voids dependent grants that hung off the old access
   after the request commits.

## Upgrading to 0.23.1

OpenAPI content-type overrides stay on the generated string key. No migration.

1. Bump the host gem to `0.23.1`.
2. A recordable `openapi:` hash may still use `"application/json"`. The
   registration symbolizes that key. The document merges it back onto the
   string key, so the schema and the examples encode together.

## Upgrading to 0.23.0

Capability-action OpenAPI can vary by recordable type. No migration.

1. Bump the host gem to `0.23.0`.
2. Keep the generic `openapi:` hash on `register_capability_action`.
3. Pass `openapi_for:` when a type needs its own title, summary, or
   description. The callable receives `type:` and `action:` and returns a
   Hash or nil. Only keys with a value overlay the generic hash.
4. OpenAPI paths and the MCP documentation catalog both read that merged
   hash per type. Other types stay on the generic copy.

```ruby
RecordingStudioApi.register_capability_action(
  :attach,
  capability: :attachable,
  handler: Attach,
  openapi: { title: "Attach", summary: "Attach a file.", description: "Attach a file." },
  openapi_for: ->(type:, action:) {
    next unless type.to_s == "RecordingStudioPresskits::PressKit"

    {
      title: "Add File",
      summary: "Attach a file to this press kit.",
      description: "Adds a file to the press kit Files section."
    }
  }
)
```

## Upgrading to 0.22.1

Other gems share the API rate-limit counters through
`RecordingStudioApi::RateLimit`. No migration. Existing Redis keys are
unchanged.

1. Bump the host gem to `0.22.1`.
2. Call `RecordingStudioApi::RateLimit.check(kind:, identifier:)` instead of
   copying the key layout or the Redis increment script. `kind` is `:read`
   or `:write`. Pass `api:` for a named API.
3. Keys stay `{namespace}:api_read|api_write|oauth|api_pre_auth:{identifier}:{window}`.
   The default namespace is still `recording_studio_api`. `window` is
   `now.to_i / period`.
4. `RecordingStudioApi::Concerns::RateLimiting::RATE_LIMIT_INCR_EXPIRE_SCRIPT`
   still points at `RecordingStudioApi::RateLimit::INCR_EXPIRE_SCRIPT`. It is
   deprecated. Call `RateLimit.check` instead of evaluating the script.
5. `check` returns nil when the limit is not positive, or when Redis is
   missing and fail closed is off. Nil means the counter did not move. The
   caller chooses whether to allow the call. `fail_closed:` must be nil,
   true, or false. nil uses `config.rate_limit_check_fail_closed`, which
   must be true or false and defaults to false. Pass `fail_closed: true` to
   get a limited decision when Redis is missing or a Redis or connection
   error is raised. Other errors propagate. The HTTP limiter ignores this
   setting. It is separate from `rate_limit_fail_closed`.

## Upgrading to 0.22.0

Path tokens on `register_endpoint` pick up OpenAPI documentation from a
matching `openapi` path parameter. No migration.

1. Bump the host gem to `0.22.0`.
2. To describe `:id` on `items/:id`, pass
   `openapi: { parameters: [{ name: "id", in: "path", description: "The item." }] }`.
   Other keys such as `example` copy onto the generated parameter.
   `name`, `in`, and `required` stay generated.
3. Query and header parameters in that same list still append. A matching
   path entry is not listed twice.

## Upgrading to 0.21.4

Admin screens render Admin's `screens/_filter_fields` partial. This gem no
longer ships or prepends a copy. No migration.

1. Bump the host gem to `0.21.4`.
2. Pin `recording_studio_admin` to GitHub tag `v2.13.0` when the host mounts
   Admin. Select filters use `placeholder.presence || blank_label.presence ||
   "All"`.
3. Filter labels, placeholders, and option formatting come from the host's
   `recording_studio_admin` version. Empty choices on credential and request
   screens show All roots, All root types, All API clients, and All API keys.

## Upgrading to 0.21.3

Admin date-range filters post `date_range_preset` through Flatpack
`preset_name` and use the Admin v2.11.0 preset list. No migration.

1. Bump the host gem to `0.21.3`.
2. Pin `recording_studio_admin` to GitHub tag `v2.11.0` when the host mounts
   Admin. `last_4_weeks` is the 27-day window at that pin. The 0.18.1
   four-week mismatch does not apply.
3. Expect Last 30 days and Last 4 weeks on every Admin screen. This gem's
   filter partial replaces Admin's partial.
4. Select filters still take callable `options` or `values`, Hash and Array
   options, `blank_label`, and `humanize_options: false`. Pass
   `placeholder:`, including `nil`, when All is the wrong label.

## Upgrading to 0.21.2

Create idempotency and index pagination accept an access grant that has an
actor and no API client. No migration.

1. Bump the host gem to `0.21.2`.
2. Requests that include an API client keep the same keys. Idempotency
   storage stays `{namespace}:idempotency:{api}:{api_client.id}:{digest}`.
   Pagination cursors stay scoped to `client:{api_client.id}`.
3. In-process calls with no API client (MCP tools on a signed-in user) use
   `actor:{ActorType}:{actor id}` for both. Idempotency storage is
   `{namespace}:idempotency:{api}:actor:User:<uuid>:{digest}`. Pagination
   scope is `actor:User:<uuid>`. Actor type is the record's polymorphic
   name. Those cursors are not interchangeable with API-client cursors, or
   with another actor's cursors.
4. A request with neither an API client nor an actor raises
   `AuthorizationError` (`This request has no API client or actor to scope
   idempotency and pagination`). Create does this when an idempotency key
   is present. Index does this before it authorizes. `PaginateResourceCollection`
   raises the same error when `scope_key` is blank.

## Upgrading to 0.21.1

On a read-only API, the index/show default applies only to a type's first
registration. A later call without operations keeps the established set
instead of raising. No migration.

1. Bump the host gem to `0.21.1`.
2. After a type is registered, a later `register_recordable_type_api` that
   omits `operations` (for example to attach `openapi:` tags) keeps that
   type's existing operations. Do not invent a second registrar.
3. A first registration that omits `operations` on a read-only API still
   defaults to `index`/`show`.

## Upgrading to 0.21.0

Addon gems can read the request body through
`RecordingStudioApi::RequestPayload.call(context)`. No migration.

1. Bump the host gem to `0.21.0`.
2. In a resource or capability handler, call
   `RecordingStudioApi::RequestPayload.call(context)` instead of copying
   `request_params` / `params` lookup. It prefers `request_params` (MCP)
   over `params`, then uses `to_unsafe_h` or `to_h`. An empty
   `request_params` hash is the body.
3. Raise `RecordingStudioApi::InvalidParentInput.call(message, recordable_type:)`
   when create maps `RecordingStudio::InvalidParent`. Builtin create already
   does. Access still goes through Accessible.

## Upgrading to 0.20.0

API and MCP resource updates authorize and write as the signed-in user
(`access_grant.actor`). The OAuth app is provenance only. No migration.

1. Bump the host gem to `0.20.0`.
2. Expect update events for an OAuth user token to set `actor` to the
   access-grant actor (the person behind the token) and `impersonator` to
   the API client / OAuth app. `authorized_by_*` metadata is unchanged.
3. Host `authorize_write` policies that call
   `RecordingStudioAccessible.authorized?(actor:)` now see that person.
   The app cannot exceed their real role.
4. A `client_credentials` grant with no user still writes as the API
   client, with no impersonator, as in `0.19.0`.
5. Create and destroy still check `AccessGrant` first. They do not call
   `record!` / `revise`, so they do not stamp event actor or impersonator.
   Member actions registered in other gems (for example Moveable `move`)
   still pass their own actor until those gems change.

## Upgrading to 0.19.0

Member actions registered with a `capability:` are offered on every
API-registered type that declares that capability. Type gems no longer need
to repeat those action names in `capability_actions`. Authorization is
unchanged.

1. Bump the host gem to `0.19.0`.
2. Capability-owner gems register once:

   ```ruby
   RecordingStudioApi.register_capability_action(
     :move,
     capability: :movable,
     handler: RecordingStudio::Moveable::Api::MoveRecording
   )
   ```

   Types that `enable_capability(:movable, on: Folder)` get `move` without
   listing it. Conflicting `capability_actions` merges still raise; do not
   union-merge those lists.
3. If a type enabled a mixin for UI only and must not expose that mixin’s
   API actions, set `auto_capability_actions: false` on its
   `register_recordable_type_api`. Then `capability_actions` is an allowlist
   again. Do not drop the mixin just to hide the API action.
4. Keep listing host-specific extra member actions on `capability_actions`.
   `required_role` and handler `authorize!` checks still apply.

## Upgrading to 0.18.6

Handler-backed member actions now run the same required-role check as
shared capability handlers. No migration.

1. Bump the host gem to `0.18.6`.
2. Expect 403 on handler-backed member actions when the access grant is
   below the action's required role (default `:edit`).

## Upgrading to 0.18.5

OpenAPI and Scalar copy for standard resource operations is richer. No
migration. Runtime API request and response behaviour is unchanged.

A registration `parameters` override now adds to the built-in params and
can no longer remove them (`parameters: []` keeps them).

1. Bump the host gem to `0.18.5`.
2. Refresh OpenAPI snapshots if you pin generated descriptions.
3. If an action override used `parameters: []` or a short list to hide
   pagination, filters, or `include`, those built-ins now stay. Add only
   extra params, or override a built-in by the same `name` (blank `in`
   matches query).
4. Optional: set `openapi: { tag: { group: "Press kits" } }` so Scalar
   nests tags.

## Upgrading to 0.18.4

See Recording Studio core's own documentation (RecordingStudio core, write authorization).

## Upgrading to 0.18.3

`0.18.3` keeps `view_component` 4.22.0 (`>= 4.14`, `< 5`) for
GHSA-8qw7-6phv-7q6p. No migration. Flatpack stays `v0.1.341`.

1. Bump the host gem to `0.18.3`.
2. Keep `view_component` at `>= 4.14`, `< 5`. Do not stay on `4.12.x`.
3. Keep Flatpack at `v0.1.341`.

## Upgrading to 0.18.2

`0.18.2` refreshes companion GitHub tags. No migration. Gemspec floors stay
the same.

1. Bump the host gem to `0.18.2`.
2. Pin Recording Studio `v6.3.0`, Accessible `v0.24.0`, Logs `v0.7.3`,
   Metrics `v0.7.2`, Trashable `v0.12.2`, Moveable `v4.1.0`, Root Switchable
   `v0.11.4`, Cache `v0.6.2`, and Icons `v0.2.0`.
3. Keep Admin at `v2.7.0` and Flatpack at `v0.1.341`.

## Upgrading to 0.18.1

`0.18.1` takes Flatpack `v0.1.341`. Apply on the date picker fires `change` on
the hidden date fields. No migration.

1. Bump the host gem to `0.18.1`.
2. Pin `flat_pack` to GitHub tag `v0.1.341` (`>= 0.1.341`).
3. Reload kit JavaScript. Host click hooks that submit on Apply will
   double-submit if auto-submit already listens for `change`.
4. Admin `_filter_fields` still posts `date_range_preset` with a hidden field.
   Do not switch that field to FlatPack `preset_name:` until the picker can
   seed a stored key that is not inferred from start and end. `0.21.3`
   supersedes this warning at Admin `v2.11.0`.

## Upgrading to 0.18.0

`0.18.0` takes Moveable `v4.0.1` as a runtime dependency and lets Moveable
own the move action. No migration.

1. Bump the host gem to `0.18.0`.
2. Pin `recording_studio_moveable` to GitHub tag `v4.0.1` (`~> 4.0`).
3. Remove any host calls to `RecordingStudioApi::Services::MoveRecording`.
   `RecordingStudioApi.register_default_capability_actions!` registers
   Moveable's handler (`RecordingStudio::Moveable::Api::MoveRecording`).
4. Keep posting `parent_id`, `destination_id`, or `new_parent_id` to
   `POST .../actions/move`. Destination still has to be in the authenticated
   API scope.
5. A request with no destination now returns `unsupported_action` with
   `parent_id is required for move` (still HTTP 422). Moveable's contract
   drops `api_key` / `api_version` so those route keys are not treated as
   unknown body fields.
6. OAuth move events stamp `authorized_by_type` / `authorized_by_id` via
   Moveable `>= 4.0.1`. Update and other resource writes still stamp those
   keys. Move metadata also includes `api_action`, `api_client_id`, and
   `api_credential_id`.
7. Moveable 4.0 itself requires RecordingStudio `>= 6.1.0` and Flatpack
   `>= 0.1.315`, drops `config.full_page_layout`, and routes its own screens
   through `config.layout`. That is Moveable UI. This gem's JSON move
   endpoint does not change layout.

## Upgrading to 0.17.0

`0.17.0` adopts Recording Studio `v6.1.0` and Flatpack `0.1.319`. No migration.

1. Bump the host gem to `0.17.0`.
2. Pin `recording_studio` to GitHub tag `v6.1.0` (`>= 6.1.0`), `flat_pack` to commit `1fcbafe94f8eb118f0a22182f63f5110fcc97a56` (`0.1.319`, minimum `>= 0.1.315`), and `recording_studio_admin` to GitHub tag `v2.7.0`. `view_component` stays `>= 4.14, < 5`.
3. Rename `RecordingStudioAdmin` `config.engine_layout` to `config.layout`. Admin `v2.7.0` renders section and screen headings with `content_for :title` and `:subtitle`, back and close with `flat_pack_page_nav`, and actions with `register_page_nav`. Hosts no longer need a `recording_studio_page_nav` or legacy Flatpack keyword shim for Admin.
4. Set the page shell with `config.layout`. `nil` uses `RecordingStudio.configuration.layout`, then `recording_studio/default_layout`. `false` renders no layout. A string is a layout name. A callable is invoked as `call(controller:)` and must return a String, `nil`, or `false`.
5. `config.layout_name = "name"` still assigns `config.layout` for older initializers. `config.admin_layout_name` overrides the admin controller. `api.documentation_layout_name` overrides embedded Scalar docs. Leave those blank to use `config.layout`.
6. Do not call `layout "recording_studio/default_layout"` or include `RecordingStudio::UsesDefaultLayout`. Call `recording_studio_layout { RecordingStudioApi.configuration.layout }` on the host controller. Fullscreen Scalar docs stay `layout: false`.
7. Set `content_for :title` and `content_for :subtitle`. Remove the extra `FlatPack::PageTitle` so the layout renders one `<h1>`.
8. Replace `recording_studio_page_nav` with `flat_pack_page_nav(round: true, style: :default, back_href:, back_tooltip:, anchor_href:, anchor_tooltip:)`. Register right-side actions with `register_page_nav "Label", path, role: :primary` or `recording_studio_page_nav_right`.
9. `FlatPack::Card` takes `background:`, `border:`, and `shadow:`. It does not take `style:`.
10. Load `flat_pack/variables`, `flat_pack/application`, and `flat_pack/rich_text` before the host Tailwind sheet.
11. Sibling gems that still cap `recording_studio` below 5 need a Gemfile pin that allows `6.1.0`. `recording_studio_admin` `v2.7.0` already allows `6.1.0`, so that pin does not rewrite its gemspec.

## Upgrading to 0.16.0

`0.16.0` records `authorized_by` for an OAuth token on write events. The event actor is still the OAuth client or API client. No migration.

1. Bump the host gem to `0.16.0`.
2. OAuth writes merge `authorized_by_type` and `authorized_by_id` into event metadata. API-key writes do not.
3. Action, resource, and registered-endpoint contexts expose `authorized_by` for handlers that record their own events. Use `with_authorized_by` to merge those keys into metadata you already pass. It removes client-sent `authorized_by_type` and `authorized_by_id` first, on OAuth and API-key writes alike.

## Upgrading to 0.15.0

`0.15.0` stops writing and reading Recording Studio Logs summaries. Run
migrations; it drops the unused summary tables and view (derived data
only; raw `api_request_logs` untouched). Admin metrics, `api_requests.*`,
nightly maintain, and raw prune stay on the existing daily-metric path.

1. Bump the host gem to `0.15.0`.
2. Run migrations. They drop `recording_studio_api_api_request_day_summaries`,
   `recording_studio_api_api_request_latency_day_summaries`, and
   `recording_studio_api_api_request_day_metric_rollups` when present.
   Hosts that never ran the create migration still migrate cleanly.
3. `config.logs_summaries_enabled` is deprecated and does nothing. Host
   initializers that still set it will boot. Remove the assignment when
   convenient.
4. Keep `recording_studio_api:api_metrics:maintain` (or
   `MaintainApiMetricsJob`). Raw rows still prune by
   `api_request_log_retention_days`. Logs registers this table with
   `retention: :indefinite` so Logs does not try to clean a log that has
   no aggregations.

## Upgrading to 0.14.1

`0.14.1` widens `recording_studio_logs` so API works with Logs `v0.5.0`.
No migration. `config.logs_summaries_enabled` still defaults to false.

1. Bump the host gem to `0.14.1`.
2. Pin `recording_studio_logs` to GitHub tag `v0.5.0` (allowed range
   `>= 0.4.1, < 0.6`).
3. Leave `config.logs_summaries_enabled` false.

## Upgrading to 0.14.0

`0.14.0` polishes Admin API key-health widgets and makes credentials,
performance, and failing-endpoints screens honour the same filters on
chart and table. No migration.

1. Bump the host gem to `0.14.0`.
2. **Expiring soon** and **Stale keys** stay on their own compact row, with
   captions derived from `EXPIRING_SOON_WINDOW` and `STALE_AFTER`.
3. API credentials chart counts the same filtered rows as the table
   (`status`, `health`, root filters).
4. API performance accepts a date range and group-by, applied to table and
   chart. Failing endpoints shows all filters on the page.

## Upgrading to 0.13.2

`0.13.2` makes the Admin API key health widgets match the credentials
screen they link to. No migration.

1. Bump the host gem to `0.13.2`.
2. **Expiring soon** and **Stale keys** now count active keys on the current
   API, using `AdminApiCredentialsQuery` plus the screen's default
   `status=active` and `health` filters. Keys on other APIs and inactive
   keys are not included. Site-wide `api_keys.expiring_soon` and
   `api_keys.stale` metrics are unchanged.

## Upgrading to 0.13.1

`0.13.1` widens `recording_studio_metrics` to `>= 0.3.0, < 0.6` and pins
GitHub tag `v0.5.0` in development and dummy. No migration.

1. Bump the host gem to `0.13.1`.
2. Update the host's `recording_studio_metrics` pin to `v0.5.0`.
3. Metrics `chart_series` now returns `{ x:, y: }` points. This gem does not
   remap pairs; pass the series through as Metrics emits it.

## Upgrading to 0.13.0

`0.13.0` registers API request logs with Recording Studio Logs `v0.4.1` and
adds ordinary daily summary tables. Readers, jobs, and raw prune stay on the
legacy path until `config.logs_summaries_enabled` is true.

1. Add `recording_studio_logs` at tag `v0.4.1`. Install migrations and migrate.
   New tables are `recording_studio_api_api_request_day_summaries` and
   `recording_studio_api_api_request_latency_day_summaries`. Logs run tables
   are created on the same database as `ApiRequestLog` (`api_logging` when
   configured). Legacy daily tables stay.
2. Run `bin/rails recording_studio_api:api_request_logs:backfill_classifications`
   if you have not already, then rebuild new summaries for the raw range:

```sh
FROM=2026-09-01 TO=2026-10-18 bin/rails recording_studio_api:api_request_logs:backfill_summaries
```

   Compare totals with the legacy daily tables over the same UTC days before
   you switch. `30000` remains the overflow latency label, not a finite cap.
3. Leave `config.logs_summaries_enabled` false until those totals match. When
   you turn it on, `recording_studio_api:api_metrics:maintain` rebuilds only
   `api/request_counts` and `api/request_latency` (not every Logs producer).
   Raw delete then requires a covering success on both aggregations. A
   logging failure still does not fail the API request.
4. Do not schedule `RecordingStudioLogs::PartitionMaintenanceJob` or
   `DailyAggregationJob` for this table. Keep the existing API maintain job.
   UTC midnight is the summary day. Local `Date.current` near midnight can
   disagree with the old rollup. Historical days that exist only in the
   legacy tables keep that coarser status-class shape. They do not gain
   invented roots or status codes.
5. Rollback is turning the flag off and pointing maintain at the legacy
   writers again. Raw rows deleted after a successful Logs prune do not come
   back. Recording Studio MCP `v0.17.0` still allows this gem only below
   `0.12`.
6. UTC midnight is the summary day. A request just after UTC midnight lands
   on that UTC date even when `Time.zone` is not UTC. Bucket-based
   percentiles use the stored labels, so overflow stays `30000` rather than
   the raw duration. Endpoint tables that need `request_path` still need
   retained raw rows. Logs may auto-publish `api_request_counts` and
   `api_request_latency`. Keep using authorized `api_requests.*` for
   operations reports.

## Upgrading to 0.12.0

`0.12.0` adds arrival time and latency buckets on raw API request logs. It does
not switch readers or retention to Recording Studio Logs.

1. Install migrations and migrate. The raw table keeps its UUID `id`. New
   columns are `arrived_at` (PostgreSQL default `clock_timestamp()`) and
   `latency_bucket_ms`.
2. Run `bin/rails recording_studio_api:api_request_logs:backfill_classifications`
   so older rows get a conservative `arrived_at` (`created_at`, then
   `occurred_at`), a bucket from `duration_ms`, `public` for a blank API name,
   and `unknown` for a blank route. Repeat the task until it updates 0 rows.
   Set `BATCH_SIZE` if you need smaller batches.
3. Leave `config.logs_summaries_enabled` false. It is wired and unused.
4. Recording Studio MCP `v0.17.0` still allows this gem only below `0.12`.
   Stay on `0.11.4` until MCP widens that range, or wait for a later MCP
   release.

## Upgrading to 0.11.5

`0.11.5` adds request filters on two site-wide Admin API screens. No
migrations. Hosts that do not load `recording_studio_admin` are unchanged.

1. **Failing endpoints** takes `request_path`. Match is exact against the
   compacted path shown in the table (`/site-wide-errors`, not the full
   logged URL). The chart uses the same filter.
2. **API performance** takes `request_method` (`GET`, `POST`, `PUT`,
   `PATCH`, `DELETE`) and `request_path`. Path match is exact against the
   logged path, the same as API requests. The latency chart uses both
   filters.
3. API performance no longer has table free-text search. Use
   `request_path` instead.

## Upgrading to 0.11.4

`0.11.4` adds two Admin API dashboard widgets for existing API key health
metrics. No migrations. Hosts that do not load `recording_studio_admin`
are unchanged.

1. The Admin API section shows **Expiring soon** and **Stale keys**. Counts
   come from `RecordingStudioMetrics` (`api_keys.expiring_soon` and
   `api_keys.stale`).
2. Each card links to the API credentials screen with `health=expiring_soon`
   or `health=stale`. That filter is new. Status and health stay visible
   on the page. Root and root type stay in the filter modal.
3. The Admin API section links to **API performance**. Admin enables a
   screen only when a section links to it, so the latency widget can open
   that page.
4. Named API admin sections and workspace API sections do not gain these
   widgets. The metrics stay site-wide. Named admin sections also gain
   the performance link when they already show the latency widget.

## Upgrading to 0.11.3

`0.11.3` stores create idempotency in Redis when Redis answers, and in
`Rails.cache` when it does not. No migrations. `fetch` and `write` keep the
same arguments.

1. A second create with the same `Idempotency-Key` from the same API client
   returns the first JSON for 24 hours even when Redis is down, as long as
   `Rails.cache` keeps values (`memory_store`, Redis cache, Memcached).
   `null_store` still cannot replay.
2. The first stored response wins. A later write with the same key does not
   replace it.
3. One process-wide warning is logged when the store uses `Rails.cache`
   because Redis is missing or raises `Redis::BaseError`.
4. `register_resource_handler` for `create` still skips this store. Call
   `IdempotencyStore` from that handler if you need the same replay.

## Upgrading to 0.11.2

`0.11.2` rejects a bad `limit` and tightens recordable metric JSON. No
migrations.

1. Callers that sent `limit=0`, a negative `limit`, or a non-integer `limit`
   and received the default page size now get `422` `invalid_input` with
   `limit must be a whole number from 1 to <max>`. Omit `limit` to keep the
   default. There is no `per_page` query parameter.
2. Recordable metric show JSON no longer includes `filters: {}`. The metrics
   engine `filters` object is `422`. List `filter[attribute]` and `q` still
   narrow the relation.
3. `GET /metrics?resource=` and `GET /:resource/metrics` for a resource
   with no registered metrics are `404` `not_found` (`Unknown API resource
   <name>`). They used to be `200` `{ "metrics": [] }`. A known resource
   the caller cannot see is still an empty list.
4. Custom index handlers that still call `fetch` on
   `PaginateResourceCollection::Page` need `response_body` (see 0.8.0). That
   crash is not fixed in this gem.

## Upgrading to 0.11.1

`0.11.1` adds `api_keys.expiring_soon` and `api_keys.stale`. No migrations.
The gemspec pin for `recording_studio_metrics` is now `>= 0.3.0, < 0.4`.
Recording Studio MCP `v0.17.0` allows `recording_studio_api` `>= 0.11.0, < 0.12`,
so a host on that MCP release can take 0.11.1.

## Upgrading to 0.11.0

`0.11.0` adds recordable metrics. No migrations.

1. Register the calculation with `RecordingStudioMetrics`, then pass
   `metrics:` to `register_recordable_type_api`. Each name is
   `<resource>.<short_name>`. `<resource>` is
   `RecordingStudioApi.resource_name_for` for that type, so a `Folder` metric
   is `folders.total`.
2. `blast_radius` must be `:root`. The definition model must be that
   recordable class, or one of the two classes must inherit from the other.
   A metric already exposed on a configured API, a metric that declares
   filters, and a type with a custom index handler are rejected when the
   definition can be found. A name the metrics gem does not have yet is
   skipped at boot and raises `ConfigurationError` when `metrics_for` reads
   it.
3. `GET /<resource>/metrics` returns `{ "metrics" => [...] }` with name,
   description, unit, title, timezone, freshness, and parameters.
   `timezone` is the metrics engine default and is not a query parameter.
   `freshness.cached` is false. `GET /<resource>/metrics/<name>` returns the
   `RecordingStudioMetrics` result. Both require the same view grant as the
   list, and `index` must be enabled. A disabled index is `422`
   `unsupported_action`. A denied view is 403. An unknown name is 404.
4. A time series accepts `from`, `to`, `interval`, and `group_by` when the
   definition lists columns. `start` must match `from` when both are sent.
   `start_at` is the fallback when `start` and `from` are absent. `end`,
   `to`, and `end_at` follow the same rule. A conflict is `422`. A scalar
   count with no field rejects `from`, `to`, `interval`, and `group_by`.
   A scalar count with `field` accepts `from` and `to` and applies them on
   that column before `execute`. It rejects `interval`. `q` and
   `filter[attribute]` limit rows the same way the list does. Filter values
   must be scalars. Unknown filter keys are `422`. The metrics engine
   `filters` object is not accepted. There is no `timezone` query parameter.
5. A definition `scope` proc is a configuration error
   (`Metric <name> declares a scope`). The metric count matches the list
   count for the same grant and filters.
6. Owning gems must not allowlist a `group_by` column that holds personal
   data. Groups under `min_group_size` fold into `other`. That is the only
   guard.
7. A type with an empty or missing allowlist is unchanged.
   `GET /folders/metrics` stays the folder show route when Folder has no
   allowlist. Once an allowlist exists, `metrics` is a reserved path
   segment. The four operations metrics endpoints are unchanged.
8. Recording Studio MCP `v0.14.4` still caps `recording_studio_api` at
   `>= 0.6.11, < 0.11`. A host that uses MCP needs a widened MCP release
   before it can take 0.11.0. Recording Studio Oauth `v0.12.2` allows
   `>= 0.5.2, < 0.12`, so it can take 0.11.0.

## Upgrading to 0.10.0

`0.10.0` adds `api_requests.rate_limited_over_time`. No migrations. Gems that
cap `recording_studio_api` below `0.10` (MCP `< 0.10`, Oauth `< 0.10`) need a
widened release before a host can take 0.10.0.

## Upgrading to 0.9.0

`0.9.0` adds `api_requests.server_errors_over_time` and requires
`recording_studio_metrics` `~> 0.3` (GitHub tag `v0.3.1`).

1. No migrations. The new metric reads the existing daily rollup.
2. Update the host's `recording_studio_metrics` pin to `v0.3.1`.
3. Clients that sent `group_by` to a metric without it now get `422` instead
   of an ungrouped result. Drop that param.

## Upgrading to 0.8.0

`0.8.0` adds list counts and resource-first metrics paths. Update the host
dependency to `recording_studio_api`, `~> 0.8.0`.

1. No migrations. Keep calling `RecordingStudioMetrics::Api.register!(api:)`.
   That call also registers `<api>_metrics_index_for_resource` at
   `:resource/metrics` and `<api>_metrics_show_for_resource` at
   `:resource/metrics/:name`. Those names and paths are reserved.
2. Each paginated list runs one extra count of distinct recording ids on
   the same relation, the same authorization scope, and the same filters,
   before the pagination token and before `limit + 1`.
3. Custom `:index` handlers, including custom nested index handlers, do
   not gain `total_count` or `count=true`. To opt in, call
   `PaginateResourceCollection` with `count:` and build the JSON inside
   `response_body`.
4. `PaginateResourceCollection` returns `Page` or `TotalCount` instead of
   `{ rows:, meta: }`. `after_service` hooks receive that object.
   `Page#response_body` yields the rows and meta. `TotalCount#response_body`
   returns `{ total_count: }` and does not yield, so count mode cannot
   serialize records.
5. `true`, `"true"`, and `"1"` are count mode. String comparison ignores
   case and surrounding spaces. `false`, `"false"`, `"0"`, a blank string,
   and `nil` return the list. Any other value raises
   `RecordingStudioApi::InvalidActionInputError` with the message
   `count must be true or false`, which the API renders as `422`
   `invalid_input`.
6. Nested `total_count` counts `child_scope` before per-child authorize
   hooks. Count mode does not call those hooks. Parent authorization still
   runs.
7. When two registered templates match one path, the template whose first
   differing segment is a literal wins. A host path `foo/metrics` beats
   `:resource/metrics` regardless of registration order. Equal specificity
   keeps registration order. Before `0.8.0`, the first registered template
   won.
8. A resource-first metrics URL is served only when the first segment is
   not a recordable on that API. `GET /folders/metrics` stays on the folder
   routes when `folders` is a recordable. `GET /api_requests/metrics` is
   the metrics catalog when `api_requests` is not a recordable.
9. `from` folds to `start` and `to` folds to `end`. For the start of the
   window, the first present name wins among `start`, `start_at`, and
   `from`. For the end, the order is `end`, `end_at`, then `to`. `from`
   and `to` are dropped before the metrics handler runs, so they are not
   passed into `RecordingStudioMetrics.execute`.
10. `group_by` stays on the params hash. `recording_studio_metrics` 0.2.2
    `ExecuteHandler` ignores it and does not pass it to `execute`.
    Undeclared `filters` are still `422`. When that handler starts passing
    `group_by` into `execute`, bump this gem's pin on
    `recording_studio_metrics`.

## Upgrading to 0.7.0

`0.7.0` routes trash and keep checks through Recording Studio Trashable's
query-only sibling API. Update the host dependency to
`recording_studio_api`, `~> 0.7.0`.

1. No migrations in this gem.
2. Add `recording_studio_trashable` `~> 0.10` (GitHub tag `v0.10.0`).
   Prefer `require "recording_studio_trashable/query"` (Gemfile
   `require: false` plus that require) so the Trashable engine,
   importmap, capability, CopyHelper, and `trash.*` metrics stay out of
   this gem's boot path.
3. Predicates use `recording_studio_trashable_kept?` /
   `recording_studio_trashable_trashed?`. Relation filters and CTE/SQL
   fragments that used `where(trashed_at: nil)` /
   `trashed_at IS NULL` use additive
   `where(recording_studio_trashable_kept_sql(...))` /
   `kept_sql(table)`. This gem does **not** chain
   `recording_studio_trashable_active` (that scope unscopes `trashed_at`
   first). Outcomes match `0.6.16`.
4. This gem does not soft-void recordings with
   `RecordingStudioTrashable.void_recording!`. Keep using Oauth (or
   Trashable trash) for grant voids and user-facing trash.
5. Hosts that want the full trash UI keep requiring the Trashable
   engine as before. Prefer predicates / `kept_sql` for new checks next
   to this gem's paths.

If you are still on `0.6.16` or older, complete
[Upgrading to 0.6.16](#upgrading-to-0616) first.

## Upgrading to 0.6.16

`0.6.16` makes `api_requests.errors_over_time` follow the same window as
`api_requests.over_time`. Update the host dependency to
`recording_studio_api`, `~> 0.6.16`.

1. No migrations.
2. Require `recording_studio_metrics` `>= 0.2.2` (GitHub tag `v0.2.2`).
   Development and dummy Gemfiles pin that tag.
3. `api_requests.errors_over_time` sums `client_error_count +
   server_error_count` on `metric_date`. It uses the requested interval,
   timezone, and window, and fills missing days with `0`. The default
   window is about the last 30 days and includes today.
4. A caller that previously received every stored day, including days
   outside that window, should pass `start_at` and `end_at`.

If you are still on `0.6.15` or older, complete
[Upgrading to 0.6.15](#upgrading-to-0615) first.

## Upgrading to 0.6.15

`0.6.15` lets site admins read operations API usage metrics before the
Admin API record exists. Update the host dependency to
`recording_studio_api`, `~> 0.6.15`.

1. No migrations.
2. `:api_requests` and `:api_keys` authorize
   `access_management_view_role` on the site admin root. Set
   `RecordingStudioAdmin.configuration.site_admin_recording_resolver`
   (or `access_recording_resolver`) to that root. A resolver that raises
   hides the metrics.
3. Workspace admins do not receive these site-wide metrics.

If you are still on `0.6.14` or older, complete
[Upgrading to 0.6.14](#upgrading-to-0614) first.

## Upgrading to 0.6.14

`0.6.14` registers API usage metrics for the operations API. Update the
host dependency to `recording_studio_api`, `~> 0.6.14`.

1. No migrations. Existing request logging and daily metric tables stay
   the same.
2. Add `recording_studio_metrics` at tag `v0.2.0`.
3. This gem only registers metric definitions. The host registers the
   Metrics endpoints once:

   ```ruby
   RecordingStudioMetrics::Api.register!(api: :operations)
   ```

4. Authorization reuses `RecordingStudioApi::Admin::ApiAuthorization`
   with the access-management view role. Do not add a second ACL.

If you are still on `0.6.13` or older, complete
[Upgrading to 0.6.11](#upgrading-to-0611) first.

## Upgrading to 0.6.11

`0.6.11` lets an endpoint or capability action name a widget id. Update the
host dependency to `recording_studio_api`, `~> 0.6.11`.

1. No migrations. Existing registrations stay the same when you omit `ui:`.
2. Pass a string widget id if MCP Apps should find the action:

   ```ruby
   RecordingStudioApi.register_endpoint(
     "presskits.edit",
     http_verb: :patch,
     path: "presskits/:id",
     handler: Presskits::Edit,
     ui: "presskits.editor"
   )

   RecordingStudioApi.register_capability_action(
     :update_presskit,
     capability: :presskits,
     handler: Presskits::Update,
     ui: "presskits.editor"
   )
   ```

3. Look the string up with the same named API and version profile as other
   action lookups:

   ```ruby
   RecordingStudioApi.ui_for("presskits.edit", api: :public, version: "v1")
   RecordingStudioApi.actions_for_ui("presskits.editor", api: :public, version: "v1")
   ```

4. Do not put widget HTML or component classes in this gem.

If you are still on `0.6.9` or older, complete
[Upgrading to 0.6.9](#upgrading-to-069) first.

## Upgrading to 0.6.9

`0.6.9` skips this gem's scoped record lookup when a per-type handler is
registered. Update the host dependency to `recording_studio_api`, `~> 0.6.9`.

1. No migrations. Types and routes without a handler keep today's lookup
   and still 404 outside the client's tree.
2. A registered handler must find the record and check access. Member
   routes pass `context.id`. Nested routes pass `context.parent_id` and
   `context.relationship_id`. Member actions such as `move` pass
   `context.id` and `context.recordable_type` on `ActionContext`.
   `context.recording` and `context.parent_recording` are unset.
3. Use `context.api_client`, `context.access_grant`, and `context.actor`
   with the owning gem's existing access checks.
4. Do not expect this gem to authorize the parent on a nested handler
   route.

If you are still on `0.6.8` or older, complete
[Upgrading to 0.6.8](#upgrading-to-068) first.

## Upgrading to 0.6.8

`0.6.8` runs a registered per-type resource handler on nested relationship
routes as well as collection and member routes. Update the host dependency
to `recording_studio_api`, `~> 0.6.8`.

1. No migrations. Nested routes without a handler keep today's shared
   `ResourceOperations` path and inline nested index/show.
2. The same registration covers nested children:

   ```ruby
   RecordingStudioApi.register_resource_handler(
     "SupportPage",
     :create,
     api: :operations,
     handler: SupportPages::Api::Create
   )
   ```

   Nested `POST /sections/:parent_id/pages` calls that handler. From
   `0.6.9` the nested route passes raw ids instead of a preloaded
   `parent_recording`. `index`, `show`, `update`, and `destroy` on the
   nested route do the same.
3. The handler owns access checks. This gem does not run the nested
   parent role check first. The nested relationship must still list the
   action in `endpoints`, and the child type must still enable the
   operation.
4. Collection and member dispatch is unchanged from `0.6.7`.

If you are still on `0.6.7` or older, complete
[Upgrading to 0.6.7](#upgrading-to-067) first.

## Upgrading to 0.6.7

`0.6.7` lets a gem register a handler for one recordable type and action.
Types without a handler keep the shared handlers. Nested relationship
routes were not included until `0.6.8`. Update the host dependency to
`recording_studio_api`, `~> 0.6.7`.

If you are still on `0.6.5` or older, complete
[Upgrading to 0.6.5](#upgrading-to-065) first.

## Upgrading to 0.6.6

`0.6.6` lets a gem register a handler for one recordable type and action.
Types without a handler keep today's shared handlers. Update the host
dependency to `recording_studio_api`, `~> 0.6.6`.

1. No migrations. Paths, tokens, OpenAPI for unregistered types, and the
   built-in resource and move handlers stay as they are.
2. Register the handler next to the capability action. Pass the recordable
   type, the action, the API, and a callable:

   ```ruby
   RecordingStudioApi.register_resource_handler(
     "SupportPage",
     :create,
     api: :operations,
     handler: SupportPages::Api::Create
   )

   RecordingStudioApi.register_resource_handler(
     "SupportPage",
     :move,
     api: :operations,
     handler: SupportPages::Api::Move
   )
   ```

   Actions are `index`, `show`, `create`, `update`, `destroy`, or a
   capability action such as `move`. `api:` defaults to `:public`.
3. The handler receives the same context the shared handler receives.
   Resource actions get a `ResourceOperationContext`. Capability actions get
   an `ActionContext`. Return `{ json:, status: }`. Route keys (`api_key`,
   `api_version`, `member_action`) are left out of that context's params
   before the action's input contract runs, so the handler sees the action
   input.
4. The handler owns access checks for that type and action. This gem does
   not run the shared member-action role check first, and it does not add
   permission, search, or other business rules. The action must still be
   enabled on that type, the same way it is today.
5. A handler registered for one type or API does not run for another type
   or API. Lookup returns `nil` when nothing is registered, and dispatch
   uses the shared handler.

If you are still on `0.6.5` or older, complete
[Upgrading to 0.6.5](#upgrading-to-065) first.

## Upgrading to 0.6.5

`0.6.5` dispatches `register_endpoint` routes on path and HTTP verb. Update
the host dependency to `recording_studio_api`, `~> 0.6.5`.

1. No migrations. Keep passing `http_verb` on `register_endpoint`. Recordable
   CRUD and capability actions do not change verbs.
2. `GET` and `POST` on the same collection path (and `GET` and `PATCH` on the
   same member path) now run the matching handler on the public API and on a
   named API such as `:operations`.
3. A registered path with no handler for the request verb returns 405 Method
   Not Allowed and an `Allow` header. It no longer returns 422
   `unsupported_action` or the wrong handler.
4. Hosts that already registered one verb per path keep working. A client that
   called the wrong verb and expected 422 should handle 405.

If you are still on `0.6.2` or older, complete
[Upgrading to 0.6.4](#upgrading-to-064) first.

## Upgrading to 0.6.4

`0.6.4` lets the new API key form open from an admin root on the public API.
Update the host dependency to `recording_studio_api`, `~> 0.6.4`.

1. No migrations. The access point must still be a type that API allows, and
   the person must be allowed to manage it.
2. When an admin root has no access point for the selected API, the form
   lists manageable roots that do. A public key opened from an admin root is
   created on the chosen workspace. It is not nested under the admin root.
3. A workspace opening the public API, and an admin root opening operations,
   still use the access point already in that tree.

If you are still on `0.6.1` or older, complete
[Upgrading to 0.6.2](#upgrading-to-062) first.

## Upgrading to 0.6.2

`0.6.2` bumps companion RecordingStudio pins only. Update the host dependency
to `recording_studio_api`, `~> 0.6.2`.

1. Companion pins: Admin `v2.0.4`, Moveable `v3.0.3`, Root Switchable
   `v0.5.3`. Recording Studio stays `~> 4.2` / `v4.2.2`, Accessible `~> 0.11`
   / `v0.11.1`, FlatPack `v0.1.143`, and Oauth `~> 0.2.2` / `v0.2.2` when the
   host uses Connect.
2. No migrations. No Accessible, auth, or registration changes in this gem.

If you are still on Accessible 0.9 or this gem before `0.6.1`, complete
[Upgrading to 0.6.1](#upgrading-to-061) first.

---

## Upgrading to 0.6.1

`0.6.1` ranks Accessible roles with `RecordingStudio::AccessRoles`. It does
not call `RecordingStudio::Access.roles`. Update the host dependency to
`recording_studio_api`, `~> 0.6.1`.

1. Upgrade Accessible to `0.11.0` or newer (`~> 0.11`) before this gem.
   Matching dummy/dev tag is `v0.11.1`. Recording Studio stays `~> 4.2` /
   `v4.2.2`. Admin `2.0.1`, Moveable `3.0.0`, Root Switchable `v0.5.0`,
   FlatPack `v0.1.143`, and Oauth `~> 0.2.2` / `v0.2.2` when the host uses
   Connect.
2. Run Accessible's migrations, then `bin/rails db:migrate`:

   ```bash
   bin/rails generate recording_studio_accessible:migrations
   bin/rails db:migrate
   ```

   `recording_studio_accesses.role` becomes a string (`view`, `edit`,
   `admin`, or a custom name). Accessible 0.10 also adds invitations.
3. Delete any `RecordingStudio::Access.define_singleton_method(:roles)` (or
   similar) shim. Do not restore `Access.roles` in the host.
4. If the host ranked roles with `RecordingStudioApi::Configuration::ACCESS_ROLE_RANKS`,
   switch to `RecordingStudio::AccessRoles::ORDER`, `value_for`,
   `satisfies?`, and `names_at_or_above`.
5. No migrations in this gem. REST, auth, and registration are unchanged.
   This gem's fallback `RecordingStudio::Access` no longer declares
   `enum :role`. Accessible owns that model in a host app.

If you are still on Accessible 0.9 or Recording Studio 4.1, complete
[Upgrading to 0.6.0](#upgrading-to-060) first.

---

## Upgrading to 0.6.0

`0.6.0` adds an optional progress reporter on handler contexts. REST request
handling is unchanged. Update the host dependency to
`recording_studio_api`, `~> 0.6.0`.

1. Companion pins are unchanged from `0.5.6`. Recording Studio `~> 4.2` /
   `v4.2.2`, Accessible `~> 0.9` / `v0.9.0`, Admin `2.0.1`, Moveable `3.0.0`,
   Root Switchable `v0.5.0`, FlatPack `v0.1.143`, and Oauth `~> 0.2.2` /
   `v0.2.2` when the host uses Connect.
2. No new migrations. No new grant hooks or token authenticators in this gem.
3. Capability, resource, and named-endpoint handlers may call
   `context.progress(current:, total:, message:)` and `context.cancelled?`.
   REST still builds contexts with `progress_reporter: nil`, so those calls
   no-op and `cancelled?` is `false`.
4. A reporter is any object that responds to `progress(current:, total:,
   message:)` and `cancelled?`. Do not pass MCP, SSE, or JSON-RPC types into
   this gem except as that duck type. Callers that construct a context
   outside REST (for example RecordingStudio MCP) pass the reporter in.

If you are still on Accessible 0.7 or Recording Studio 4.1, complete
[Upgrading to 0.5.6](#upgrading-to-056) first.

---

## Upgrading to 0.5.6

`0.5.6` accepts a public Oauth client's delegated bearer on a named API
resource path. Machine `client_credentials` clients stay bound to one API.
Update the host dependency to `recording_studio_api`, `~> 0.5.6`.

1. Companion pins are unchanged from `0.5.5`, except Oauth. Recording Studio
   `~> 4.2` / `v4.2.0`, Accessible `~> 0.9` / `v0.9.0`, Admin `2.0.1`,
   Moveable `3.0.0`, Root Switchable `v0.5.0`, FlatPack `v0.1.143`, and Oauth
   `~> 0.2.2` / `v0.2.2` when the host uses Connect.
2. No new migrations. No new grant hooks or token authenticators in this gem.
3. Keep public Registered Apps on `api_key=public`. Do not force the client
   onto the named API key. Oauth `0.2.2` mints the token. This gem accepts
   that bearer when `api_client.registered_for_api?` says the client is
   registered for the request API.
4. Confidential clients and `client_credentials` API-key clients still need
   an exact `api_key` match.

If you are still on Accessible 0.7 or Recording Studio 4.1, complete
[Upgrading to 0.5.5](#upgrading-to-055) first.

---

## Upgrading to 0.5.5

`0.5.5` routes `GET` member capability actions through the existing
`…/:id/actions/:action_name` and short `…/:id/:action_name` paths on public
and named APIs. Update the host dependency to `recording_studio_api`,
`~> 0.5.5`.

1. Companion pins are unchanged from `0.5.4`. Recording Studio `~> 4.2` /
   `v4.2.0`, Accessible `~> 0.9` / `v0.9.0`, Admin `2.0.1`, Moveable `3.0.0`,
   Root Switchable `v0.5.0`, and FlatPack `v0.1.143`.
2. No new migrations. No new capability registrations in this gem.
3. Keep `http_verb: :get` on the action registration that owns the read
   payload. Allowlist the action in `capability_actions` on the recordable
   type API. Do not add a parallel GET-only controller.
4. Mutating member actions stay verb-checked. `GET` against a `POST`-only
   action still returns `unsupported_action`.

If you are still on Accessible 0.7 or Recording Studio 4.1, complete
[Upgrading to 0.5.4](#upgrading-to-054) first.

---

## Upgrading to 0.5.4

`0.5.4` adds `RecordingStudioApi.register_endpoint` for JSON endpoints that are not
a recordable. Tree CRUD, capability actions, and OAuth Connect are unchanged.
Update the host dependency to `recording_studio_api`, `~> 0.5.4`.

1. Companion pins are unchanged from `0.5.3`. Recording Studio `~> 4.2` /
   `v4.2.0`, Accessible `~> 0.9` / `v0.9.0`, Admin `2.0.1`, Moveable `3.0.0`,
   Root Switchable `v0.5.0`, and FlatPack `v0.1.143`.
2. No new migrations. No Connect screens, token-endpoint, or grant-hook
   changes in this gem.
3. Register a named endpoint from an initializer when the host needs a path that
   is not a tree collection. Use the same mount and version prefix as the rest
   of that API. A public client still cannot call an operations-only endpoint.

   ```ruby
   RecordingStudioApi.register_endpoint(
     :ping,
     api: :public,
     http_verb: :get,
     path: "ping",
     handler: ->(_context) { { ok: true } }
   )
   ```

4. Handlers receive `RecordingStudioApi::RegisteredEndpointContext`. That context
   has the client, credential, access recording, access grant, root, and
   params. It does not have `recording`. Authorize against the client's access
   recording inside the handler when you need Accessible. The gem does not
   require a recording for these endpoints.
5. OpenAPI and Scalar list these routes under the `Endpoints` tag. They are not
   documented as a fake recordable type.

If you are still on Accessible 0.7 or Recording Studio 4.1, complete
[Upgrading to 0.5.3](#upgrading-to-053) first.

---

## Upgrading to 0.5.3

`0.5.3` adds Cloud Agent boot files so Builds fetch Cursor skills and plugin
rules. Product, OAuth Connect, token URLs, and the API surface are unchanged.
Update the host dependency to `recording_studio_api`, `~> 0.5.3`.

1. Companion pins are unchanged from `0.5.2`. Recording Studio `~> 4.2` /
   `v4.2.0`, Accessible `~> 0.9` / `v0.9.0`, Admin `2.0.1`, Moveable `3.0.0`,
   Root Switchable `v0.5.0`, and FlatPack `v0.1.143`.
2. No new migrations. No Connect screens, token-endpoint, or grant-hook
   changes in this gem.
3. Rebuild the Cloud Agent environment with Draft off so Build runs
   `.cursor/install.sh` and loads the skill pack. See
   [docs/cursor-skills.md](docs/cursor-skills.md).

If you are still on Accessible 0.7 or Recording Studio 4.1, complete
[Upgrading to 0.5.2](#upgrading-to-052) first.

---

## Upgrading to 0.5.2

`0.5.2` keeps this gem the resource server. It adds a grant hook so `recording_studio_oauth`
can plug `authorization_code` and `refresh_token` into the existing token endpoints.
Update the host dependency to `recording_studio_api`, `~> 0.5.2`.

1. Companion pins are unchanged from `0.5.1`. Recording Studio `~> 4.2` / `v4.2.0`,
   Accessible `~> 0.9` / `v0.9.0`, Admin `2.0.1`, Moveable `3.0.0`, Root Switchable
   `v0.5.0`, and FlatPack `v0.1.143`.
2. `POST /recording_studio_api/oauth/token` and
   `POST /recording_studio_api/apis/<api-name>/oauth/token` still issue
   `client_credentials` when the Oauth gem is absent. No host change is required for
   machine clients.
3. If another gem registers a grant, call
   `RecordingStudioApi.register_oauth_grant(grant_type, handler:)` at boot. List
   registered grants with `RecordingStudioApi.oauth_grants`. You cannot replace
   `client_credentials` through this hook.
4. Unknown `grant_type` values now return `invalid_grant` instead of
   `unsupported_grant_type`. Update clients that matched the old error code.
5. No new migrations. No OauthClient tables, consent views, or Connect screens in
   this gem.

If you are still on Accessible 0.7 or Recording Studio 4.1, complete
[Upgrading to 0.5.1](#upgrading-to-051) first.

---

## Upgrading to 0.5.1

`0.5.1` keeps Recording Studio `~> 4.2` and raises Accessible to `~> 0.9`. Update the host
dependency to `recording_studio_api`, `~> 0.5.1`, then apply the steps below.

1. Upgrade Accessible to `0.9.0` or newer (`~> 0.9`) before installing this gem. Matching
   dummy/dev tags are RecordingStudio `v4.2.0`, Accessible `v0.9.0`, Admin `2.0.1`,
   Moveable `3.0.0`, Root Switchable `v0.5.0`, and FlatPack `v0.1.143`.
2. If the host is still on Accessible 0.7, run
   `bin/rails generate recording_studio_accessible:migrations` and `bin/rails db:migrate`
   so `recording_studio_accesses.depends_on_recording_id` exists (added in Accessible 0.8).
   This gem has no new migrations of its own.
3. Independent grants are unchanged. Dependent grants (`depends_on:`) now void when the
   manager Access recording is moved; they stay at the old node and do not follow the move.
   Role-weaken via revise, trash, and destroy already voided dependents in Accessible 0.8.
4. `authorized?` still fail-closes off-root/weaker. No API surface, OAuth, or UI changes
   in this gem.

If you are still on Recording Studio 4.1 or Accessible 0.6, complete
[Upgrading to 0.5.0](#upgrading-to-050) first.

---

## Upgrading to 0.5.0

`0.5.0` pins this engine onto Recording Studio 4.2 and Accessible 0.7. Update the host
dependency to `recording_studio_api`, `~> 0.5.0`, then apply the steps below.

1. Upgrade RecordingStudio to `4.2.0` or newer (`~> 4.2`) and Accessible to `0.7.0` or newer
   (`~> 0.7`) before installing this gem. Matching dummy/dev tags are RecordingStudio
   `v4.2.0`, Accessible `v0.7.0`, Admin `2.0.1`, Moveable `3.0.0`, Root Switchable
   `v0.5.0`, and FlatPack `v0.1.143`.
2. Run the Recording Studio 4.0 harden indexes migration in the host
   (`rails g recording_studio:migrations` or copy
   `harden_recording_studio_indexes_and_constraints`) and `bin/rails db:migrate`.
3. Enable Accessible with `RecordingStudio.enable_capability(:accessible, on: Type)` on
   each recordable that should hold grants. Do not include
   `AllowsAccessibleChildren` / `recording_studio_accessible_children`.
4. Include `RecordingStudio::UsesDefaultLayout` on authenticated host controllers (or keep
   `config.layout_name = "recording_studio/default_layout"`). Recording Studio 4.2 applies
   `data-theme="rounded"` on `body`; hosts that still key FlatPack off `html` can stamp
   `html data-theme="rounded"` without copying the layout. Do not vendor
   `recording_studio/default_layout`.
5. First owner grants: `RecordingStudioAccessible.bootstrap_owner_access!` on an empty
   owned root. Later members: `grant_access`. Set `access_actor_types` so User and
   `RecordingStudioApi::ApiClient` can hold grants.
6. FlatPack 0.1.143 buttons use `href:` (not `url:`). Sidebar items use `text:` (not
   `label:`).
7. Run `bin/rails generate recording_studio_api:migrations` and `bin/rails db:migrate`.
   `0.5.0` allows `access_recording_id` to be null on API clients so Accessible 0.7 can
   persist the client before `grant_access` (actors must be persisted). Provision still
   assigns the access recording in the same transaction.

If you are still on a pre-`0.4.0` digest/rate-limit default, complete
[Upgrading to 0.4.0](#upgrading-to-040) first.

---

## Upgrading to 0.4.0

`0.4.0` is a pre-production breaking release focused on safer defaults and operational hardening.
Update the host dependency to `recording_studio_api`, `~> 0.4.0`, then apply the steps below.

If you are still on a pre-`0.3.0` flat-contract API, complete [Upgrading to 0.3.0](#upgrading-to-030)
first.

No database migration is required for `0.4.0`.

### 1. Token digests

1. Ensure `Rails.application.secret_key_base` is set, or set
   `RECORDING_STUDIO_API_TOKEN_DIGEST_PEPPER` / `config.token_digest_pepper`. There is no hardcoded
   digest pepper fallback.
2. `token_digest_legacy_verify` now defaults to `false`. If you still have unsalted SHA256 digests
   in the database, temporarily set `config.token_digest_legacy_verify = true`, rotate or allow
   rehash-on-login, then turn it back off.

### 2. Rate limits and named API defaults

1. Authenticated API rate limiting is on by default (`rate_limit_api_enabled = true`). Disable
   explicitly in non-production hosts if needed.
2. Fail-closed buckets default to `%w[oauth api_pre_auth api]`. Ensure Redis is reachable in
   production or tune `rate_limit_fail_closed_buckets`.
3. Named APIs default to `default_access: :read_only`. Register write operations explicitly or set
   `api.default_access = :read_write`.

### 3. Deletes, admin revoke, and mobile OAuth migrations

1. Resource `DELETE` hard-deletes the recording/recordable. Recording Studio no longer exposes a
   shared trash workflow through this gem; do not expect soft-delete/`trashed_at` behavior from
   destroy endpoints.
2. Admin credential revoke under AdminRoot is intentionally named-API scoped (not limited to the
   currently selected workspace root). Workspace operators continue to revoke via API client screens
   that are tenancy-scoped.
3. Historical mobile OAuth create/drop migrations in the dummy app remain as historical artifacts.
   Do not rewrite old migrations; hosts that never ran them can ignore
   `remove_mobile_oauth_from_recording_studio_api`.

### 4. Client features

1. Send `Idempotency-Key` on creates when retries are possible. Responses are cached in Redis for 24
   hours per API + client + key when Redis is available.
2. Collection indexes accept `filter[attribute]=value` (exact) and `q` (ILIKE across filterable
   attributes). OpenAPI documents the allowed filter attributes per resource.
3. After regenerating install artifacts, run
   `bin/rails flat_pack:prepare_tailwind_assets tailwindcss:build` so FlatPack Grid utilities scan
   correctly. Gitignore `tmp/tailwind_scan/` and `app/assets/tailwind/gem_sources.css`.

---

# Upgrading to 0.3.0

`0.3.0` is a pre-production breaking release. Upgrade API clients, recordable registrations, and
OpenAPI snapshots together; do not expect the previous response structure to remain available.

## 1. Update the gem and regenerate API artifacts

Update the host application's dependency to `recording_studio_api`, `~> 0.3.0` (or `~> 0.4.0` if
continuing through the current release). Restart the application after updating registrations, then
regenerate or re-export any OpenAPI documents, generated clients, fixtures, and contract snapshots.

No database migration is required for this release.

## 2. Update client response handling

Resource responses are now flat. Read serializer fields directly from the record and read expanded
relationships directly from their registered name.

```json
{
  "id": "workspace-1",
  "type": "Workspace",
  "root_id": "workspace-1",
  "parent_id": null,
  "created_at": "2026-08-14T00:00:00Z",
  "updated_at": "2026-08-14T00:00:00Z",
  "name": "Editorial",
  "pages": [
    { "id": "page-1", "type": "Page", "title": "Welcome" }
  ]
}
```

Replace `response.attributes.name` with `response.name` and replace
`response.relationships.pages.data` with `response.pages`. The `actions` key is removed. Standard
collection endpoints return their records in `records` and pagination details in `meta`; a limited
collection relationship reports its `limit` and `has_more` under `_meta.<relationship>`.

## 3. Update recordable registrations

Registrations must explicitly declare the keys that each serializer is allowed to emit. Replace
implicit serializer output and child-only relationship declarations with `output_keys`, `fields`,
and named `relationships`.

```ruby
RecordingStudioApi.register_recordable_type_api(
  "Workspace",
  serializer: ->(workspace, **) { { name: workspace.name } },
  output_keys: %i[name],
  writable_attributes: %i[name],
  fields: {
    cover_image_url: {
      resolver: ->(context) { context.recordable.cover_image_url },
      include: :request
    }
  },
  relationships: {
    pages: {
      source: :children,
      child_type: "Page",
      many: true,
      include: :request,
      serializer: ->(page, **) { { title: page.title } },
      output_keys: %i[title],
      limit: 20,
      endpoints: %i[index show]
    }
  }
)
```

Use `source: :children` for a real Recording Studio child edge. Use `source: :custom` with a
`resolver:` for application-defined related records; custom relationships are read-only through
the engine. A relationship serializer and `output_keys` are required, preventing accidental
serialization of arbitrary model attributes.

## 4. Request additional fields and relationships explicitly

Set `include: true` to always return a registered field or relationship. Set `include: :request`
to return it only when the client selects it:

```text
GET /recording_studio_api/api/v1/workspaces/workspace-1?include=cover_image_url,pages
```

Only registered request-enabled names may be selected. Wildcards, nested include paths, and
`include=true` are not supported. For a registered `children` relationship, clients can also
browse related records through its named endpoint, such as
`GET /recording_studio_api/api/v1/workspaces/workspace-1/pages`.

## 5. Send flat write bodies

Create and update requests send registered writable fields at the request body root:

```json
{ "name": "Editorial" }
```

Use `parent_id` only for a top-level create that chooses a parent Recording Studio record. Nested
creates obtain the parent from the route, and updates cannot change `parent_id`; use a registered
move action to change a record's parent.

`0.3.0` rejects the former `{ "attributes": { ... } }` request envelope. Send writable fields at
the request body root. The legacy response shape is not available.

## 6. Update API error handling

Resource API errors now use a nested object:

```json
{
  "error": {
    "code": "not_found",
    "message": "Resource was not found in this API scope"
  }
}
```

Read `error.code` and `error.message`. Validation failures use `code: "validation_failed"` and may
include `error.details`. OAuth token/revoke endpoints keep the OAuth wire format
`{ "error": "...", "error_description": "..." }`.
