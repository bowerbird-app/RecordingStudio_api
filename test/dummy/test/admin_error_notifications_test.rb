# frozen_string_literal: true

require "test_helper"

class AdminErrorNotificationsTest < ActiveSupport::TestCase
  test "dummy boot registers the admin API server error notification" do
    type = RecordingStudioNotifications.notification_types[:api_server_error]

    assert_equal :admin, type.audience
    assert_equal :root, type.scope
    assert RecordingStudioApi::Notifications.available?
  end

  test "dummy named admin mounts resolve the API requests screen path" do
    url = RecordingStudioApi::AdminErrorNotification.requests_url(api_key: "public")

    assert_includes url, "/admin/api/screens/admin_api_requests"
    assert_includes url, "status=server_error"
  end

  test "dummy inbox is mounted and notification tables exist" do
    assert ActiveRecord::Base.connection.data_source_exists?("recording_studio_notifications_notifications")
    assert_equal "/notifications", Rails.application.routes.url_helpers.recording_studio_notifications_path
  end
end
