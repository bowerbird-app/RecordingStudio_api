# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    class Latency
      def self.call(context)
        new(context).call
      end

      def initialize(context)
        @context = context
      end

      def call
        Guard.authorize!(context)
        start_date, end_date = Params.date_range(context)
        rows = latency_rows(start_date, end_date, Params.api(context))

        { endpoints: rows.map { |row| serialize(row) } }
      end

      private

      attr_reader :context

      def latency_rows(start_date, end_date, api)
        Admin::Queries::AdminApiLatencyQuery.call(
          start_date: start_date,
          end_date: end_date,
          api: api,
          compact_path: true
        )
      end

      def serialize(row)
        {
          request_method: row.request_method,
          request_path: row.request_path,
          request_count: row.request_count,
          average_duration_ms: row.average_duration_ms,
          p50_duration_ms: row.p50_duration_ms,
          p95_duration_ms: row.p95_duration_ms,
          max_duration_ms: row.max_duration_ms,
          server_error_count: row.server_error_count,
          client_error_count: row.client_error_count,
          rate_limited_count: row.rate_limited_count
        }
      end
    end
  end
end
