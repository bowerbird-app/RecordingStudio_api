# frozen_string_literal: true

module RecordingStudioApi
  module Admin
    module Queries
      class AdminApiRecentRequestsQuery
        DEFAULT_LIMIT = 25
        MAX_LIMIT = 100
        SAFE_COLUMNS = %i[
          occurred_at
          request_id
          request_method
          request_path
          route_name
          status_code
          duration_ms
          rate_limited
          error_class
          api_key
          api_client_id
          api_credential_id
        ].freeze

        Row = Struct.new(*SAFE_COLUMNS, keyword_init: true)

        class << self
          def call(api: :public, start_date: nil, end_date: nil, status_class: nil, status_code: nil,
                   error_class: nil, rate_limited: nil, request_method: nil, route_name: nil, limit: DEFAULT_LIMIT)
            new(
              api: api,
              start_date: start_date,
              end_date: end_date,
              status_class: status_class,
              status_code: status_code,
              error_class: error_class,
              rate_limited: rate_limited,
              request_method: request_method,
              route_name: route_name,
              limit: limit
            ).call
          end
        end

        def initialize(api:, start_date:, end_date:, status_class:, status_code:, error_class:,
                       rate_limited:, request_method:, route_name:, limit:)
          @api_key = RecordingStudioApi::Admin::ApiContext.resolve(api).name
          @start_date = start_date
          @end_date = end_date
          @status_class = status_class
          @status_code = status_code
          @error_class = error_class
          @rate_limited = rate_limited
          @request_method = request_method
          @route_name = route_name
          @limit = limit
        end

        def call
          return [] unless RecordingStudioApi::ApiRequestLog.table_available?

          filtered_scope.order(occurred_at: :desc, id: :desc).limit(capped_limit).map { |log| serialize(log) }
        end

        private

        attr_reader :api_key, :start_date, :end_date, :status_class, :status_code, :error_class,
                    :rate_limited, :request_method, :route_name, :limit

        def filtered_scope
          scope = RecordingStudioApi::ApiRequestLog.where(api_key: api_key)
          scope = scope.where(occurred_at: start_date.beginning_of_day..end_date.end_of_day) if start_date && end_date
          scope = scope.where(status_code: status_code) if status_code.present?
          scope = apply_status_class(scope) if status_class.present?
          scope = scope.where(error_class: error_class) if error_class.present?
          scope = scope.where(rate_limited: rate_limited) unless rate_limited.nil?
          scope = scope.where(request_method: request_method) if request_method.present?
          scope = scope.where(route_name: route_name) if route_name.present?
          scope
        end

        def apply_status_class(scope)
          klass = status_class.to_i
          return scope unless (1..5).cover?(klass)

          scope.where(status_code: (klass * 100)...((klass + 1) * 100))
        end

        def capped_limit
          requested = limit.to_i
          requested = DEFAULT_LIMIT if requested < 1
          [requested, MAX_LIMIT].min
        end

        def serialize(log)
          Row.new(
            occurred_at: log.occurred_at,
            request_id: log.request_id,
            request_method: log.request_method,
            request_path: RecordingStudioApi::Admin::ApiRequestLogHelpers.compact_path(log.request_path),
            route_name: log.route_name,
            status_code: log.status_code,
            duration_ms: log.duration_ms,
            rate_limited: log.rate_limited,
            error_class: log.error_class,
            api_key: log.api_key,
            api_client_id: log.api_client_id,
            api_credential_id: log.api_credential_id
          )
        end
      end
    end
  end
end
