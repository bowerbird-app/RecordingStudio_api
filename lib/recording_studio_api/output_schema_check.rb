# frozen_string_literal: true

module RecordingStudioApi
  # Checks a JSON value against the output schema this gem publishes.
  # Covers type, items, properties, required, enum, nullable, additionalProperties, and oneOf.
  class OutputSchemaCheck
    class Mismatch < StandardError; end

    def self.call(data, schema, path: "$")
      new.call(data, schema, path)
    end

    def call(data, schema, path)
      schema = symbolize(schema)
      return if schema.nil? || schema.empty?
      return check_one_of(data, schema, path) if schema[:oneOf]

      expected = schema[:type]
      return if expected.nil?

      if data.nil?
        return if schema[:nullable]

        mismatch!(path, expected, "null")
      end

      actual = json_type(data)
      mismatch!(path, expected, actual) unless type_matches?(expected, data)

      check_enum(data, schema, path)
      check_object(data, schema, path) if expected == "object"
      check_array(data, schema, path) if expected == "array"
    end

    private

    def check_one_of(data, schema, path)
      failures = []
      matches = 0
      Array(schema[:oneOf]).each do |branch|
        call(data, branch, path)
        matches += 1
      rescue Mismatch => e
        failures << e
      end
      return if matches == 1

      raise failures.first if matches.zero? && failures.any?

      mismatch!(path, "one schema", "#{matches} schemas")
    end

    def check_enum(data, schema, path)
      return unless schema[:enum]
      return if schema[:enum].include?(data)

      mismatch!(path, "one of #{schema[:enum].join(', ')}", data.inspect)
    end

    def check_object(data, schema, path)
      properties = schema[:properties] || {}
      check_required(data, schema, properties, path)
      check_additional_properties(data, schema, properties, path)

      properties.each do |name, child|
        key = if data.key?(name.to_s)
                name.to_s
              elsif data.key?(name.to_sym)
                name.to_sym
              end
        next unless key

        call(data[key], child, child_path(path, name))
      end
    end

    def check_required(data, schema, properties, path)
      Array(schema[:required]).each do |name|
        next if data.key?(name.to_s) || data.key?(name.to_sym)

        child = properties[name.to_sym] || properties[name.to_s] || {}
        mismatch!(child_path(path, name), child[:type] || "value", "missing")
      end
    end

    def check_additional_properties(data, schema, properties, path)
      return unless schema[:additionalProperties] == false

      allowed = properties.keys.map(&:to_s)
      data.each_key do |key|
        next if allowed.include?(key.to_s)

        mismatch!(child_path(path, key), "no property", json_type(data[key]))
      end
    end

    def check_array(data, schema, path)
      items = schema[:items]
      return unless items

      data.each_with_index do |entry, index|
        call(entry, items, child_path(path, index))
      end
    end

    def type_matches?(expected, data)
      case expected
      when "string" then data.is_a?(String)
      when "integer" then data.is_a?(Integer)
      when "number" then data.is_a?(Numeric)
      when "boolean" then [true, false].include?(data)
      when "object" then data.is_a?(Hash)
      when "array" then data.is_a?(Array)
      else false
      end
    end

    def json_type(data)
      case data
      when String then "string"
      when Integer then "integer"
      when Numeric then "number"
      when TrueClass, FalseClass then "boolean"
      when Hash then "object"
      when Array then "array"
      when NilClass then "null"
      else data.class.name
      end
    end

    def child_path(path, key)
      path == "$" ? key.to_s : "#{path}.#{key}"
    end

    def mismatch!(path, expected, actual)
      raise Mismatch, "#{path} expected #{expected}, got #{actual}"
    end

    def symbolize(value)
      return value unless value.is_a?(Hash)

      value.each_with_object({}) do |(key, child), output|
        name = key.to_sym
        output[name] = case name
                       when :properties, :items then symbolize(child)
                       when :oneOf then Array(child).map { |branch| symbolize(branch) }
                       else child
                       end
      end
    end
  end
end
