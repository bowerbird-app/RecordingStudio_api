# frozen_string_literal: true

require_relative "../support/api_dummy_helpers"

class NamedApiIsolationTest < ActionDispatch::IntegrationTest
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    RecordingStudioApi.configuration.api(:operations) { |api| api.default_access = :read_only }
    RecordingStudioApi.configuration.api(:operations).root_type = "AdminRoot"
    RecordingStudioApi.configuration.recordable_registry.instance_variable_get(:@registrations).delete("Workspace")
    RecordingStudioApi.register_recordable_type_api(
      "Workspace",
      serializer: ->(_workspace, **) { { audience: "public" } },
      output_keys: %i[audience],
      relationships: {
        public_folders: { source: :children, child_type: "Folder", many: true,
                          serializer: ->(recordable, **) { { name: recordable.name } }, output_keys: %i[name], limit: 20,
                          endpoints: %i[index] }
      }
    )
    RecordingStudioApi.register_recordable_type_api(
      "AdminRoot",
      api: :operations,
      serializer: ->(_admin_root, **) { { audience: "operations" } },
      output_keys: %i[audience],
      relationships: {
        sections: { source: :children, child_type: "AdminSection", many: true,
                    serializer: ->(recordable, **) { { name: recordable.name } }, output_keys: %i[name], limit: 20,
                    endpoints: %i[index show] }
      }
    )
    RecordingStudioApi.register_default_resource_actions!
    RecordingStudioApi.register_recordable_type_api(
      "AdminSection",
      api: :operations,
      serializer: ->(recordable, **) { { name: recordable.name } },
      output_keys: %i[name],
      operations: %i[index show]
    )

    user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: user)
    @public_token = issue_oauth_access_token_for(access_recording: @access_recording)
    @operations_token, @operations_root = issue_api_token_for(
      access_recording: @access_recording,
      api: :operations,
      name: "Operations client"
    )
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "named api rejects public tokens and exposes only its registered resources" do
    get operations_root_path, headers: bearer_headers(@public_token)
    assert_response :unauthorized

    get operations_root_path, headers: bearer_headers(@operations_token)
    assert_response :success
    assert_equal %w[admin_roots admin_sections], JSON.parse(response.body).fetch("resources").map { |resource| resource.fetch("name") }.sort
  end

  test "named api uses its own serializer and read only operation defaults" do
    get "#{operations_root_path}/admin_roots", headers: bearer_headers(@operations_token)

    assert_response :success
    records = JSON.parse(response.body).fetch("records")
    assert_not_empty records
    assert_equal "operations", records.first.fetch("audience")

    post "#{operations_root_path}/admin_roots",
         params: { name: "Blocked write" },
         headers: bearer_headers(@operations_token)

    assert_response :unprocessable_content
    assert_equal 0, AdminRoot.where(name: "Blocked write").count
  end

  test "named api shows a direct configured child relationship record" do
    section_recording = create_admin_section_recording(root_recording: @operations_root, name: "Operations child")

    get "#{operations_root_path}/admin_roots/#{@operations_root.id}/sections/#{section_recording.id}",
        headers: bearer_headers(@operations_token)

    assert_response :success
    payload = JSON.parse(response.body)
    assert_equal section_recording.id, payload.fetch("id")
    assert_equal "AdminSection", payload.fetch("type")
    refute payload.key?("data")
  end

  test "named api nested routes use only the named relationship registry" do
    section_recording = create_admin_section_recording(root_recording: @operations_root, name: "Operations child")
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Public child"),
      parent_recording: @root_recording
    )

    get "#{operations_root_path}/admin_roots/#{@operations_root.id}/sections", headers: bearer_headers(@operations_token)
    assert_response :success
    assert_equal([section_recording.id], JSON.parse(response.body).fetch("records").map { |record| record.fetch("id") })

    get "#{operations_root_path}/admin_roots/#{@operations_root.id}/public_folders", headers: bearer_headers(@operations_token)
    assert_response :unprocessable_entity

    get "/recording_studio_api/api/v1/workspaces/#{@root_recording.id}/public_folders", headers: bearer_headers(@public_token)
    assert_response :success
    assert_equal([folder_recording.id], JSON.parse(response.body).fetch("records").map { |record| record.fetch("id") })

    get "/recording_studio_api/api/v1/workspaces/#{@root_recording.id}/sections", headers: bearer_headers(@public_token)
    assert_response :unprocessable_entity
  end

  private

  def operations_root_path
    "/recording_studio_api/apis/operations/v1"
  end

  def bearer_headers(token)
    { "Authorization" => "Bearer #{token}" }
  end
end