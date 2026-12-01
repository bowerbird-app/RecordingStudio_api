# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../test_helper"
require_relative "../dummy/config/environment"

require "devise/test/integration_helpers"
require "rails/test_help"
require "securerandom"
require_relative "../support/api_dummy_helpers"

class AdminRootAccessPointChoiceTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ApiDummyHelpers

  TEST_PASSWORD = "AccessRequestPassword!2026"

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!

    @user = User.find_or_create_by!(email: "admin-root-access-choice@example.com") do |user|
      user.password = TEST_PASSWORD
      user.password_confirmation = TEST_PASSWORD
    end

    sign_in @user

    @workspace_root_recording, = create_access_recording_for(
      user: @user,
      workspace_name: "UI Workspace",
      role: :admin
    )
  end

  def create_admin_root_recording_for(user, name:)
    admin_root = AdminRoot.create!(name: name)
    recording = RecordingStudio::Recording.create!(recordable: admin_root)
    grant_or_bootstrap_access!(recording: recording, actor: user, role: :admin)
    recording
  end

  test "workspace new form does not ask for another workspace" do
    get "/recording_studio_api/api_clients/new", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, "Access point"
    assert_not_includes response.body, "Pick where this key can work."
    assert_select %(select[name="api_client[access_point_recording_id]"]), count: 1
  end

  test "an admin root creates an operations key and does not offer another place" do
    configure_dummy_operations_api!
    admin_recording = create_admin_root_recording_for(@user, name: "Ops admin")
    switch_to_root(admin_recording)

    get "/recording_studio_api/api_clients/new"

    assert_response :success
    assert_not_includes response.body, "Pick where this key can work."
    assert_select %(select[name="api_client[api_key]"]), count: 0
    assert_includes response.body, "Access point"
    assert_select %(select[name="api_client[access_point_recording_id]"] option[value="#{admin_recording.id}"]), count: 1
    assert_select %(select[name="api_client[access_point_recording_id]"] option[value="#{@workspace_root_recording.id}"]), count: 0

    post "/recording_studio_api/api_clients", params: {
      api_client: {
        root_recording_id: admin_recording.id,
        access_point_recording_id: admin_recording.id,
        role: "view",
        api_client_name: "Ops key",
        api_key: "public"
      }
    }

    assert_response :created
    client = RecordingStudioApi::ApiClient.find_by!(name: "Ops key")
    assert_equal "operations", client.api_key
    assert_equal admin_recording.id, client.access_recording.parent_recording_id

    post "/recording_studio_api/api_clients", params: {
      api_client: {
        access_point_recording_id: @workspace_root_recording.id,
        role: "view",
        api_client_name: "Should stay blocked"
      }
    }

    assert_response :forbidden
    assert_nil RecordingStudioApi::ApiClient.find_by(name: "Should stay blocked")
  end

  test "a non-admin cannot create a key in the admin root" do
    configure_dummy_operations_api!
    viewer = create_user(email: "view-admin-#{SecureRandom.hex(4)}@example.com")
    admin_recording = create_admin_root_recording_for(viewer, name: "Viewed admin")
    RecordingStudio::Access.where(actor: viewer).update_all(role: "view")
    sign_in viewer
    switch_to_root(admin_recording)

    get "/recording_studio_api/api_clients"
    assert_response :success
    assert_select %(a[href*="/recording_studio_api/api_clients/new"]), count: 0

    get "/recording_studio_api/api_clients/new"
    assert_response :forbidden

    assert_no_difference -> { RecordingStudioApi::ApiClient.count } do
      post "/recording_studio_api/api_clients", params: {
        api_client: {
          access_point_recording_id: admin_recording.id,
          role: "view",
          api_client_name: "Should not exist",
          api_key: "operations"
        }
      }
    end
    assert_response :forbidden
  end

  test "posting an operations api choice from a workspace still creates a public key" do
    configure_dummy_operations_api!

    get "/recording_studio_api/api_clients/new", params: { api_key: "operations" }

    assert_response :success
    assert_select %(select[name="api_client[api_key]"]), count: 0

    post "/recording_studio_api/api_clients", params: {
      api_client: {
        root_recording_id: @workspace_root_recording.id,
        access_point_recording_id: @workspace_root_recording.id,
        role: "view",
        api_client_name: "Still public",
        api_key: "operations"
      }
    }

    assert_response :created
    assert_equal "public", RecordingStudioApi::ApiClient.find_by!(name: "Still public").api_key
  end

  private

  def switch_to_root(root_recording)
    patch recording_studio_root_switchable.root_switch_path(scope: "all_roots"), params: {
      root_switch: {
        root_recording_id: root_recording.id,
        return_to: "/"
      }
    }
    assert_response :redirect
  end
end
