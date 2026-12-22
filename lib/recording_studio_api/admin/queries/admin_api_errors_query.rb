# frozen_string_literal: true

module RecordingStudioApi
  module Admin
    module Queries
      class AdminApiErrorsQuery
        Row = Struct.new(
          :error_class,
          :error_count,
          :dominant_status_code,
          :last_seen_at,
          keyword_init: true
        )

        class << self
          def call(start_date:, end_date:, api: :public)
            new(start_date:, end_date:, api: api).call
          end
        end

        def initialize(start_date:, end_date:, api:)
          @start_date = start_date
          @end_date = end_date
          @api_key = RecordingStudioApi::Admin::ApiContext.resolve(api).name
        end

        def call
          return [] unless RecordingStudioApi::ApiRequestLog.table_available?

          rows = grouped_logs.map do |error_class, logs|
            status_counts = logs.each_with_object(Hash.new(0)) { |log, counts| counts[log[1]] += 1 }

            Row.new(
              error_class: error_class,
              error_count: logs.size,
              dominant_status_code: status_counts.max_by { |status_code, count| [count, status_code] }&.first,
              last_seen_at: logs.map(&:first).compact.max
            )
          end
          rows.sort_by { |row| [-row.error_count, row.error_class.to_s] }
        end

        private

        attr_reader :start_date, :end_date, :api_key

        def grouped_logs
          RecordingStudioApi::ApiRequestLog
            .where(api_key: api_key, occurred_at: start_date.beginning_of_day..end_date.end_of_day, status_code: 400..599)
            .where.not(error_class: [nil, ""])
            .pluck(:occurred_at, :status_code, :error_class)
            .group_by { |_occurred_at, _status_code, error_class| error_class }
        end
      end
    end
  end
end
