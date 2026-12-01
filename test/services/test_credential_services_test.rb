# frozen_string_literal: true

require_relative "../support/api_dummy_helpers"

class TestCredentialServicesTest < ActiveSupport::TestCase
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: @user, role: :admin)
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "issues a scoped public test credential with the requested role" do
    result = issue_test_credential(role: :view)

    assert result.success?, result.error
    assert_equal "public", result.value.fetch(:api_client).api_key
    assert_equal "view", result.value.fetch(:role)
    assert_equal "view", result.value.fetch(:access_recording).recordable.role
    assert_match(/\Arsapi_at_/, result.value.fetch(:access_token))
    assert_equal result.value.fetch(:credential), result.value.fetch(:access_token_record).credential
    assert_equal @root_recording, result.value.fetch(:scope_recording)
  end

  test "issues an operations credential for an admin root and rejects it on the public api" do
    configure_dummy_operations_api!
    _admin_root, admin_root = create_admin_root_recording(name: "Credential admin")
    grant_or_bootstrap_access!(recording: admin_root, actor: @user, role: :admin)

    result = RecordingStudioApi::Services::IssueTestCredential.call(
      actor: @user,
      access_point_recording: admin_root,
      role: :edit,
      name: "Operations test credential"
    )

    assert result.success?, result.error
    assert_equal "operations", result.value.fetch(:api)
    assert_equal "operations", result.value.fetch(:api_client).api_key

    authentication = RecordingStudioApi::Services::AuthenticateOauthAccessToken.call(
      authorization_header: "Bearer #{result.value.fetch(:access_token)}",
      api: :operations
    )
    assert authentication.success?, authentication.error

    public_authentication = RecordingStudioApi::Services::AuthenticateOauthAccessToken.call(
      authorization_header: "Bearer #{result.value.fetch(:access_token)}",
      api: :public
    )
    assert public_authentication.failure?
  end

  test "rejects invalid roles without creating credentials" do
    assert_no_difference -> { RecordingStudioApi::ApiCredential.count } do
      result = issue_test_credential(role: :owner)

      assert result.failure?
      assert_equal "Access role is invalid", result.error
    end
  end

  test "rejects an actor without RecordingStudioAccessible access to the scope" do
    outsider = create_user(email: "test-credential-outsider@example.com")

    assert_no_difference -> { RecordingStudioApi::ApiClient.count } do
      result = RecordingStudioApi::Services::IssueTestCredential.call(
        actor: outsider,
        access_point_recording: @root_recording,
        role: :view,
        name: "Unauthorized test credential"
      )

      assert result.failure?
      assert_equal "Not authorized to manage access", result.error
    end
  end

  test "rejects a role stronger than the actor can assign" do
    RecordingStudio::Access.where(id: @access_recording.recordable_id).update_all(role: "edit")
    RecordingStudioApi.configuration.access_management_edit_role = :edit

    assert_no_difference -> { RecordingStudioApi::ApiClient.count } do
      result = issue_test_credential(role: :admin)

      assert result.failure?
      assert_equal "Requested API access role exceeds the manager's access", result.error
    end
  end

  test "a view role on the admin root cannot issue an operations credential" do
    configure_dummy_operations_api!
    owner = create_user(email: "test-credential-owner@example.com")
    viewer = create_user(email: "test-credential-viewer@example.com")
    _admin_root, admin_root_recording = create_admin_root_recording(name: "Test credential admin")
    grant_or_bootstrap_access!(recording: admin_root_recording, actor: owner, role: :admin)
    grant_or_bootstrap_access!(recording: admin_root_recording, actor: viewer, role: :view)

    assert_no_difference -> { RecordingStudioApi::ApiClient.count } do
      result = RecordingStudioApi::Services::IssueTestCredential.call(
        actor: viewer,
        access_point_recording: admin_root_recording,
        role: :view,
        name: "Unauthorized operations test credential"
      )

      assert result.failure?
      assert_equal "Not authorized to manage access", result.error
    end
  end

  test "revokes only a matching credential and access token pair" do
    first = issue_test_credential.value
    second = issue_test_credential.value

    mismatch = RecordingStudioApi::Services::RevokeTestCredential.call(
      api: :public,
      credential_id: first.fetch(:credential).id,
      access_token_id: second.fetch(:access_token_record).id
    )

    assert mismatch.failure?
    assert_nil first.fetch(:credential).reload.revoked_at
    assert_nil second.fetch(:access_token_record).reload.revoked_at

    result = RecordingStudioApi::Services::RevokeTestCredential.call(
      api: :public,
      credential_id: first.fetch(:credential).id,
      access_token_id: first.fetch(:access_token_record).id
    )

    assert result.success?, result.error
    assert_not_nil first.fetch(:credential).reload.revoked_at
    assert_not_nil first.fetch(:access_token_record).reload.revoked_at
  end

  test "does not revoke a credential through another api" do
    configure_dummy_operations_api!
    _admin_root, admin_root = create_admin_root_recording(name: "Revoke admin")
    grant_or_bootstrap_access!(recording: admin_root, actor: @user, role: :admin)
    issued = RecordingStudioApi::Services::IssueTestCredential.call(
      actor: @user,
      access_point_recording: admin_root,
      role: :edit,
      name: "Operations revoke credential"
    )
    assert issued.success?, issued.error
    payload = issued.value

    result = RecordingStudioApi::Services::RevokeTestCredential.call(
      api: :public,
      credential_id: payload.fetch(:credential).id,
      access_token_id: payload.fetch(:access_token_record).id
    )

    assert result.failure?
    assert_nil payload.fetch(:credential).reload.revoked_at
    assert_nil payload.fetch(:access_token_record).reload.revoked_at
  end

  private

  def issue_test_credential(role: :edit)
    RecordingStudioApi::Services::IssueTestCredential.call(
      actor: @user,
      access_point_recording: @root_recording,
      role: role,
      name: "Generated test credential"
    )
  end
end