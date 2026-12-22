# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    class Errors
      def self.call(context)
        new(context).call
      end

      def initialize(context)
        @context = context
      end

      def call
        Guard.authorize!(context)
        start_date, end_date = Params.date_range(context)
        rows = Admin::Queries::AdminApiErrorsQuery.call(
          start_date: start_date,
          end_date: end_date,
          api: Params.api(context)
        )

        { errors: rows.map { |row| serialize(row) } }
      end

      private

      attr_reader :context

      def serialize(row)
        {
          error_class: row.error_class,
          count: row.error_count,
          dominant_status_code: row.dominant_status_code,
          last_seen_at: row.last_seen_at&.iso8601
        }
      end
    end
  end
end
