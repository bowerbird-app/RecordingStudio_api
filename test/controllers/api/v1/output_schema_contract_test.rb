# frozen_string_literal: true

require_relative "../../../support/api_dummy_helpers"
require "recording_studio_api/test_helpers"

class ApiV1OutputSchemaContractTest < ActionDispatch::IntegrationTest
  include ApiDummyHelpers
  include RecordingStudioApi::TestHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    register_nested_folder_fields!
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: @user, role: :edit)
    @access_token = issue_oauth_access_token_for(access_recording: @access_recording, name: "Contract token")
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "show index create update and count match the declared output schema" do
    get "/recording_studio_api/api/v1/workspaces/#{@root_recording.id}", headers: authorization_headers
    assert_response :success
    assert_output_schema("Workspace", :show)

    get "/recording_studio_api/api/v1/workspaces", headers: authorization_headers
    assert_response :success
    assert_output_schema("Workspace", :index)

    get "/recording_studio_api/api/v1/workspaces", params: { count: "true" }, headers: authorization_headers
    assert_response :success
    assert_output_schema("Workspace", :index, count: true)

    post "/recording_studio_api/api/v1/workspaces", params: { name: "Contract workspace" }, headers: authorization_headers
    assert_response :created
    assert_output_schema("Workspace", :create)

    created_id = JSON.parse(response.body).fetch("id")
    patch "/recording_studio_api/api/v1/workspaces/#{created_id}", params: { name: "Renamed workspace" }, headers: authorization_headers
    assert_response :success
    assert_output_schema("Workspace", :update)

    post "/recording_studio_api/api/v1/folders", params: {
      name: "Kit",
      parent_id: @root_recording.id
    }, headers: authorization_headers
    assert_response :created
    folder_id = JSON.parse(response.body).fetch("id")
    assert_output_schema("Folder", :create)

    get "/recording_studio_api/api/v1/folders/#{folder_id}", headers: authorization_headers
    assert_response :success
    assert_output_schema("Folder", :show)
    body = JSON.parse(response.body)
    assert_equal "quotes", body.dig("sections", 0, "kind")
    assert_equal "Kit", body.dig("sections", 0, "quotes", 0, "text")

    get "/recording_studio_api/api/v1/folders", headers: authorization_headers
    assert_response :success
    assert_output_schema("Folder", :index)

    get "/recording_studio_api/api/v1/folders", params: { count: "true" }, headers: authorization_headers
    assert_response :success
    assert_output_schema("Folder", :index, count: true)

    patch "/recording_studio_api/api/v1/folders/#{folder_id}", params: { name: "Kit two" }, headers: authorization_headers
    assert_response :success
    assert_output_schema("Folder", :update)
  end

  private

  def register_nested_folder_fields!
    RecordingStudioApi.register_recordable_type_api(
      "Folder",
      fields: {
        embargo: {
          resolver: ->(_context) { { "ends_at" => nil } },
          include: true,
          type: :object,
          nullable: true,
          properties: { ends_at: { type: :string, format: "date-time", nullable: true } }
        },
        cover: {
          resolver: ->(context) { { "url" => "https://example.test/cover", "alt" => context.recordable.name } },
          include: true,
          type: :object,
          nullable: true,
          properties: { url: { type: :string }, alt: { type: :string } }
        },
        sections: {
          resolver: lambda { |context|
            [{
              "kind" => "quotes",
              "items" => [{ "body" => context.recordable.name }],
              "quotes" => [{ "text" => context.recordable.name, "attribution" => "Desk" }]
            }]
          },
          include: true,
          type: :array,
          items: {
            type: :object,
            properties: {
              kind: { type: :string },
              items: { type: :array, items: { type: :object, properties: { body: { type: :string } } } },
              quotes: {
                type: :array,
                items: {
                  type: :object,
                  properties: { text: { type: :string }, attribution: { type: :string } }
                }
              }
            }
          }
        }
      }
    )
  end

  def authorization_headers
    { "Authorization" => "Bearer #{@access_token}" }
  end
end
