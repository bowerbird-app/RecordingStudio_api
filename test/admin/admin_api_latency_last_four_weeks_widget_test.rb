# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../test_helper"
require_relative "../dummy/config/environment"
require_relative "../support/api_dummy_helpers"
require "rails/test_help"

class AdminApiLatencyLastFourWeeksWidgetTest < ActiveSupport::TestCase
  include ApiDummyHelpers

  API_KEY = "latency_widget_spec"
  EMPTY_API_KEY = "latency_widget_spec_empty"

  WidgetContext = Struct.new(:params) do
    def admin_screen_path(key)
      "/admin/api/screens/#{key}"
    end
  end

  setup do
    reset_recording_studio_api_configuration!
    RecordingStudioApi.configuration.api(API_KEY)
    RecordingStudioApi.configuration.api(EMPTY_API_KEY)
    clear_spec_logs(API_KEY)
    clear_spec_logs(EMPTY_API_KEY)
  end

  test "value is the numeric p95 and metadata includes the ms unit" do
    [10, 20, 100].each_with_index do |duration_ms, index|
      RecordingStudioApi::ApiRequestLog.create!(
        occurred_at: Time.current,
        request_id: "latency-widget-#{index}-#{SecureRandom.hex(4)}",
        request_method: "GET",
        request_path: "/recording_studio_api/api/v1/latency",
        status_code: 200,
        duration_ms: duration_ms,
        api_key: API_KEY,
        rate_limited: false
      )
    end

    resolved = resolve_widget

    assert_kind_of Numeric, resolved.value
    assert_equal 100, resolved.value
    assert_equal(
      RecordingStudioApi::Admin::AdminApiLatencyLastFourWeeksWidget.p95_duration_ms(widget_context),
      resolved.value
    )
    assert_equal "ms", resolved.metadata.fetch(:unit_label)
    assert_equal "Last 4 weeks", resolved.metadata.fetch(:period_label)
  end

  test "value stays numeric when the window has no requests" do
    resolved = resolve_widget(EMPTY_API_KEY)

    assert_kind_of Numeric, resolved.value
    assert_equal 0, resolved.value
    assert_equal "ms", resolved.metadata.fetch(:unit_label)
    assert_equal "Last 4 weeks", resolved.metadata.fetch(:period_label)
  end

  private

  def resolve_widget(api_key = API_KEY)
    RecordingStudioApi::Admin::AdminApiLatencyLastFourWeeksWidget::Definition.resolve(widget_context(api_key))
  end

  def widget_context(api_key = API_KEY)
    WidgetContext.new({ api_key: api_key }.with_indifferent_access)
  end

  def clear_spec_logs(api_key)
    return unless RecordingStudioApi::ApiRequestLog.table_available?

    RecordingStudioApi::ApiRequestLog.where(api_key: api_key).delete_all
  end
end
