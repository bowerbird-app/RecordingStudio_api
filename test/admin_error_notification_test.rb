# frozen_string_literal: true

require_relative "support/api_dummy_helpers"

class AdminErrorNotificationTest < ActiveSupport::TestCase
  include ApiDummyHelpers
  include ActiveSupport::Testing::TimeHelpers

  setup do
    reset_recording_studio_api_configuration!
    RecordingStudioApi::Notifications.register!
    @calls = []
  end

  test "registers api_server_error for admin recipients on a root" do
    type = RecordingStudioNotifications.notification_types[:api_server_error]

    assert_equal :admin, type.audience
    assert_equal :root, type.scope
    assert_equal "recording_studio_api.notifications.api_server_error.title", type.title_key
    assert_equal %i[api method path status], type.params
    assert_equal "API request failed", I18n.t(type.title_key)
  end

  test "loaded notifications older than 0.32.0 raises" do
    version = RecordingStudioNotifications.send(:remove_const, :VERSION)
    RecordingStudioNotifications.const_set(:VERSION, "0.31.0")

    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi::Notifications.ensure_supported_version!
    end

    assert_match(/0\.32\.0 or newer is required/, error.message)
    assert_match(/loaded 0\.31\.0/, error.message)
  ensure
    RecordingStudioNotifications.send(:remove_const, :VERSION) if RecordingStudioNotifications.const_defined?(:VERSION, false)
    RecordingStudioNotifications.const_set(:VERSION, version)
  end

  test "dispatches notify_admin for a 5xx response" do
    capture_notify_admin do
      notify(status_code: 500)
    end

    payload = @calls.fetch(0)
    assert_equal :api_server_error, payload.fetch(:notification_type)
    assert_equal "GET", payload.fetch(:params).fetch(:method)
    assert_equal "/pages/:id", payload.fetch(:params).fetch(:path)
    assert_equal "500", payload.fetch(:params).fetch(:status)
    refute payload.key?(:deliver_later)
    refute_includes payload.fetch(:params).values.join, "Bearer"
    refute_includes payload.fetch(:metadata).to_s, "Authorization"
  end

  test "dispatches notify_admin when an exception class is present" do
    capture_notify_admin do
      notify(status_code: 200, error_class: "RuntimeError")
    end

    assert_equal 1, @calls.length
    assert_equal "RuntimeError", @calls.first.fetch(:metadata).fetch(:error_class)
  end

  test "does not dispatch for a client error" do
    capture_notify_admin do
      notify(status_code: 404)
    end

    assert_empty @calls
  end

  test "does not dispatch the emergency API switch 503" do
    RecordingStudioApi::ApiSetting.find_or_create_by!(key: "api").update!(api_access_enabled: false)

    capture_notify_admin do
      notify(status_code: 503)
    end

    assert_empty @calls
  end

  test "dispatches a 503 when API access is still enabled" do
    RecordingStudioApi::ApiSetting.find_or_create_by!(key: "api").update!(api_access_enabled: true)

    capture_notify_admin do
      notify(status_code: 503)
    end

    assert_equal 1, @calls.length
  end

  test "does not dispatch when admin error notifications are disabled" do
    RecordingStudioApi.configuration.admin_error_notifications_enabled = false

    capture_notify_admin do
      notify(status_code: 500)
    end

    assert_empty @calls
  end

  test "does not dispatch when notifications are unavailable" do
    RecordingStudioApi::Notifications.stub(:available?, false) do
      capture_notify_admin do
        notify(status_code: 500)
      end
    end

    assert_empty @calls
  end

  test "buckets the idempotency key by 15 minute UTC windows" do
    first_key = nil
    second_key = nil
    later_key = nil

    travel_to Time.utc(2026, 12, 22, 6, 7, 0) do
      capture_notify_admin { notify(status_code: 500) }
      first_key = @calls.last.fetch(:idempotency_key)
      capture_notify_admin { notify(status_code: 500) }
      second_key = @calls.last.fetch(:idempotency_key)
    end

    travel_to Time.utc(2026, 12, 22, 6, 15, 0) do
      capture_notify_admin { notify(status_code: 500) }
      later_key = @calls.last.fetch(:idempotency_key)
    end

    assert_equal first_key, second_key
    refute_equal first_key, later_key
    assert_includes first_key, "/pages/:id"
    refute_includes first_key, "aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee"
  end

  test "uses the default admin surface when screen_path returns a path" do
    RecordingStudioAdmin.stub(:screen_path, lambda { |key, surface: nil, **query|
      assert_equal :admin_api_requests, key
      assert_nil surface
      assert_equal "server_error", query.fetch(:status)
      "/admin/screens/admin_api_requests?status=server_error"
    }) do
      capture_notify_admin { notify(status_code: 500) }
    end

    assert_equal "/admin/screens/admin_api_requests?status=server_error", @calls.first.fetch(:url)
  end

  test "falls back to the named admin surface when the default surface is missing" do
    RecordingStudioAdmin.stub(:screen_path, lambda { |_key, surface: nil, **query|
      next if surface.nil?

      assert_equal :admin_api, surface
      assert_equal "server_error", query.fetch(:status)
      "/admin/api/screens/admin_api_requests?status=server_error"
    }) do
      capture_notify_admin { notify(status_code: 500) }
    end

    assert_equal "/admin/api/screens/admin_api_requests?status=server_error", @calls.first.fetch(:url)
  end

  test "omits the url when admin is not mounted" do
    RecordingStudioAdmin.stub(:screen_path, nil) do
      capture_notify_admin { notify(status_code: 500) }
    end

    assert_nil @calls.first.fetch(:url)
  end

  test "builds the dummy named surface url for public and named APIs" do
    public_url = RecordingStudioApi::AdminErrorNotification.requests_url(api_key: "public")
    operations_url = RecordingStudioApi::AdminErrorNotification.requests_url(api_key: "operations")

    assert_includes public_url, "/admin/api/screens/admin_api_requests"
    assert_includes public_url, "status=server_error"
    refute_includes public_url, "api_key="
    assert_includes operations_url, "/admin/api/operations/screens/admin_api_requests"
    assert_includes operations_url, "api_key=operations"
  end

  test "rescues notify_admin failures" do
    RecordingStudioNotifications.stub(:notify_admin, ->(**) { raise "notify failed" }) do
      assert_nil notify(status_code: 500)
    end
  end

  private

  def notify(status_code:, error_class: nil, api_key: "public")
    RecordingStudioApi::AdminErrorNotification.call(
      api_key: api_key,
      request_method: "GET",
      request_path: "/recording_studio_api/api/v1/pages/aaaaaaaa-bbbb-cccc-dddd-eeeeeeeeeeee",
      status_code: status_code,
      error_class: error_class
    )
  end

  def capture_notify_admin(&)
    RecordingStudioNotifications.stub(:notify_admin, lambda { |**kwargs|
      @calls << kwargs
    }, &)
  end
end
