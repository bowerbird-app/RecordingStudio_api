# frozen_string_literal: true

require "test_helper"
require "recording_studio_api/test_helpers"

class OutputSchemaCheckTest < Minitest::Test
  include RecordingStudioApi::TestHelpers

  def setup
    @original_configuration = RecordingStudioApi.instance_variable_get(:@configuration)
    RecordingStudioApi.instance_variable_set(:@configuration, RecordingStudioApi::Configuration.new)
    RecordingStudioApi.register_default_resource_actions!
  end

  def teardown
    RecordingStudioApi.instance_variable_set(:@configuration, @original_configuration)
  end

  def test_mismatch_names_the_path_and_the_types
    schema = {
      type: "object",
      properties: {
        sections: {
          type: "array",
          items: {
            type: "object",
            properties: {
              quotes: { type: "array", items: { type: "object", properties: { text: { type: "string" } } } }
            }
          }
        }
      }
    }
    payload = { "sections" => [{ "quotes" => "hello" }] }

    error = assert_raises(RecordingStudioApi::OutputSchemaCheck::Mismatch) do
      RecordingStudioApi::OutputSchemaCheck.call(payload, schema)
    end

    assert_equal "sections.0.quotes expected array, got string", error.message
  end

  def test_missing_required_value_names_the_path
    schema = {
      type: "object",
      properties: { limit: { type: "integer" } },
      required: ["limit"]
    }

    error = assert_raises(RecordingStudioApi::OutputSchemaCheck::Mismatch) do
      RecordingStudioApi::OutputSchemaCheck.call({}, schema)
    end

    assert_equal "limit expected integer, got missing", error.message
  end

  def test_assert_output_schema_uses_the_field_declaration
    RecordingStudioApi.register_recordable_type_api(
      "PressKit",
      serializer: ->(*) { {} },
      output_keys: {
        sections: {
          type: :array,
          items: {
            type: :object,
            properties: {
              quotes: { type: :array, items: { type: :object, properties: { text: { type: :string } } } }
            }
          }
        }
      }
    )
    body = {
      "id" => "kit",
      "type" => "PressKit",
      "root_id" => "root",
      "parent_id" => nil,
      "created_at" => "2026-01-01T00:00:00Z",
      "updated_at" => "2026-01-01T00:00:00Z",
      "sections" => [{ "quotes" => "hello" }]
    }

    error = assert_raises(Minitest::Assertion) do
      assert_output_schema("PressKit", :show, response: Struct.new(:body).new(JSON.generate(body)))
    end

    assert_equal "sections.0.quotes expected array, got string", error.message
    assert_output_schema(
      "PressKit",
      :show,
      response: Struct.new(:body).new(JSON.generate(body.merge("sections" => [{ "quotes" => [{ "text" => "Hello" }] }])))
    )
  end

  def test_details_schema_does_not_type_output
    RecordingStudioApi.configuration.raise_on_untyped_output_fields = true
    RecordingStudioApi.register_recordable_type_api(
      "Page",
      serializer: ->(*) { { title: "Page" } },
      output_keys: %i[title],
      openapi: { details_schema: { properties: { title: { type: "string" } } } }
    )

    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi::Services::DocumentationCatalog.recording_schema("Page")
    end

    assert_equal "Page title is an untyped output field", error.message
  end

  def test_lookup_and_docs_read_the_same_output_declaration
    RecordingStudioApi.register_recordable_type_api(
      "PressKit",
      serializer: ->(*) { {} },
      output_keys: {
        cover: { type: :object, nullable: true, properties: { url: { type: :string } } }
      }
    )

    catalog = RecordingStudioApi::Services::DocumentationCatalog.recording_schema("PressKit")
    looked_up = RecordingStudioApi.lookup(recordable_type: "PressKit", operation: :show).output_schema

    assert_equal catalog, looked_up
    assert_equal "object", looked_up.dig(:properties, :cover, :type)
    assert_equal "string", looked_up.dig(:properties, :cover, :properties, :url, :type)
  end
end
