# frozen_string_literal: true

require_relative "guard"
require_relative "params"
require_relative "failing_endpoints"
require_relative "errors"
require_relative "latency"
require_relative "recent_requests"
require_relative "credentials"

module RecordingStudioApi
  module Diagnostics
    module Api
      API = :operations

      def self.query_parameter(name, description, type:, format: nil)
        schema = { type: type }
        schema[:format] = format if format
        {
          name: name,
          in: "query",
          required: false,
          description: description,
          schema: schema
        }
      end

      API_PARAMETER = query_parameter("api", "Named API whose traffic to inspect. Default public.", type: "string")
      START_DATE_PARAMETER = query_parameter("start_date", "Inclusive start date. ISO-8601. Default 27 days ago.", type: "string", format: "date")
      END_DATE_PARAMETER = query_parameter("end_date", "Inclusive end date. ISO-8601. Default today.", type: "string", format: "date")
      DATE_PARAMETERS = [API_PARAMETER, START_DATE_PARAMETER, END_DATE_PARAMETER].freeze

      FAILING_ENDPOINTS_OPENAPI = {
        title: "API diagnostics - Failing endpoints",
        summary: "List endpoints with failed requests",
        description: "Failure counts and rates by method and compacted path. Needs view on Admin.",
        tags: ["API diagnostics"],
        parameters: DATE_PARAMETERS
      }.freeze

      ERRORS_OPENAPI = {
        title: "API diagnostics - Errors",
        summary: "Group API errors by exception class",
        description: "Counts, dominant status, and last seen time for each error class. Needs view on Admin.",
        tags: ["API diagnostics"],
        parameters: DATE_PARAMETERS
      }.freeze

      LATENCY_OPENAPI = {
        title: "API diagnostics - Latency",
        summary: "List endpoint latency percentiles",
        description: "Average, p50, p95, and max duration by method and compacted path. Needs view on Admin.",
        tags: ["API diagnostics"],
        parameters: DATE_PARAMETERS
      }.freeze

      RECENT_REQUESTS_OPENAPI = {
        title: "API diagnostics - Recent requests",
        summary: "List recent API requests",
        description: "Newest matching requests with safe diagnostic fields only. Needs view on Admin.",
        tags: ["API diagnostics"],
        parameters: DATE_PARAMETERS + [
          query_parameter("status_class", "HTTP status class, such as 4 or 5.", type: "integer"),
          query_parameter("status_code", "Exact HTTP status code.", type: "integer"),
          query_parameter("error_class", "Exact error class.", type: "string"),
          query_parameter("rate_limited", "Only rate limited or only other requests.", type: "boolean"),
          query_parameter("request_method", "HTTP method.", type: "string"),
          query_parameter("route_name", "Route name.", type: "string"),
          query_parameter("limit", "Row count. Default 25, max 100.", type: "integer")
        ]
      }.freeze

      CREDENTIALS_OPENAPI = {
        title: "API diagnostics - Credentials",
        summary: "List API credential health",
        description: "Safe usage summary for each credential. Secrets are omitted. Needs view on Admin.",
        tags: ["API diagnostics"],
        parameters: [API_PARAMETER]
      }.freeze

      DATE_INPUT = {
        api: { type: :string, required: false },
        start_date: { type: :string, required: false },
        end_date: { type: :string, required: false }
      }.freeze

      ENDPOINTS = [
        {
          name: "api_diagnostics.failing_endpoints",
          path: "diagnostics/failing_endpoints",
          handler: FailingEndpoints,
          openapi: FAILING_ENDPOINTS_OPENAPI,
          input_contract: { fields: DATE_INPUT }
        },
        {
          name: "api_diagnostics.errors",
          path: "diagnostics/errors",
          handler: Errors,
          openapi: ERRORS_OPENAPI,
          input_contract: { fields: DATE_INPUT }
        },
        {
          name: "api_diagnostics.latency",
          path: "diagnostics/latency",
          handler: Latency,
          openapi: LATENCY_OPENAPI,
          input_contract: { fields: DATE_INPUT }
        },
        {
          name: "api_diagnostics.recent_requests",
          path: "diagnostics/recent_requests",
          handler: RecentRequests,
          openapi: RECENT_REQUESTS_OPENAPI,
          input_contract: {
            fields: DATE_INPUT.merge(
              status_class: { type: :integer, required: false },
              status_code: { type: :integer, required: false },
              error_class: { type: :string, required: false },
              rate_limited: { type: :boolean, required: false },
              request_method: { type: :string, required: false },
              route_name: { type: :string, required: false },
              limit: { type: :integer, required: false }
            )
          }
        },
        {
          name: "api_diagnostics.credentials",
          path: "diagnostics/credentials",
          handler: Credentials,
          openapi: CREDENTIALS_OPENAPI,
          input_contract: { fields: { api: { type: :string, required: false } } }
        }
      ].freeze

      class << self
        def register!
          return unless RecordingStudioApi.configuration.api_names.include?(API.to_s)

          load_queries!
          ENDPOINTS.each { |endpoint| register_endpoint!(endpoint) }
          true
        end

        def load_queries!
          require "recording_studio_api/admin/api_context"
          require "recording_studio_api/admin/api_request_log_helpers"
          require "recording_studio_api/admin/queries/admin_api_endpoint_failures_query"
          require "recording_studio_api/admin/queries/admin_api_errors_query"
          require "recording_studio_api/admin/queries/admin_api_latency_query"
          require "recording_studio_api/admin/queries/admin_api_recent_requests_query"
          require "recording_studio_api/admin/queries/admin_api_credentials_query"
        end

        def register_endpoint!(endpoint)
          return if already_registered?(endpoint)

          RecordingStudioApi.register_endpoint(
            endpoint.fetch(:name),
            api: API,
            http_verb: :get,
            path: endpoint.fetch(:path),
            handler: endpoint.fetch(:handler),
            required_role: :view,
            sensitive: true,
            openapi: endpoint.fetch(:openapi),
            input_contract: endpoint.fetch(:input_contract)
          )
        end

        def already_registered?(endpoint)
          existing = RecordingStudioApi.registered_endpoint(endpoint.fetch(:name), api: API)
          return false unless existing
          return true if existing.handler == endpoint.fetch(:handler)

          raise RecordingStudioApi::ConfigurationError, "API endpoint #{endpoint.fetch(:name)} is already registered"
        end
      end
    end
  end
end
