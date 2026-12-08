# Run an action on a public published recording

A caller in one workspace can run one opted-in action against a recording in another root. The recording has to be the expected type, kept, and accepted by a check the type's gem registered for that API. Press kits use this when a journalist starts a conversation from a published press center.

The default stays inside the caller's root. Omit `target:` and lookup, authorization, and errors stay as they are.

## Register the check

The gem that owns the recordable registers one check per API. The check answers whether that recording is public and published. This gem does not decide what published means.

```ruby
RecordingStudioApi.register_public_target_check(
  "PressKit",
  api: :public,
  check: ->(recording) { PublishedKits.readable?(recording) }
)
```

Register a different check for a named API. A public check is not used on `operations`, and an operations check is not used on `public`. A second registration for the same type and API raises `ConfigurationError`.

No check for the target's type on that API is a 404. A check that returns false is the same 404. A check that raises is the same 404. The log line names the error class and does not include the recording.

## Opt in on the action

```ruby
RecordingStudioApi.register_capability_action(
  :contact,
  capability: :contactable,
  http_verb: :post,
  required_role: :edit,
  target: :public_published,
  handler: PressCenter::Contact
)
```

`target:` accepts `:public_published` or the string `"public_published"`. Any other value raises `ConfigurationError`.

The same keyword works on `register_endpoint` when the endpoint scopes a recording (`:id` or `:recording_id`, a `recordable_type`, and `scope_id` left on). An endpoint that does not scope a recording raises `ConfigurationError`.

Do not combine `target: :public_published` with `owns_scoping: true` or `include_trashed: true`. Registration raises `ConfigurationError`.

A resource handler for the same type and action does not carry `target:`. `capability!` reads scope from that registration and does not apply the action's flag. Leave the resource handler unset so the action's `target:` applies.

## What the guard does

`HandlerGuard.capability!` and `HandlerGuard.endpoint!` call `HandlerGuard.resolve_target!`. Recording Studio MCP calls those methods from its own dispatcher. It does not copy this lookup.

1. The guard tries the caller's scoped lookup first. A recording already in that scope, including a trashed one, keeps today's result, role check, and error text.
2. Otherwise the guard loads the id with `Recording.unscoped`. It then requires the expected recordable type, a kept recording, and a passing check.
3. Any miss in that second step raises `NotFoundError` with `HandlerGuard::MISSING`. Type, trash, an unpublished recording, a false check, a check that raises, and a missing check all use that sentence. Callers cannot tell those states apart.

A blank id still uses the scoped missing message.

## Authorize the caller's workspace

A cross-root target authorizes `required_role` against `access_grant.scope_recording`, the caller's own workspace. It does not authorize against the target.

An invalid or missing bearer is still 401. A grant that lacks the role on the caller's workspace is still 403. Authentication still runs before this lookup.

`HandlerGuard::Result#public_target?` is true only for the cross-root case. The handler context exposes the same flag as `context.public_target?`. `context.root_recording` stays the caller's root. Create the caller's own rows from that root, for example a conversation whose sender is the caller.

## Write safety

The cross-root recording handed to the handler is read-only, and so is its recordable. `update`, `update!`, `destroy`, and `destroy!` raise `ActiveRecord::ReadOnlyRecord`. Nothing is written.

Handlers may create the caller's own records. They must not change the target. Do not load a fresh copy of the target and write that either. An in-scope target is not marked read-only.

## Docs for MCP

The Documentation Catalog entry includes `target: "public_published"`. The OpenAPI operation includes `x-target: "public_published"`. Both are omitted when the flag is off.

```ruby
result = RecordingStudioApi::HandlerGuard.resolve_target!(
  access_grant: access_grant,
  id: id,
  recordable_type: "PressKit",
  target: :public_published
)

result.public_target?   # true when the recording is outside the caller's root
result.recording        # read-only in that case
```

The check API is the access grant's API (`access_grant.api_client.api_key`, or `public` when the client is missing). `capability!`, `endpoint!`, and `resolve_target!` take an optional `api:`. It has to be that same API. A different value raises `ArgumentError` and does not run the other API's check. Prefer those three methods when the dispatcher also authorizes and runs the handler. `resolve_target!` is the shared lookup.

Idempotency, rate limits, metrics, and the response envelope are unchanged.
