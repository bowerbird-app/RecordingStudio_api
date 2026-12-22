# frozen_string_literal: true

require_relative "support/api_dummy_helpers"

class ApiErrorsOverTimeTest < ActiveSupport::TestCase
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    configure_dummy_operations_api!
    RecordingStudioMetrics.registry.reset!
    RecordingStudioApi::Metrics.register!
  end

  test "errors over time zero-fills the same dates as requests over time" do
    RecordingStudioApi::ApiDailyMetric.delete_all
    window = { interval: :day, start_at: Time.utc(2026, 4, 1), end_at: Time.utc(2026, 4, 4) }

    travel_to Time.utc(2026, 10, 10, 15, 0, 0) do
      over_time = execute("api_requests.over_time", **window)
      errors = execute("api_requests.errors_over_time", **window)
      error_dates = errors.data.map { |row| row[:date] }

      assert_equal over_time.data.map { |row| row[:date] }, error_dates
      assert_equal %w[2026-04-01 2026-04-02 2026-04-03], error_dates
      assert(errors.data.all? { |row| row[:value].zero? })

      default_requests = execute("api_requests.over_time")
      default_errors = execute("api_requests.errors_over_time")
      default_error_dates = default_errors.data.map { |row| row[:date] }
      assert_equal default_requests.data.map { |row| row[:date] }, default_error_dates
      assert_includes default_error_dates, "2026-10-10"
      assert(default_errors.data.all? { |row| row[:value].zero? })
    end
  end

  test "errors over time sums client and server errors inside the window" do
    travel_to Time.utc(2026, 10, 10, 15, 0, 0) do
      RecordingStudioApi::ApiDailyMetric.delete_all
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 4, request_count: 10, client_error_count: 2, server_error_count: 3)
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 5, request_count: 1, client_error_count: 1, server_error_count: 0, route_name: "folders")
      create_daily_metric(metric_date: Date.new(2026, 10, 9), status_class: 4, request_count: 8, client_error_count: 4, server_error_count: 1)
      create_daily_metric(metric_date: Date.new(2026, 9, 9), status_class: 5, request_count: 100, client_error_count: 50, server_error_count: 50)
      create_daily_metric(metric_date: Date.new(2026, 10, 11), status_class: 5, request_count: 9, client_error_count: 7, server_error_count: 8)

      over_time = execute("api_requests.over_time")
      errors = execute("api_requests.errors_over_time")
      error_values = errors.data.to_h { |row| [row[:date], row[:value]] }
      request_values = over_time.data.to_h { |row| [row[:date], row[:value]] }

      assert_equal over_time.data.map { |row| row[:date] }, error_values.keys
      assert_includes error_values.keys, "2026-10-10"
      assert_not_includes error_values.keys, "2026-09-09"
      assert_not_includes error_values.keys, "2026-10-11"
      assert_equal 6, error_values["2026-10-10"]
      assert_equal 5, error_values["2026-10-09"]
      assert_equal 0, error_values["2026-10-01"]
      assert_equal 11, request_values["2026-10-10"]

      narrowed = execute(
        "api_requests.errors_over_time",
        interval: :day,
        start_at: Time.utc(2026, 10, 9),
        end_at: Time.utc(2026, 10, 10)
      )
      narrowed_values = narrowed.data.to_h { |row| [row[:date], row[:value]] }
      assert_equal ["2026-10-09"], narrowed_values.keys
      assert_equal 5, narrowed_values["2026-10-09"]
    end
  end

  test "server errors over time counts 5xx only and groups by route" do
    travel_to Time.utc(2026, 10, 10, 15, 0, 0) do
      RecordingStudioApi::ApiDailyMetric.delete_all
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 4, request_count: 10, client_error_count: 9, server_error_count: 0)
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 5, request_count: 6, client_error_count: 0, server_error_count: 6, route_name: "folders")
      create_daily_metric(metric_date: Date.new(2026, 10, 9), status_class: 5, request_count: 2, client_error_count: 0, server_error_count: 2)
      create_daily_metric(metric_date: Date.new(2026, 9, 9), status_class: 5, request_count: 50, client_error_count: 0, server_error_count: 50)

      result = execute("api_requests.server_errors_over_time")
      values = result.data.to_h { |row| [row[:date], row[:value]] }

      assert_equal execute("api_requests.over_time").data.map { |row| row[:date] }, values.keys
      assert_equal 6, values["2026-10-10"]
      assert_equal 2, values["2026-10-09"]
      assert_not_includes values.keys, "2026-09-09"

      grouped = execute("api_requests.server_errors_over_time", group_by: "route_name")
      assert_predicate grouped.data, :present?
    end
  end

  test "server errors over time catalog fields and allowed group_by" do
    definition = RecordingStudioMetrics.registry.fetch("api_requests.server_errors_over_time")

    assert_equal "count", definition.unit
    assert_equal "API server errors over time", definition.title
    assert_match(/5xx/, definition.description)
    assert_equal %i[route_name request_method], Array(definition.group_by).map(&:to_sym)
  end

  test "rate limited over time sums rate_limited_count per day and groups by route" do
    travel_to Time.utc(2026, 10, 10, 15, 0, 0) do
      RecordingStudioApi::ApiDailyMetric.delete_all
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 4, request_count: 10, client_error_count: 10, server_error_count: 0, rate_limited_count: 7)
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 2, request_count: 5, client_error_count: 0, server_error_count: 0, rate_limited_count: 0, route_name: "folders")
      create_daily_metric(metric_date: Date.new(2026, 10, 9), status_class: 4, request_count: 3, client_error_count: 3, server_error_count: 0, rate_limited_count: 3)
      create_daily_metric(metric_date: Date.new(2026, 9, 9), status_class: 4, request_count: 50, client_error_count: 50, server_error_count: 0, rate_limited_count: 50)

      values = execute("api_requests.rate_limited_over_time").data.to_h { |row| [row[:date], row[:value]] }
      assert_equal execute("api_requests.over_time").data.map { |row| row[:date] }, values.keys
      assert_equal 7, values["2026-10-10"]
      assert_equal 3, values["2026-10-09"]
      assert_not_includes values.keys, "2026-09-09"

      assert_predicate execute("api_requests.rate_limited_over_time", group_by: "request_method").data, :present?
      assert_raises(RecordingStudioMetrics::Errors::InvalidGroupBy) do
        execute("api_requests.rate_limited_over_time", group_by: "status_class")
      end
    end
  end

  test "api_key filter limits request metrics to one named API" do
    travel_to Time.utc(2026, 10, 10, 15, 0, 0) do
      RecordingStudioApi::ApiDailyMetric.delete_all
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 2, request_count: 10, client_error_count: 0, server_error_count: 0)
      create_daily_metric(metric_date: Date.new(2026, 10, 10), status_class: 2, request_count: 4, client_error_count: 0, server_error_count: 0, api_key: "operations")

      unfiltered = execute("api_requests.over_time").data.to_h { |row| [row[:date], row[:value]] }
      public_only = execute("api_requests.over_time", filters: { api_key: "public" }).data.to_h { |row| [row[:date], row[:value]] }
      operations_only = execute("api_requests.over_time", filters: { api_key: "operations" }).data.to_h { |row| [row[:date], row[:value]] }

      assert_equal 14, unfiltered["2026-10-10"]
      assert_equal 10, public_only["2026-10-10"]
      assert_equal 4, operations_only["2026-10-10"]
    end
  end

  test "rate limited over time catalog fields" do
    definition = RecordingStudioMetrics.registry.fetch("api_requests.rate_limited_over_time")

    assert_equal "count", definition.unit
    assert_equal "Rate limited API requests over time", definition.title
    assert_match(/rate limiter/, definition.description)
    assert_equal %i[route_name request_method], Array(definition.group_by).map(&:to_sym)
  end

  private

  def execute(identifier, **params)
    RecordingStudioMetrics.execute(
      identifier,
      context: RecordingStudioMetrics::Context.new(
        system: true,
        scope: :site,
        site_authorized: true,
        timezone: "UTC"
      ),
      **params
    )
  end

  def create_daily_metric(metric_date:, status_class:, request_count:, client_error_count:, server_error_count:, rate_limited_count: 0, route_name: "pages", api_key: "public")
    RecordingStudioApi::ApiDailyMetric.create!(
      api_key: api_key,
      metric_date: metric_date,
      route_name: route_name,
      controller_name: "RecordingStudioApi::Api::V1::ResourcesController",
      action_name: "index",
      request_method: "GET",
      status_class: status_class,
      request_count: request_count,
      rate_limited_count: rate_limited_count,
      client_error_count: client_error_count,
      server_error_count: server_error_count,
      duration_count: request_count,
      duration_sum_ms: request_count * 20,
      duration_max_ms: 20
    )
  end
end
