# frozen_string_literal: true

require "test_helper"

class LookupTest < Minitest::Test
  Serializer = ->(*) { { title: "Page" } }
  PageHandler = ->(_context) { :page }
  PublishHandler = ->(_context) { :publish }
  PingHandler = ->(_context) { { ok: true } }
  OpsPingHandler = ->(_context) { { ok: :ops } }

  def setup
    @original_configuration = RecordingStudioApi.instance_variable_get(:@configuration)
    RecordingStudioApi.instance_variable_set(:@configuration, RecordingStudioApi::Configuration.new)
    RecordingStudioApi.configuration.raise_on_untyped_output_fields = false
    RecordingStudioApi.register_default_resource_actions!
  end

  def teardown
    RecordingStudioApi.instance_variable_set(:@configuration, @original_configuration)
  end

  def test_public_type_operations_default_to_not_sensitive
    register_page

    show = RecordingStudioApi.lookup(api: :public, recordable_type: "Page", operation: :show)
    destroy = RecordingStudioApi.lookup(recordable_type: "Page", operation: :destroy)

    assert_equal RecordingStudioApi::Services::ResourceOperations::Show, show.handler
    assert_equal false, show.sensitive
    assert_equal %i[public], show.apis
    assert_equal RecordingStudioApi::Services::ResourceOperations::Destroy, destroy.handler
    assert_equal false, destroy.sensitive
  end

  def test_explicit_sensitive_operations_mark_only_those_names
    register_page(sensitive: %i[destroy])

    show = RecordingStudioApi.lookup(recordable_type: "Page", operation: :show)
    destroy = RecordingStudioApi.lookup(recordable_type: "Page", operation: :destroy)

    assert_equal false, show.sensitive
    assert_equal true, destroy.sensitive
  end

  def test_operations_api_type_operations_default_to_sensitive
    RecordingStudioApi.configuration.api(:operations)
    RecordingStudioApi.register_default_resource_actions!(api: :operations)
    RecordingStudioApi.register_recordable_type_api(
      "Page",
      api: :operations,
      operations: %i[index show destroy],
      serializer: Serializer,
      output_keys: %i[title]
    )

    show = RecordingStudioApi.lookup(api: :operations, recordable_type: "Page", operation: :show)
    destroy = RecordingStudioApi.lookup(api: :operations, recordable_type: "Page", operation: :destroy)

    assert_equal true, show.sensitive
    assert_equal true, destroy.sensitive
    assert_equal %i[operations], show.apis
    refute RecordingStudioApi.lookup(api: :public, recordable_type: "Page", operation: :show)
  end

  def test_operations_api_keeps_every_operation_sensitive_when_listing_destroy
    RecordingStudioApi.configuration.api(:operations)
    RecordingStudioApi.register_default_resource_actions!(api: :operations)
    RecordingStudioApi.register_recordable_type_api(
      "Page",
      api: :operations,
      operations: %i[index show destroy],
      serializer: Serializer,
      output_keys: %i[title],
      sensitive: %i[destroy]
    )

    show = RecordingStudioApi.lookup(api: :operations, recordable_type: "Page", operation: :show)
    destroy = RecordingStudioApi.lookup(api: :operations, recordable_type: "Page", operation: :destroy)

    assert_equal true, show.sensitive
    assert_equal true, destroy.sensitive
  end

  def test_unknown_sensitive_operation_raises_at_registration
    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      register_page(sensitive: %i[export])
    end

    assert_includes error.message, "Unknown API operations in sensitive"
    assert_includes error.message, "export"
  end

  def test_type_operation_lookup_returns_input_output_and_http_handler
    custom_destroy = ->(_context) { :custom }
    register_page(writable_attributes: %i[title])
    RecordingStudioApi.register_resource_handler("Page", :destroy, handler: custom_destroy)

    create = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)
    destroy = RecordingStudioApi.lookup(recordable_type: "Page", operation: :destroy)

    assert_equal custom_destroy, destroy.handler
    assert_equal(
      { title: { type: :string, required: false, allow_blank: true } },
      create.input_contract
    )
    assert_equal({}, destroy.input_contract)
    assert_nil create.input_contract_for("Page")
    assert_equal "object", create.output_schema[:type]
    assert_equal %w[id type root_id created_at updated_at], create.output_schema[:required]
    assert create.output_schema[:properties].key?(:title)
  end

  def test_capability_action_defaults_and_explicit_flags
    RecordingStudioApi.register_capability_action(
      :publish,
      capability: :publishable,
      handler: PublishHandler,
      input_contract: {
        fields: {
          note: {
            type: :string,
            required: true,
            allow_blank: false,
            description: "Shown on the published page.",
            example: "Ready"
          }
        }
      },
      openapi: {
        responses: {
          "200" => {
            content: {
              "application/json" => {
                schema: { type: "object", properties: { published: { type: "boolean" } } }
              }
            }
          }
        }
      }
    )
    RecordingStudioApi.configuration.api(:operations)
    RecordingStudioApi.register_capability_action(
      :publish,
      api: :operations,
      capability: :publishable,
      handler: PublishHandler
    )
    RecordingStudioApi.register_capability_action(
      :audit,
      api: :operations,
      capability: :auditable,
      handler: ->(_context) { :audit },
      sensitive: false
    )
    RecordingStudioApi.register_capability_action(
      :secret_publish,
      capability: :publishable,
      handler: PublishHandler,
      sensitive: true
    )

    public_publish = RecordingStudioApi.lookup(api: :public, action: :publish)
    operations_publish = RecordingStudioApi.lookup(api: :operations, action: :publish)
    audit = RecordingStudioApi.lookup(api: :operations, action: :audit)
    secret = RecordingStudioApi.lookup(action: :secret_publish)

    assert_equal PublishHandler, public_publish.handler
    assert_equal false, public_publish.sensitive
    assert_equal %i[public operations], public_publish.apis
    assert_equal :string, public_publish.input_contract[:note][:type]
    assert_equal true, public_publish.input_contract[:note][:required]
    assert_equal false, public_publish.input_contract[:note][:allow_blank]
    assert_equal "Shown on the published page.", public_publish.input_contract[:note][:description]
    assert_equal "Ready", public_publish.input_contract[:note][:example]
    assert_equal({ type: "object", properties: { published: { type: "boolean" } } }, public_publish.output_schema)
    assert_equal true, operations_publish.sensitive
    assert_equal false, audit.sensitive
    assert_equal true, secret.sensitive
    assert_equal %i[public], secret.apis
  end

  def test_registered_endpoint_defaults_and_explicit_flags
    RecordingStudioApi.register_endpoint(
      :ping,
      http_verb: :get,
      path: "ping",
      handler: PingHandler,
      input_contract: {
        fields: {
          token: { type: :string, required: false }
        }
      }
    )
    RecordingStudioApi.register_endpoint(
      :ping,
      api: :operations,
      http_verb: :get,
      path: "ping",
      handler: OpsPingHandler
    )
    RecordingStudioApi.register_endpoint(
      :health,
      api: :operations,
      http_verb: :get,
      path: "health",
      handler: PingHandler,
      sensitive: false
    )
    RecordingStudioApi.register_endpoint(
      :secret_ping,
      http_verb: :get,
      path: "secret-ping",
      handler: PingHandler,
      sensitive: true
    )

    public_ping = RecordingStudioApi.lookup(api: :public, endpoint: :ping)
    operations_ping = RecordingStudioApi.lookup(api: :operations, endpoint: :ping)
    health = RecordingStudioApi.lookup(api: :operations, endpoint: :health)
    secret = RecordingStudioApi.lookup(endpoint: :secret_ping)

    assert_equal PingHandler, public_ping.handler
    assert_equal OpsPingHandler, operations_ping.handler
    assert_equal false, public_ping.sensitive
    assert_equal %i[public operations], public_ping.apis
    assert_equal({ token: { type: :string, required: false } }, public_ping.input_contract)
    assert_equal({ type: "object" }, public_ping.output_schema)
    assert_equal true, operations_ping.sensitive
    assert_equal false, health.sensitive
    assert_equal true, secret.sensitive
  end

  def test_merging_sensitive_operations_follows_explicit_set_rules
    register_page
    RecordingStudioApi.register_recordable_type_api("Page", sensitive: %i[destroy])

    assert_equal false, RecordingStudioApi.lookup(recordable_type: "Page", operation: :show).sensitive
    assert_equal true, RecordingStudioApi.lookup(recordable_type: "Page", operation: :destroy).sensitive

    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_recordable_type_api("Page", sensitive: %i[update])
    end
    assert_includes error.message, "Sensitive operations cannot be redefined"
  end

  def test_invalid_sensitive_flag_raises_at_registration
    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_capability_action(
        :publish,
        capability: :publishable,
        handler: PublishHandler,
        sensitive: "yes"
      )
    end
    assert_includes error.message, "sensitive must be true or false"

    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_endpoint(
        :ping,
        http_verb: :get,
        path: "ping",
        handler: PingHandler,
        sensitive: "yes"
      )
    end
    assert_includes error.message, "sensitive must be true or false"
  end

  def test_registration_as_json_omits_sensitive
    register_page(sensitive: %i[destroy])
    RecordingStudioApi.register_capability_action(
      :secret_publish,
      capability: :publishable,
      handler: PublishHandler,
      sensitive: true
    )
    RecordingStudioApi.register_endpoint(
      :secret_ping,
      http_verb: :get,
      path: "secret-ping",
      handler: PingHandler,
      sensitive: true
    )

    page = RecordingStudioApi.configuration.recordable_registry.fetch("Page")
    action = RecordingStudioApi.capability_action(:secret_publish)
    endpoint = RecordingStudioApi.registered_endpoint(:secret_ping)

    refute page.as_json.key?(:sensitive)
    refute action.as_json.key?(:sensitive)
    refute endpoint.as_json.key?(:sensitive)
    assert_equal %i[destroy], page.sensitive_operations
    assert_equal true, action.sensitive
    assert_equal true, endpoint.sensitive
  end

  def test_page_create_lookup_marks_title_required_and_not_blank
    register_page(
      writable_attributes: %i[title],
      openapi: {
        details_schema: {
          type: "object",
          properties: { title: { type: "string", minLength: 1 } },
          required: ["title"]
        }
      }
    )

    create = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)
    update = RecordingStudioApi.lookup(recordable_type: "Page", operation: :update)

    assert_equal true, create.input_contract[:title][:required]
    assert_equal false, create.input_contract[:title][:allow_blank]
    assert_equal false, update.input_contract[:title][:required]
    assert_equal false, update.input_contract[:title][:allow_blank]
  end

  def test_page_body_field_includes_enum_from_details_schema
    register_page(
      writable_attributes: %i[title body],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            title: { type: "string" },
            body: { type: "string", enum: %w[short long] }
          }
        }
      }
    )

    create = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)

    assert_equal %w[short long], create.input_contract[:body][:enum]
  end

  def test_page_items_field_includes_nested_object_shape
    register_page(
      writable_attributes: %i[items],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            items: {
              type: "object",
              properties: {
                heading: { type: "string" }
              }
            }
          }
        }
      }
    )

    create = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)

    assert_equal :hash, create.input_contract[:items][:type]
    assert_equal({ heading: { type: "string" } }, create.input_contract[:items][:properties])
  end

  def test_page_update_lookup_drops_immutable_fields_and_keeps_shape
    register_page(
      writable_attributes: %i[title body items],
      immutable_fields: %i[title],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            title: { type: "string" },
            body: { type: "string", enum: %w[short long] },
            items: {
              type: "object",
              properties: {
                heading: { type: "string" }
              }
            }
          }
        }
      }
    )

    update = RecordingStudioApi.lookup(recordable_type: "Page", operation: :update)

    refute update.input_contract.key?(:title)
    assert_equal false, update.input_contract[:body][:required]
    assert_equal %w[short long], update.input_contract[:body][:enum]
    assert_equal :hash, update.input_contract[:items][:type]
    assert_equal({ heading: { type: "string" } }, update.input_contract[:items][:properties])
  end

  def test_non_column_writable_immutable_field_is_create_only
    register_page(
      writable_attributes: %i[credit_id],
      immutable_fields: %i[credit_id],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            credit_id: { type: "string" }
          }
        }
      }
    )

    create = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)
    update = RecordingStudioApi.lookup(recordable_type: "Page", operation: :update)

    assert_equal({ type: :string, required: false, allow_blank: true }, create.input_contract[:credit_id])
    refute update.input_contract.key?(:credit_id)
    assert_equal({}, update.input_contract)
  end

  def test_index_lookup_output_schema_covers_the_list_and_the_count
    register_page(
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            title: { type: "string" }
          }
        }
      }
    )

    schema = RecordingStudioApi.lookup(recordable_type: "Page", operation: :index).output_schema
    list_schema, count_schema = schema.fetch(:oneOf)
    show = RecordingStudioApi.lookup(recordable_type: "Page", operation: :show)

    assert_equal RecordingStudioApi::Services::DocumentationCatalog.index_output_schema("Page", filter_meta: true), schema
    assert_equal "Resource list", list_schema.fetch(:title)
    assert_equal %w[resource type records meta], list_schema.fetch(:required)
    assert_equal %w[limit sort order has_more next_pagination_token], list_schema.dig(:properties, :meta, :required)
    assert list_schema.dig(:properties, :meta, :properties).key?(:total_count)
    assert list_schema.dig(:properties, :meta, :properties).key?(:filter)
    assert list_schema.dig(:properties, :records, :items, :properties).key?(:title)
    assert_equal "Count", count_schema.fetch(:title)
    assert_equal ["total_count"], count_schema.fetch(:required)
    assert_equal false, count_schema.fetch(:additionalProperties)
    assert_equal [:total_count], count_schema.fetch(:properties).keys
    assert_equal "object", show.output_schema.fetch(:type)
    refute show.output_schema.key?(:oneOf)
  end

  def test_lookup_deep_dups_schema_and_contract
    register_page(writable_attributes: %i[title])
    first = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)
    second = RecordingStudioApi.lookup(recordable_type: "Page", operation: :create)
    catalog = RecordingStudioApi::Services::DocumentationCatalog.recording_schema("Page")

    first.input_contract[:title][:type] = :integer
    first.output_schema[:required] << "hijacked"

    assert_equal :string, second.input_contract[:title][:type]
    refute_includes catalog[:required], "hijacked"
  end

  def test_omitted_returns_keeps_a_bare_object_output_schema
    register_page
    RecordingStudioApi.register_capability_action(
      :set_image,
      capability: :imageable,
      handler: PublishHandler
    )
    RecordingStudioApi.register_endpoint(
      :plain_ping,
      http_verb: :get,
      path: "plain-ping",
      handler: PingHandler
    )

    action = RecordingStudioApi.lookup(recordable_type: "Page", action: :set_image)
    endpoint = RecordingStudioApi.lookup(endpoint: :plain_ping)

    assert_equal({ type: "object" }, action.output_schema)
    assert_equal({ type: "object" }, endpoint.output_schema)
    assert_nil action.output_schema[:properties]
  end

  def test_returns_record_uses_that_apis_record_schema
    register_page(capability_actions: %i[set_image])
    RecordingStudioApi.configuration.api(:operations)
    RecordingStudioApi.register_recordable_type_api(
      "Page",
      api: :operations,
      serializer: Serializer,
      output_keys: %i[name],
      capability_actions: %i[set_image]
    )
    register_record_action
    register_record_action(api: :operations)
    register_record_endpoint
    register_record_endpoint(api: :operations)

    public_action = RecordingStudioApi.lookup(api: :public, recordable_type: "Page", action: :set_image)
    operations_action = RecordingStudioApi.lookup(api: :operations, recordable_type: "Page", action: :set_image)
    public_endpoint = RecordingStudioApi.lookup(api: :public, endpoint: :current_page)
    operations_endpoint = RecordingStudioApi.lookup(api: :operations, endpoint: :current_page)

    assert public_action.output_schema[:properties].key?(:title)
    refute public_action.output_schema[:properties].key?(:name)
    assert_equal %w[id type root_id created_at updated_at], public_action.output_schema[:required]
    assert operations_action.output_schema[:properties].key?(:name)
    refute operations_action.output_schema[:properties].key?(:title)
    assert_equal public_action.output_schema, public_endpoint.output_schema
    assert_equal operations_action.output_schema, operations_endpoint.output_schema
    assert_equal({ type: "object" }, RecordingStudioApi.lookup(action: :set_image).output_schema)
  end

  def test_openapi_response_schema_wins_over_returns_record
    published = { type: "object", properties: { published: { type: "boolean" } } }
    register_page(capability_actions: %i[set_image])
    register_record_action(openapi: published_openapi(published))
    register_record_endpoint(openapi: published_openapi(published))

    assert_equal published, RecordingStudioApi.lookup(recordable_type: "Page", action: :set_image).output_schema
    assert_equal published, RecordingStudioApi.lookup(endpoint: :current_page).output_schema

    with_page_catalog do
      catalog = RecordingStudioApi::Services::DocumentationCatalog.call
      document = RecordingStudioApi::Services::OpenapiDocument.call

      assert_equal published, catalog_action_schema(catalog)
      assert_equal published, catalog_endpoint_schema(catalog, "current_page")
      assert_equal({ "type" => "object", "properties" => { "published" => { "type" => "boolean" } } }, openapi_action_schema(document))
      assert_equal openapi_action_schema(document), openapi_endpoint_schema(document, "/recording_studio_api/api/v1/current-page")
    end
  end

  def test_returns_record_agrees_across_lookup_catalog_and_openapi
    register_page(capability_actions: %i[set_image])
    register_record_action
    register_record_endpoint
    RecordingStudioApi.register_endpoint(
      :plain_ping,
      http_verb: :get,
      path: "plain-ping",
      handler: PingHandler
    )

    with_page_catalog do
      looked_up = RecordingStudioApi.lookup(recordable_type: "Page", action: :set_image)
      endpoint = RecordingStudioApi.lookup(endpoint: :current_page)
      catalog = RecordingStudioApi::Services::DocumentationCatalog.call
      document = RecordingStudioApi::Services::OpenapiDocument.call
      action_doc = openapi_action_schema(document)
      endpoint_doc = openapi_endpoint_schema(document, "/recording_studio_api/api/v1/current-page")

      assert_equal looked_up.output_schema, endpoint.output_schema
      assert_equal looked_up.output_schema, catalog_action_schema(catalog)
      assert_equal looked_up.output_schema, catalog_endpoint_schema(catalog, "current_page")
      assert looked_up.output_schema[:properties].key?(:title)
      assert_equal({ type: "object" }, catalog_endpoint_schema(catalog, "plain_ping"))
      assert_equal "object", action_doc["type"]
      assert action_doc["properties"].key?("title")
      assert_equal %w[id type root_id created_at updated_at], action_doc["required"]
      assert_equal action_doc, endpoint_doc
      refute openapi_endpoint_schema(document, "/recording_studio_api/api/v1/plain-ping")["properties"]
    end
  end

  def test_declared_action_response_schema_replaces_the_record_schema
    records = {
      type: "object",
      properties: {
        records: {
          type: "array",
          items: {
            type: "object",
            properties: {
              id: { type: "string" },
              type: { type: "string" }
            }
          }
        }
      }
    }
    register_page(capability_actions: %i[list_items keep_record])
    RecordingStudioApi.register_capability_action(
      :list_items,
      capability: :imageable,
      handler: PublishHandler,
      openapi: {
        description: "Listed rows.",
        responses: {
          "200" => {
            description: "Rows.",
            content: {
              "application/json" => { schema: records }
            }
          },
          "422" => { description: "Invalid list." }
        }
      }
    )
    RecordingStudioApi.register_capability_action(
      :keep_record,
      capability: :imageable,
      handler: PublishHandler
    )
    RecordingStudioApi.register_endpoint(
      :list_rows,
      http_verb: :get,
      path: "list-rows",
      handler: PingHandler,
      openapi: {
        responses: {
          "200" => {
            description: "Rows.",
            content: {
              "application/json" => { schema: records }
            }
          }
        }
      }
    )

    with_page_catalog do
      catalog = RecordingStudioApi::Services::DocumentationCatalog.call
      document = RecordingStudioApi::Services::OpenapiDocument.call
      listed = catalog_action(catalog, "list_items")
      listed_responses = listed.fetch(:openapi).fetch(:responses)
      kept = catalog_action_schema(catalog, "keep_record")
      openapi_listed = openapi_action_schema(document, "list_items")

      assert_equal records, success_schema(listed_responses)
      refute success_schema(listed_responses)[:properties].key?(:root_id)
      refute success_schema(listed_responses)[:properties].key?(:title)
      assert_equal "Rows.", response_entry(listed_responses, "200")[:description]
      assert_equal "Invalid list.", response_entry(listed_responses, "422")[:description]
      assert_equal "Listed rows.", listed.fetch(:description)
      assert kept[:properties].key?(:id)
      assert kept[:properties].key?(:title)
      refute kept[:properties].key?(:records)
      assert_equal %w[id type], openapi_listed.dig("properties", "records", "items", "properties").keys.sort
      refute openapi_listed["properties"].key?("root_id")
      refute openapi_listed["properties"].key?("title")
      assert_equal records, catalog_endpoint_schema(catalog, "list_rows")
      refute openapi_endpoint_schema(document, "/recording_studio_api/api/v1/list-rows")["properties"].key?("root_id")
    end
  end

  def test_returns_record_requires_recordable_type_on_an_endpoint
    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_endpoint(
        :current_page,
        http_verb: :get,
        path: "current-page",
        handler: PingHandler,
        returns: :record
      )
    end

    assert_includes error.message, "recordable_type"
    assert_nil RecordingStudioApi.registered_endpoint(:current_page)
  end

  def test_invalid_returns_value_raises
    action_error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_capability_action(
        :set_image,
        capability: :imageable,
        handler: PublishHandler,
        returns: :workspace
      )
    end
    endpoint_error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_endpoint(
        :current_page,
        http_verb: :get,
        path: "current-page",
        handler: PingHandler,
        returns: :workspace
      )
    end

    assert_includes action_error.message, "returns must be :record"
    assert_includes endpoint_error.message, "returns must be :record"
    assert_nil RecordingStudioApi.capability_action(:set_image)
    assert_nil RecordingStudioApi.registered_endpoint(:current_page)
  end

  def test_capability_action_uses_per_type_input_contract
    register_embed_action

    page = RecordingStudioApi.lookup(action: :enable_embed, recordable_type: "Page")
    folder = RecordingStudioApi.lookup(action: :enable_embed, recordable_type: "Folder")
    bare = RecordingStudioApi.lookup(action: :enable_embed)

    assert_equal({ title: { type: :string, required: true } }, page.input_contract)
    assert_equal page.input_contract, page.input_contract_for("Page")
    assert_equal [:required, :type], page.input_contract_for("Page").fetch(:title).keys.sort
    refute page.input_contract.key?(:style_source)
    refute page.input_contract.key?(:font)
    refute page.input_contract.key?(:colours)

    assert_equal %i[colours font style_source], folder.input_contract.keys.sort
    assert_equal folder.input_contract, folder.input_contract_for("Folder")
    assert_equal [:required, :type], folder.input_contract_for("Folder").fetch(:font).keys.sort
    assert_nil folder.input_contract_for("Workspace")

    assert_equal %i[colours font style_source], bare.input_contract.keys.sort
    assert_equal page.input_contract, bare.input_contract_for("Page")
    assert_nil bare.input_contract_for("Workspace")
    assert_nil bare.input_contract_for(nil)
  end

  def test_capability_action_input_contract_falls_back_when_hook_is_absent_or_nil
    static = { style_source: { type: :string, required: false } }
    RecordingStudioApi.register_capability_action(
      :enable_embed,
      capability: :embeddable,
      handler: PublishHandler,
      input_contract: { fields: static }
    )
    absent = RecordingStudioApi.lookup(action: :enable_embed, recordable_type: "Page")

    assert_equal static, absent.input_contract
    assert_nil absent.input_contract_for("Page")

    RecordingStudioApi.instance_variable_set(:@configuration, RecordingStudioApi::Configuration.new)
    RecordingStudioApi.register_capability_action(
      :enable_embed,
      capability: :embeddable,
      handler: PublishHandler,
      input_contract: { fields: static },
      input_contract_for: lambda { |type:|
        next if type.to_s == "Page"

        { fields: { font: { type: :string, required: false } } }
      }
    )
    blank = RecordingStudioApi.lookup(action: :enable_embed, recordable_type: "Page")

    assert_equal static, blank.input_contract
    assert_nil blank.input_contract_for("Page")
    assert_equal({ font: { type: :string, required: false } }, blank.input_contract_for("Folder"))
  end

  def test_input_contract_for_must_be_callable
    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_capability_action(
        :enable_embed,
        capability: :embeddable,
        handler: PublishHandler,
        input_contract_for: { fields: {} }
      )
    end

    assert_includes error.message, "input_contract_for must respond to call"
    assert_nil RecordingStudioApi.capability_action(:enable_embed)
  end

  def test_lookup_returns_nil_for_unknown_targets
    register_page(operations: %i[index show])

    assert_nil RecordingStudioApi.lookup(recordable_type: "Page", operation: :destroy)
    assert_nil RecordingStudioApi.lookup(action: :missing)
    assert_nil RecordingStudioApi.lookup(endpoint: :missing)
  end

  private

  def register_embed_action
    RecordingStudioApi.register_capability_action(
      :enable_embed,
      capability: :embeddable,
      handler: PublishHandler,
      input_contract: {
        fields: {
          style_source: { type: :string, required: false },
          font: { type: :string, required: false },
          colours: { type: :string, required: false }
        }
      },
      input_contract_for: lambda { |type:|
        case type.to_s
        when "Page"
          { fields: { title: { type: :string, required: true } } }
        when "Folder"
          {
            fields: {
              style_source: { type: :string, required: false },
              font: { type: :string, required: false },
              colours: { type: :string, required: false }
            }
          }
        end
      }
    )
  end

  def register_page(**)
    RecordingStudioApi.register_recordable_type_api(
      "Page",
      serializer: Serializer,
      output_keys: %i[title],
      **
    )
  end

  def register_record_action(**)
    RecordingStudioApi.register_capability_action(
      :set_image,
      capability: :imageable,
      handler: PublishHandler,
      returns: :record,
      **
    )
  end

  def register_record_endpoint(**)
    RecordingStudioApi.register_endpoint(
      :current_page,
      http_verb: :get,
      path: "current-page",
      recordable_type: "Page",
      handler: PingHandler,
      returns: :record,
      **
    )
  end

  def published_openapi(schema)
    {
      responses: {
        "200" => {
          description: "Flag.",
          content: {
            "application/json" => { schema: schema }
          }
        }
      }
    }
  end

  def with_page_catalog(&block)
    singleton = RecordingStudioApi.singleton_class
    original = RecordingStudioApi.method(:api_recordable_types)
    singleton.send(:define_method, :api_recordable_types) { |*| ["Page"] }
    RecordingStudio.stub(:capability_enabled?, ->(capability, **) { capability.to_sym == :imageable }) do
      block.call
    end
  ensure
    singleton.send(:define_method, :api_recordable_types, original)
  end

  def catalog_action(catalog, action_name)
    section = catalog.fetch(:resources).find { |resource| resource.fetch(:resource) == "pages" }
    section.fetch(:endpoints).find { |entry| entry.fetch(:path).end_with?("/actions/#{action_name}") }
  end

  def catalog_action_schema(catalog, action_name = "set_image")
    success_schema(catalog_action(catalog, action_name).fetch(:openapi).fetch(:responses))
  end

  def catalog_endpoint_schema(catalog, name)
    endpoint = catalog.fetch(:endpoints).find { |entry| entry.fetch(:action_name) == name }
    success_schema(endpoint.fetch(:openapi).fetch(:responses))
  end

  def success_schema(responses)
    response = response_entry(responses, "200")
    content = response[:content] || response["content"]
    json = content[:"application/json"] || content["application/json"]
    json[:schema] || json["schema"]
  end

  def response_entry(responses, status)
    key = responses.keys.find { |candidate| candidate.to_s == status }
    responses.fetch(key)
  end

  def openapi_action_schema(document, action_name = "set_image")
    openapi_endpoint_schema(document, "/recording_studio_api/api/v1/pages/{id}/actions/#{action_name}", "post")
  end

  def openapi_endpoint_schema(document, path, verb = "get")
    document.fetch(:paths).fetch(path).fetch(verb).fetch(:responses).fetch("200").fetch("content").fetch("application/json").fetch("schema")
  end
end
