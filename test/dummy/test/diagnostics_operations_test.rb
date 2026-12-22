# frozen_string_literal: true

require "test_helper"

class DiagnosticsOperationsTest < ActionDispatch::IntegrationTest
  PASSWORD = "DiagnosticsPassword!2026"

  setup do
    @actor = create_user("diagnostics-admin-#{SecureRandom.hex(4)}@example.com")
    @outsider = create_user("diagnostics-outsider-#{SecureRandom.hex(4)}@example.com")
    @admin_root = AdminRoot.find_or_create_by!(name: "Admin")
    @admin_recording = RecordingStudio.create_root_recording!(@admin_root, actor: @actor)
    grant_admin!(@actor, @admin_recording)
    @authorized_token = issue_operations_token(manager: @actor, access_point: @admin_recording)
    @unauthorized_token = issue_foreign_operations_token
    @public_token = issue_public_token
    seed_log!
  end

  test "authorized operations token reads diagnostic endpoints" do
    %w[
      diagnostics/failing_endpoints
      diagnostics/errors
      diagnostics/latency
      diagnostics/recent_requests
      diagnostics/credentials
    ].each do |path|
      get "#{operations_root}/#{path}", headers: bearer(@authorized_token)
      assert_response :success, path
    end

    get "#{operations_root}/diagnostics/recent_requests",
        params: { error_class: "RecordingStudioApi::Error" },
        headers: bearer(@authorized_token)
    payload = JSON.parse(response.body)
    request_row = payload.fetch("requests").find { |row| row["error_class"] == "RecordingStudioApi::Error" }
    refute_nil request_row
    %w[request_params remote_ip user_agent error_message].each do |field|
      refute request_row.key?(field), field
    end
    assert_equal "/pages/:id", request_row.fetch("request_path")

    get "#{operations_root}/diagnostics/credentials", headers: bearer(@authorized_token)
    credential_row = JSON.parse(response.body).fetch("credentials").first
    refute_nil credential_row
    %w[token secret oauth_client_secret oauth_client_id api_key token_digest].each do |field|
      refute credential_row.key?(field), field
    end
  end

  test "foreign operations token is not found and public token is unauthorized" do
    get "#{operations_root}/diagnostics/failing_endpoints", headers: bearer(@unauthorized_token)
    assert_response :not_found

    get "#{operations_root}/diagnostics/failing_endpoints", headers: bearer(@public_token)
    assert_response :unauthorized

    get "/recording_studio_api/api/v1/diagnostics/failing_endpoints", headers: bearer(@public_token)
    assert_response :not_found
  end

  test "operations token is rejected after the owner loses view" do
    viewer = create_user("diagnostics-noview-#{SecureRandom.hex(4)}@example.com")
    grant_admin!(viewer, @admin_recording)
    token = issue_operations_token(manager: viewer, access_point: @admin_recording)

    get "#{operations_root}/diagnostics/errors", headers: bearer(token)
    assert_response :success

    revoke_access!(viewer, @admin_recording)

    get "#{operations_root}/diagnostics/errors", headers: bearer(token)
    assert_response :unauthorized
  end

  private

  def operations_root
    "/recording_studio_api/apis/operations/v1"
  end

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end

  def create_user(email)
    User.create!(email: email, password: PASSWORD, password_confirmation: PASSWORD)
  end

  def grant_admin!(actor, recording)
    grant_role!(actor, recording, :admin)
  end

  def grant_role!(actor, recording, role)
    Current.actor = actor
    existing = RecordingStudioAccessible.access_recordings_for_actor(recording: recording, actor: actor).first
    return existing if existing.present?

    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: actor
    )
    return result.value if result.respond_to?(:success?) && result.success?

    bootstrap = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
    return bootstrap.value if bootstrap.respond_to?(:success?) && bootstrap.success?

    manager = User.find_by(email: "admin@admin.com")
    raise result.error if manager.blank?

    Current.actor = manager
    granted = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: manager
    )
    raise granted.error unless granted.respond_to?(:success?) && granted.success?

    granted.value
  end

  def revoke_access!(actor, recording)
    access = RecordingStudioAccessible.access_recordings_for_actor(recording: recording, actor: actor).first
    raise "missing access for #{actor.email}" if access.nil?

    revoked = RecordingStudioAccessible::Services::RevokeRecordingAccess.call(
      recording: recording,
      access_recording: access,
      manager_actor: @actor,
      allow_last_admin_removal: true
    )
    raise revoked.error unless revoked.success?
  end

  def issue_operations_token(manager:, access_point:)
    issued = RecordingStudioApi::Services::IssueTestCredential.call(
      actor: manager,
      access_point_recording: access_point,
      role: :view,
      name: "Diagnostics operations #{SecureRandom.hex(4)}"
    )
    raise issued.error unless issued.success?

    issued.value.fetch(:access_token)
  end

  def issue_foreign_operations_token
    admin_root = AdminRoot.create!(name: "Outsider admin #{SecureRandom.hex(4)}")
    recording = RecordingStudio.create_root_recording!(admin_root, actor: @outsider)
    grant_admin!(@outsider, recording)
    issue_operations_token(manager: @outsider, access_point: recording)
  end

  def issue_public_token
    workspace = Workspace.create!(name: "Public diagnostics #{SecureRandom.hex(4)}")
    root = RecordingStudio::Recording.create!(recordable: workspace)
    grant_admin!(@outsider, root)
    issued = RecordingStudioApi::Services::IssueTestCredential.call(
      actor: @outsider,
      access_point_recording: root,
      role: :view,
      name: "Public diagnostics #{SecureRandom.hex(4)}"
    )
    raise issued.error unless issued.success?

    issued.value.fetch(:access_token)
  end

  def seed_log!
    RecordingStudioApi::ApiRequestLog.create!(
      occurred_at: Time.current,
      request_id: SecureRandom.uuid,
      request_method: "GET",
      request_path: "/recording_studio_api/api/v1/pages/#{SecureRandom.uuid}",
      route_name: "pages",
      status_code: 500,
      duration_ms: 33,
      api_key: "public",
      rate_limited: false,
      error_class: "RecordingStudioApi::Error",
      error_message: "hidden",
      remote_ip: "203.0.113.10",
      user_agent: "HiddenAgent",
      request_params: { "secret" => "nope" }
    )
  end
end
