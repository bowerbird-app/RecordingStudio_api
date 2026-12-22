# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    class Credentials
      def self.call(context)
        new(context).call
      end

      def initialize(context)
        @context = context
      end

      def call
        Guard.authorize!(context)
        rows = Admin::Queries::AdminApiCredentialsQuery.call(api: Params.api(context))

        { credentials: rows.map { |row| serialize(row) } }
      end

      private

      attr_reader :context

      def serialize(row)
        {
          id: row.id,
          api_name: row.api_name,
          root_type: row.root_type,
          role: row.role,
          status: row.status,
          expires_text: row.expires_text,
          request_count: row.request_count,
          last_requested_at: row.last_requested_at&.iso8601
        }
      end
    end
  end
end
