# frozen_string_literal: true

require_relative "support/api_dummy_helpers"

class DiagnosticsApiTest < ActiveSupport::TestCase
  include ApiDummyHelpers

  SECRET_FIELDS = %w[request_params remote_ip user_agent error_message token secret oauth_client_secret].freeze

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    configure_dummy_operations_api!
    RecordingStudioApi::Diagnostics::Api.register!
    RecordingStudioApi::ApiRequestLog.delete_all
    RecordingStudioApi::Admin::Queries::AdminApiCredentialsQuery.clear_cache!

    @viewer = create_user
    _admin_root, @admin_recording = create_admin_root_recording(name: "Admin")
    create_access_recording(parent_recording: @admin_recording, user: @viewer, role: :view)
    @outsider = create_user
    _foreign_root, @foreign_recording = create_admin_root_recording(name: "Foreign admin #{SecureRandom.hex(4)}")
    create_access_recording(parent_recording: @foreign_recording, user: @outsider, role: :admin)
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "registers diagnostic endpoints only on operations" do
    RecordingStudioApi::Diagnostics::Api::ENDPOINTS.each do |endpoint|
      operations = RecordingStudioApi.registered_endpoint(endpoint.fetch(:name), api: :operations)
      assert operations, endpoint.fetch(:name)
      assert_equal :get, operations.http_verb
      assert_equal endpoint.fetch(:path), operations.path
      assert_equal :view, operations.required_role
      assert_equal true, operations.sensitive
      assert operations.input_contract
      assert operations.openapi[:parameters].present?
      assert_nil RecordingStudioApi.registered_endpoint(endpoint.fetch(:name), api: :public)
    end
  end

  test "register is a no-op when operations is not configured" do
    reset_recording_studio_api_configuration!
    refute_includes RecordingStudioApi.configuration.api_names, "operations"
    assert_nil RecordingStudioApi::Diagnostics::Api.register!
    assert_nil RecordingStudioApi.registered_endpoint("api_diagnostics.failing_endpoints", api: :public)
  end

  test "register is idempotent" do
    assert RecordingStudioApi::Diagnostics::Api.register!
    endpoint = RecordingStudioApi.registered_endpoint("api_diagnostics.latency", api: :operations)
    assert_equal RecordingStudioApi::Diagnostics::Latency, endpoint.handler
  end

  test "foreign root is not found and missing view is forbidden" do
    seed_logs!

    error = assert_raises(RecordingStudioApi::NotFoundError) do
      RecordingStudioApi::Diagnostics::FailingEndpoints.call(context_for(@outsider, @foreign_recording))
    end
    assert_equal "Root was not found", error.message

    denied = create_user
    error = assert_raises(RecordingStudioApi::AuthorizationError) do
      RecordingStudioApi::Diagnostics::Errors.call(context_for(denied, @admin_recording))
    end
    assert_match(/not authorized/i, error.message)
  end

  test "authorized admin reads failing endpoints errors latency recent requests and credentials" do
    seed_logs!
    credential = seed_credential!

    failures = RecordingStudioApi::Diagnostics::FailingEndpoints.call(authorized_context)
    failure = failures.fetch(:endpoints).find { |row| row[:request_path] == "/pages/:id" }
    assert_equal "GET", failure.fetch(:request_method)
    assert_equal 2, failure.fetch(:failure_count)
    assert_equal 500, failure.fetch(:dominant_status_code)

    errors = RecordingStudioApi::Diagnostics::Errors.call(authorized_context)
    error_row = errors.fetch(:errors).find { |row| row[:error_class] == "RecordingStudioApi::Error" }
    assert_equal 2, error_row.fetch(:count)
    assert_equal 500, error_row.fetch(:dominant_status_code)
    assert error_row.fetch(:last_seen_at).present?

    latency = RecordingStudioApi::Diagnostics::Latency.call(authorized_context)
    latency_row = latency.fetch(:endpoints).find { |row| row[:request_path] == "/pages/:id" }
    assert_equal 3, latency_row.fetch(:request_count)
    assert_equal 40, latency_row.fetch(:average_duration_ms)
    assert_equal 20, latency_row.fetch(:p50_duration_ms)
    assert_equal 90, latency_row.fetch(:p95_duration_ms)
    assert_equal 90, latency_row.fetch(:max_duration_ms)
    assert_equal 2, latency_row.fetch(:server_error_count)

    recent = RecordingStudioApi::Diagnostics::RecentRequests.call(
      authorized_context(status_code: 500, error_class: "RecordingStudioApi::Error", limit: 10)
    )
    assert_equal 2, recent.fetch(:requests).size
    recent.fetch(:requests).each do |row|
      SECRET_FIELDS.each { |field| refute row.key?(field.to_sym), field }
      assert_equal "/pages/:id", row.fetch(:request_path)
      assert_equal 500, row.fetch(:status_code)
    end

    credentials = RecordingStudioApi::Diagnostics::Credentials.call(authorized_context)
    row = credentials.fetch(:credentials).find { |entry| entry[:id] == credential.id }
    assert_equal "public", row.fetch(:api_name)
    assert_equal "Active", row.fetch(:status)
    SECRET_FIELDS.each { |field| refute row.key?(field.to_sym), field }
    refute row.key?(:api_key)
    refute row.key?(:oauth_client_id)
    refute row.key?(:token_digest)
  end

  test "recent requests honor filters and cap the limit" do
    seed_logs!
    create_log(
      request_path: "/folders",
      status_code: 429,
      duration_ms: 5,
      rate_limited: true,
      request_method: "POST",
      route_name: "folders",
      error_class: nil
    )

    filtered = RecordingStudioApi::Diagnostics::RecentRequests.call(
      authorized_context(rate_limited: true, request_method: "POST", route_name: "folders", status_class: 4)
    )
    assert_equal 1, filtered.fetch(:requests).size
    assert_equal true, filtered.fetch(:requests).first.fetch(:rate_limited)

    101.times do |index|
      create_log(request_path: "/pages/#{index}", status_code: 200, duration_ms: 8, request_id: "cap-#{index}")
    end
    capped = RecordingStudioApi::Diagnostics::RecentRequests.call(authorized_context(limit: 250))
    assert_equal 100, capped.fetch(:requests).size
  end

  test "api filter inspects operations traffic separately from public" do
    seed_logs!
    create_log(
      api_key: "operations",
      request_path: "/admin_roots",
      status_code: 503,
      duration_ms: 12,
      error_class: "RecordingStudioApi::Error"
    )

    public_failures = RecordingStudioApi::Diagnostics::FailingEndpoints.call(authorized_context)
    refute(public_failures.fetch(:endpoints).any? { |row| row[:request_path] == "/admin_roots" })

    operations_failures = RecordingStudioApi::Diagnostics::FailingEndpoints.call(authorized_context(api: "operations"))
    assert(operations_failures.fetch(:endpoints).any? { |row| row[:request_path] == "/admin_roots" })
  end

  private

  def authorized_context(**params)
    context_for(@viewer, @admin_recording, **params)
  end

  def context_for(actor, root_recording, **params)
    grant = Struct.new(:actor).new(actor)
    RecordingStudioApi::RegisteredEndpointContext.new(
      api_client: nil,
      credential: nil,
      access_recording: root_recording,
      access_grant: grant,
      root_recording: root_recording,
      params: params
    )
  end

  def seed_logs!
    create_log(request_path: "/recording_studio_api/api/v1/pages/#{SecureRandom.uuid}", status_code: 200, duration_ms: 10)
    create_log(request_path: "/recording_studio_api/api/v1/pages/#{SecureRandom.uuid}", status_code: 500, duration_ms: 20, error_class: "RecordingStudioApi::Error")
    create_log(request_path: "/recording_studio_api/api/v1/pages/#{SecureRandom.uuid}", status_code: 500, duration_ms: 90, error_class: "RecordingStudioApi::Error")
  end

  def create_log(request_path:, status_code:, duration_ms:, api_key: "public", error_class: nil, rate_limited: false,
                 request_method: "GET", route_name: "pages", request_id: SecureRandom.uuid)
    RecordingStudioApi::ApiRequestLog.create!(
      occurred_at: Time.current,
      request_id: request_id,
      request_method: request_method,
      request_path: request_path,
      route_name: route_name,
      status_code: status_code,
      duration_ms: duration_ms,
      api_key: api_key,
      rate_limited: rate_limited,
      error_class: error_class,
      error_message: "secret boom",
      remote_ip: "203.0.113.9",
      user_agent: "SecretAgent",
      request_params: { "token" => "nope" }
    )
  end

  def seed_credential!
    root, _access_recording = create_access_recording_for(user: @viewer)
    provisioned = RecordingStudioApi::Services::ProvisionApiClient.call(
      access_point_recording: root,
      manager_actor: @viewer,
      role: :admin,
      name: "Diagnostics key #{SecureRandom.hex(4)}"
    )
    raise provisioned.error unless provisioned.success?

    provisioned.value.fetch(:credential)
  end
end
