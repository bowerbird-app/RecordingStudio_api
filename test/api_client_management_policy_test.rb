# frozen_string_literal: true

require_relative "support/api_dummy_helpers"

class ApiClientManagementPolicyTest < ActiveSupport::TestCase
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    configure_dummy_operations_api!
    RecordingStudio.enable_capability(:accessible, on: "AdminSection")
    RecordingStudio.enable_capability(:api_access_point, on: "AdminSection")
    RecordingStudioApi.register_recordable_type_api("AdminSection", api: :operations)

    @owner = create_user(email: "api-policy-owner@example.com")
    @delegated_manager = create_user(email: "api-policy-delegated@example.com")
    _admin_root, @admin_root_recording = create_admin_root_recording(name: "API policy admin")
    with_access_creation_context do
      access = RecordingStudio::Access.create!(actor: @owner, role: :admin)
      RecordingStudio::Recording.create!(recordable: access, parent_recording: @admin_root_recording)
    end

    @admin_section_recording = RecordingStudio::Recording.create!(
      recordable: AdminSection.create!(key: "api_policy", name: "API policy"),
      parent_recording: @admin_root_recording
    )
    grant_access(@admin_section_recording, actor: @delegated_manager, role: :admin, manager_actor: @owner)

    @admin_api_recording = RecordingStudioApi::Admin::ApiAuthorization.provision!(
      api: :operations,
      root_recording: @admin_root_recording,
      actor: @owner
    )
    provision = RecordingStudioApi::Services::ProvisionApiClient.call(
      access_point_recording: @admin_section_recording,
      manager_actor: @owner,
      role: :admin,
      name: "Protected operations client"
    )
    assert provision.success?, provision.error
    @api_client = provision.value.fetch(:api_client)
    @credential = provision.value.fetch(:credential)
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "manage follows the role on the access point" do
    manager_policy = RecordingStudioApi::ApiClientManagementPolicy.new(actor: @delegated_manager)

    assert manager_policy.view?(@api_client)
    assert manager_policy.manage?(@api_client)

    viewer = create_user(email: "api-policy-viewer@example.com")
    grant_access(@admin_section_recording, actor: viewer, role: :view, manager_actor: @owner)
    viewer_policy = RecordingStudioApi::ApiClientManagementPolicy.new(actor: viewer)

    assert viewer_policy.view?(@api_client)
    refute viewer_policy.manage?(@api_client)
  end

  test "direct credential rotation follows the access point role" do
    viewer = create_user(email: "api-policy-rotator@example.com")
    grant_access(@admin_section_recording, actor: viewer, role: :view, manager_actor: @owner)
    denied = RecordingStudioApi::Services::RotateApiCredential.call(api_client: @api_client, actor: viewer)

    assert denied.failure?
    assert_equal "Actor is not authorized to manage this API client", denied.error
    assert_nil @credential.reload.revoked_at

    rotated = RecordingStudioApi::Services::RotateApiCredential.call(api_client: @api_client, actor: @delegated_manager)

    assert rotated.success?, rotated.error
    assert_not_nil @credential.reload.revoked_at
  end

  private

  def grant_access(recording, actor:, role:, manager_actor:)
    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: manager_actor
    )
    assert result.success?, result.error
    result.value
  end
end