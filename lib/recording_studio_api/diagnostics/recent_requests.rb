# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    class RecentRequests
      def self.call(context)
        new(context).call
      end

      def initialize(context)
        @context = context
      end

      def call
        Guard.authorize!(context)
        start_date, end_date = Params.date_range(context)
        rows = Admin::Queries::AdminApiRecentRequestsQuery.call(
          api: Params.api(context),
          start_date: start_date,
          end_date: end_date,
          status_class: Params.read(context, :status_class),
          status_code: Params.integer(Params.read(context, :status_code)),
          error_class: Params.read(context, :error_class),
          rate_limited: Params.boolean(Params.read(context, :rate_limited)),
          request_method: Params.read(context, :request_method),
          route_name: Params.read(context, :route_name),
          limit: Params.integer(Params.read(context, :limit)) || Admin::Queries::AdminApiRecentRequestsQuery::DEFAULT_LIMIT
        )

        { requests: rows.map { |row| serialize(row) } }
      end

      private

      attr_reader :context

      def serialize(row)
        {
          occurred_at: row.occurred_at&.iso8601,
          request_id: row.request_id,
          request_method: row.request_method,
          request_path: row.request_path,
          route_name: row.route_name,
          status_code: row.status_code,
          duration_ms: row.duration_ms,
          rate_limited: row.rate_limited,
          error_class: row.error_class,
          api_key: row.api_key,
          api_client_id: row.api_client_id,
          api_credential_id: row.api_credential_id
        }
      end
    end
  end
end
