# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    module Params
      DEFAULT_WINDOW_DAYS = 27

      module_function

      def read(context, key)
        params = context.params || {}
        params[key] || params[key.to_s]
      end

      def api(context)
        read(context, :api).presence || "public"
      end

      def date_range(context)
        start_date = parse_date(read(context, :start_date)) || (Date.current - DEFAULT_WINDOW_DAYS)
        end_date = parse_date(read(context, :end_date)) || Date.current
        start_date > end_date ? [end_date, start_date] : [start_date, end_date]
      end

      def parse_date(raw_date)
        return if raw_date.blank?

        Date.iso8601(raw_date.to_s)
      rescue ArgumentError
        raise RecordingStudioApi::InvalidActionInputError, "start_date and end_date must be ISO-8601 dates"
      end

      def boolean(value)
        return if value.nil? || value == ""

        ActiveModel::Type::Boolean.new.cast(value)
      end

      def integer(value)
        return if value.blank?

        Integer(value)
      rescue ArgumentError, TypeError
        raise RecordingStudioApi::InvalidActionInputError, "#{value.inspect} is not a whole number"
      end
    end
  end
end
