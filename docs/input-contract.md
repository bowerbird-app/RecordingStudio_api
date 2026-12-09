# Give a capability action a per-type input contract

`input_contract:` is the contract every type uses. Pass `input_contract_for:` when one recordable type accepts a different set of fields. A type that does not declare a field must not publish that field in the documentation catalog, in OpenAPI, or through `lookup`.

## Register the hook

```ruby
RecordingStudioApi.register_capability_action(
  :enable_embed,
  capability: :embeddable,
  handler: Embeddable::Enable,
  input_contract: {
    fields: {
      style_source: { type: :string, required: false },
      font: { type: :string, required: false },
      colours: { type: :string, required: false }
    }
  },
  input_contract_for: ->(type:) {
    case type.to_s
    when "Page"
      { fields: { title: { type: :string, required: true } } }
    when "Folder"
      nil
    end
  }
)
```

The callable receives `type:`. `type` is the recordable type string, such as `"Page"`. Return an input contract hash, a `RecordingStudioApi::ActionInputContract`, or nil.

A hash uses the same shape as `input_contract:`. `fields` is a hash of field name to rules. Rules use `type`, `required`, `allow_blank`, `enum`, `description`, `example`, `items`, and `properties` the same way a static contract does. Nil keeps the static `input_contract`. A value that does not respond to `call` raises `ConfigurationError` at registration.

The hook should return the same contract for the same type every time. Catalog generation and request validation each call it.

## Request validation

Member actions validate the body with that type's contract. The type is the recordable type for the route resource. Allowed fields are accepted. Any other field is rejected when the contract rejects unknown parameters, which is the default. A missing required field is rejected.

`parent: :server` still removes `parent_id` from the contract and from the request before validation. The handler does not see `parent_id`.

## Catalog and OpenAPI

The documentation catalog builds each type's action request body from that type's contract. The action entry's `input_contract` is the resolved contract `as_json`, with `parent_id` removed when the action uses `parent: :server`. OpenAPI `requestBody` uses that schema. The generated document is the `openapi.json` response.

`openapi:` and `openapi_for:` can still add a summary, a description, parameters, and responses. Those keys merge. When the hook returns a contract, that contract replaces the request schema after the merge. Properties that exist only on `openapi:` or `openapi_for:` are not published for that type. A hook that returns nil keeps the static contract and the previous request-body merge.

An empty field list removes the request body for that type.

`returns: :record` still selects the record schema for the 200 response. A 200 schema in `openapi:` or `openapi_for:` still replaces that record schema. `target: :public_published` still sets the catalog `target` and OpenAPI `x-target`. Neither flag changes the input contract.

## What consumers read

`RecordingStudioApi.lookup` is the method MCP and other consumers read.

```ruby
looked = RecordingStudioApi.lookup(action: :enable_embed, recordable_type: "Page")

looked.input_contract
# Page's field hash, or the static field hash when the hook is absent or returns nil

looked.input_contract_for("Folder")
# Folder's field hash, or nil when the hook is absent or returns nil
```

`input_contract_for(type)` returns nil or a field hash. The hash matches `input_contract`. Each entry is a field name pointing at a rules hash. One schema builder can read either value and build `inputSchema` from `type`, `required`, `allow_blank`, `enum`, `description`, `example`, `items`, and `properties`.

Call `input_contract_for(type)` first. When it returns nil, use `input_contract`.

`input_contract` follows the `recordable_type` passed to `lookup`. Omit `recordable_type` when you want `input_contract` to stay the static contract while you call `input_contract_for` for more than one type. Pass the same type to `lookup` and to `input_contract_for` when you only need one type.

Type-operation lookups and named-endpoint lookups answer `input_contract_for` with nil.

`ActionRegistration#input_contract_for(type)` returns an `ActionInputContract` or nil. That is the same class as `ActionRegistration#input_contract`. `lookup` turns it into the field hash above. Registration `as_json` keeps the static contract, because that dump has no type.
