# frozen_string_literal: true

module RecordingStudioApi
  module McpCopy
    API = :operations
    ENDPOINT_TOOLS = [
      {
        name: "api_diagnostics.failing_endpoints",
        title: "List failing API endpoints",
        description: "Endpoints with failed requests, including failure rate and dominant status. Optional api, start_date, and end_date. Needs view on Admin.",
        input: {
          "api" => { description: "Named API whose traffic to inspect. Default public." },
          "start_date" => { description: "Inclusive start date. ISO-8601. Default 27 days ago." },
          "end_date" => { description: "Inclusive end date. ISO-8601. Default today." }
        },
        output: "endpoints with request_method, request_path, total_request_count, failure_count, failure_rate, client_error_count, server_error_count, and dominant_status_code."
      },
      {
        name: "api_diagnostics.errors",
        title: "List API errors by class",
        description: "Error classes with count, dominant status, and last seen time. Optional api, start_date, and end_date. Needs view on Admin.",
        input: {
          "api" => { description: "Named API whose traffic to inspect. Default public." },
          "start_date" => { description: "Inclusive start date. ISO-8601. Default 27 days ago." },
          "end_date" => { description: "Inclusive end date. ISO-8601. Default today." }
        },
        output: "errors with error_class, count, dominant_status_code, and last_seen_at."
      },
      {
        name: "api_diagnostics.latency",
        title: "List API endpoint latency",
        description: "Average, p50, p95, and max duration by method and compacted path. Optional api, start_date, and end_date. Needs view on Admin.",
        input: {
          "api" => { description: "Named API whose traffic to inspect. Default public." },
          "start_date" => { description: "Inclusive start date. ISO-8601. Default 27 days ago." },
          "end_date" => { description: "Inclusive end date. ISO-8601. Default today." }
        },
        output: "endpoints with request_method, request_path, request_count, average_duration_ms, p50_duration_ms, p95_duration_ms, max_duration_ms, server_error_count, client_error_count, and rate_limited_count."
      },
      {
        name: "api_diagnostics.recent_requests",
        title: "List recent API requests",
        description: "Newest matching requests with safe diagnostic fields. Optional api, dates, status, error class, method, route, and limit. Needs view on Admin.",
        input: {
          "api" => { description: "Named API whose traffic to inspect. Default public." },
          "start_date" => { description: "Inclusive start date. ISO-8601. Default 27 days ago." },
          "end_date" => { description: "Inclusive end date. ISO-8601. Default today." },
          "status_class" => { description: "HTTP status class, such as 4 or 5." },
          "status_code" => { description: "Exact HTTP status code." },
          "error_class" => { description: "Exact error class." },
          "rate_limited" => { description: "Only rate limited or only other requests." },
          "request_method" => { description: "HTTP method." },
          "route_name" => { description: "Route name." },
          "limit" => { description: "Row count. Default 25, max 100." }
        },
        output: "requests with occurred_at, request_id, request_method, request_path, route_name, status_code, duration_ms, rate_limited, error_class, api_key, api_client_id, and api_credential_id."
      },
      {
        name: "api_diagnostics.credentials",
        title: "List API credential health",
        description: "Safe usage summary for each credential. Secrets are omitted. Optional api. Needs view on Admin.",
        input: {
          "api" => { description: "Named API whose credentials to inspect. Default public." }
        },
        output: "credentials with id, api_name, root_type, role, status, expires_text, request_count, and last_requested_at."
      }
    ].map(&:freeze).freeze

    METRIC_TOOL_NAMES = %w[
      api_requests-over_time
      api_requests-errors_over_time
      api_requests-server_errors_over_time
      api_requests-rate_limited_over_time
      api_requests-by_status_class
      api_requests-rate_limited
      api_keys-active
      api_keys-expiring_soon
      api_keys-stale
    ].freeze

    module_function

    def register!
      return unless defined?(::RecordingStudioMcp) && ::RecordingStudioMcp.respond_to?(:register_tool)

      ENDPOINT_TOOLS.each { |tool| register_tool(tool) }
    end

    def tool_names(api:)
      return [] unless api.to_s == API.to_s

      ENDPOINT_TOOLS.map { |tool| tool.fetch(:name) } + METRIC_TOOL_NAMES
    end

    def register_tool(tool)
      ::RecordingStudioMcp.register_tool(
        name: tool.fetch(:name),
        endpoint: tool.fetch(:name).to_sym,
        title: tool.fetch(:title),
        description: tool.fetch(:description),
        input: tool.fetch(:input),
        output: tool.fetch(:output)
      )
    end
    private_class_method :register_tool
  end
end
