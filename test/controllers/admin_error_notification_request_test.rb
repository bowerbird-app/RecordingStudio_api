# frozen_string_literal: true

require_relative "../support/api_dummy_helpers"

class AdminErrorNotificationRequestTest < ActionDispatch::IntegrationTest
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    RecordingStudioApi::Notifications.register!
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: @user, role: :edit)
    @access_token = issue_oauth_access_token_for(access_recording: @access_recording, name: "Notify token")
    @calls = []
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "notifies admins of a 5xx even when request logging is off" do
    RecordingStudioApi.configuration.api_request_logging_enabled = false

    with_forced_server_error_response do
      capture_notify_admin do
        get "/recording_studio_api/api/v1/pages", headers: authorization_headers
      end
    end

    assert_response :internal_server_error
    assert_equal 1, @calls.length
    assert_equal :api_server_error, @calls.first.fetch(:notification_type)
    assert_equal "500", @calls.first.fetch(:params).fetch(:status)
    assert_equal 500, @calls.first.fetch(:metadata).fetch(:status_code)
    assert_nil @calls.first.fetch(:metadata)[:error_class]
  end

  test "notifies admins of an unhandled exception with status 500" do
    RecordingStudioApi.configuration.api_request_logging_enabled = false
    register_raising_endpoint!

    capture_notify_admin do
      get "/recording_studio_api/api/v1/forced_exception", headers: authorization_headers
    rescue RuntimeError
      nil
    end

    assert_equal 1, @calls.length
    assert_equal "RuntimeError", @calls.first.fetch(:metadata).fetch(:error_class)
    assert_equal "500", @calls.first.fetch(:params).fetch(:status)
    assert_equal 500, @calls.first.fetch(:metadata).fetch(:status_code)
  end

  test "does not notify admins of a handled 401 authentication error" do
    capture_notify_admin do
      get "/recording_studio_api/api/v1/pages", headers: { "Authorization" => "Bearer invalid-token" }
    end

    assert_response :unauthorized
    assert_empty @calls
  end

  test "does not notify admins of a handled 403 authorization error" do
    view_root, view_access = create_access_recording_for(user: create_user, role: :view)
    view_folder = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "View only"),
      parent_recording: view_root
    )
    view_headers = {
      "Authorization" => "Bearer #{issue_oauth_access_token_for(access_recording: view_access, name: 'View notify')}"
    }

    capture_notify_admin do
      patch "/recording_studio_api/api/v1/folders/#{view_folder.id}",
            params: { name: "Blocked" },
            headers: view_headers,
            as: :json
    end

    assert_response :forbidden
    assert_empty @calls
  end

  test "does not notify admins of a handled 404 not found error" do
    capture_notify_admin do
      get "/recording_studio_api/api/v1/pages/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
          headers: authorization_headers
    end

    assert_response :not_found
    assert_empty @calls
  end

  test "does not notify admins of a handled 422 input error" do
    capture_notify_admin do
      get "/recording_studio_api/api/v1/pages", params: { order: "sideways" }, headers: authorization_headers
    end

    assert_response :unprocessable_entity
    assert_empty @calls
  end

  test "does not notify admins of the emergency API switch 503" do
    RecordingStudioApi::ApiSetting.find_or_create_by!(key: "api").update!(api_access_enabled: false)

    capture_notify_admin do
      get "/recording_studio_api/api/v1/pages", headers: authorization_headers
    end

    assert_response :service_unavailable
    assert_empty @calls
  end

  test "keeps the API response when notify_admin raises" do
    RecordingStudioNotifications.stub(:notify_admin, ->(**) { raise "notify failed" }) do
      get "/recording_studio_api/api/v1/pages", headers: authorization_headers
    end

    assert_response :success
  end

  test "keeps the request logging writer hook" do
    RecordingStudioApi.configuration.api_request_logging_enabled = true
    logged_payloads = []
    RecordingStudioApi::Concerns::RequestLogging.writer = lambda do |payload|
      logged_payloads << payload
    end

    get "/recording_studio_api/api/v1/pages", headers: authorization_headers

    assert_response :success
    assert_equal 1, logged_payloads.length
  ensure
    RecordingStudioApi::Concerns::RequestLogging.writer = nil
  end

  private

  def authorization_headers
    { "Authorization" => "Bearer #{@access_token}" }
  end

  def capture_notify_admin(&)
    RecordingStudioNotifications.stub(:notify_admin, lambda { |**kwargs|
      @calls << kwargs
    }, &)
  end

  def with_forced_server_error_response
    controller_class = RecordingStudioApi::Api::V1::ResourcesController
    controller_class.class_eval do
      alias_method :index_without_forced_server_error, :index
      def index
        render json: { error: "forced_server_error" }, status: :internal_server_error
      end
    end
    yield
  ensure
    controller_class.class_eval do
      alias_method :index, :index_without_forced_server_error
      remove_method :index_without_forced_server_error
    end
  end

  def register_raising_endpoint!
    RecordingStudioApi.register_endpoint(
      :forced_exception,
      http_verb: :get,
      path: "forced_exception",
      handler: ->(_context) { raise "forced exception" }
    )
  end
end
