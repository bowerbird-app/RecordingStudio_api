# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    class FailingEndpoints
      def self.call(context)
        new(context).call
      end

      def initialize(context)
        @context = context
      end

      def call
        Guard.authorize!(context)
        start_date, end_date = Params.date_range(context)
        rows = Admin::Queries::AdminApiEndpointFailuresQuery.call(
          start_date: start_date,
          end_date: end_date,
          api: Params.api(context)
        )

        { endpoints: rows.map { |row| serialize(row) } }
      end

      private

      attr_reader :context

      def serialize(row)
        {
          request_method: row.request_method,
          request_path: row.request_path,
          total_request_count: row.total_request_count,
          failure_count: row.failure_count,
          failure_rate: row.failure_rate,
          client_error_count: row.client_error_count,
          server_error_count: row.server_error_count,
          dominant_status_code: row.dominant_status_code
        }
      end
    end
  end
end
