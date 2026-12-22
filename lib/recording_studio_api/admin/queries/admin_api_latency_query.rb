# frozen_string_literal: true

module RecordingStudioApi
  module Admin
    module Queries
      class AdminApiLatencyQuery
        Row = Struct.new(
          :request_method,
          :request_path,
          :request_count,
          :average_duration_ms,
          :p50_duration_ms,
          :p95_duration_ms,
          :max_duration_ms,
          :server_error_count,
          :client_error_count,
          :rate_limited_count,
          keyword_init: true
        )

        class << self
          def call(start_date:, end_date:, api: :public, compact_path: false)
            new(start_date:, end_date:, api: api, compact_path: compact_path).call
          end

          def average(values)
            return 0 if values.empty?

            (values.sum / values.size.to_f).round
          end

          def percentile(values, percentile_value)
            return 0 if values.empty?

            sorted_values = values.sort
            rank = (percentile_value * (sorted_values.size - 1)).ceil
            sorted_values.fetch(rank).to_i
          end
        end

        def initialize(start_date:, end_date:, api:, compact_path:)
          @start_date = start_date
          @end_date = end_date
          @api_key = RecordingStudioApi::Admin::ApiContext.resolve(api).name
          @compact_path = compact_path
        end

        def call
          return [] unless RecordingStudioApi::ApiRequestLog.table_available?

          logs = request_scope.pluck(:request_method, :request_path, :duration_ms, :status_code, :rate_limited)
          grouped = logs.group_by { |request_method, request_path, *_| [request_method, path_key(request_path)] }

          rows = grouped.map do |(request_method, request_path), group|
            durations = group.map { |row| row[2] }.compact
            Row.new(
              request_method: request_method,
              request_path: request_path,
              request_count: group.size,
              average_duration_ms: self.class.average(durations),
              p50_duration_ms: self.class.percentile(durations, 0.50),
              p95_duration_ms: self.class.percentile(durations, 0.95),
              max_duration_ms: durations.max.to_i,
              server_error_count: group.count { |row| (500..599).cover?(row[3].to_i) },
              client_error_count: group.count { |row| (400..499).cover?(row[3].to_i) },
              rate_limited_count: group.count { |row| row[4] }
            )
          end

          rows.sort_by { |row| [-row.p95_duration_ms.to_i, -row.average_duration_ms.to_i, row.request_path.to_s] }
        end

        private

        attr_reader :start_date, :end_date, :api_key, :compact_path

        def request_scope
          RecordingStudioApi::ApiRequestLog.where(
            api_key: api_key,
            occurred_at: start_date.beginning_of_day..end_date.end_of_day
          )
        end

        def path_key(request_path)
          return request_path unless compact_path

          RecordingStudioApi::Admin::ApiRequestLogHelpers.compact_path(request_path)
        end
      end
    end
  end
end
