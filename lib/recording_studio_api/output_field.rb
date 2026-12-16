# frozen_string_literal: true

require_relative "errors"

module RecordingStudioApi
  # One output type declaration. Serializers, REST docs, and lookup read this shape.
  module OutputField
    TYPES = {
      "string" => "string",
      "integer" => "integer",
      "number" => "number",
      "float" => "number",
      "boolean" => "boolean",
      "object" => "object",
      "hash" => "object",
      "array" => "array"
    }.freeze
    KEYS = %i[
      type items properties required enum nullable format description example
      minimum minLength additionalProperties
    ].freeze

    module_function

    def typed?(schema)
      schema.is_a?(Hash) && (schema[:type] || schema["type"]).present?
    end

    # nil and {} are untyped. Any other hash must name a type.
    def declare(declaration, label:)
      return if declaration.nil?
      raise ConfigurationError, "#{label} output type must be a hash" unless declaration.is_a?(Hash)
      return if declaration.empty?

      normalize(declaration, label: label)
    end

    def from_field(options, label:)
      raise ConfigurationError, "#{label} declares its output type on the field. Remove openapi." if options.key?(:openapi)

      sliced = options.slice(*KEYS)
      declare(sliced.empty? ? nil : sliced, label: label)
    end

    def split(output_keys, output_schemas, recordable_type:, &)
      return stored_split(output_keys, output_schemas, &) if output_schemas

      case output_keys
      when nil
        [[].freeze, {}.freeze]
      when Hash
        declared_split(output_keys, recordable_type, &)
      else
        [listed_names(output_keys, &), {}.freeze]
      end
    end

    def stored_split(output_keys, output_schemas, &)
      names = listed_names(output_keys, &)
      schemas = {}
      output_schemas.each do |name, schema|
        schemas[name.to_s] = schema if schema
      end
      [names, schemas.freeze]
    end

    def declared_split(output_keys, recordable_type, &)
      names = []
      schemas = {}
      output_keys.each do |name, declaration|
        key = yield(name)
        next if names.include?(key)

        names << key
        schema = declare(declaration, label: "#{recordable_type} #{key}")
        schemas[key] = schema if schema
      end
      [names.freeze, schemas.freeze]
    end

    def listed_names(output_keys, &normalize_name)
      Array(output_keys).map { |name| normalize_name.call(name) }.uniq.freeze
    end

    def normalize(declaration, label:)
      raw = symbolize(declaration)
      unknown = raw.keys - KEYS
      raise ConfigurationError, "#{label} output type has unknown keys: #{unknown.join(', ')}" if unknown.any?
      raise ConfigurationError, "#{label} output type needs a type" unless raw.key?(:type)

      type = TYPES[raw[:type].to_s]
      raise ConfigurationError, "#{label} output type #{raw[:type]} is not supported" unless type

      schema = { type: type }
      apply_shape!(schema, raw, type, label)
      apply_constraints!(schema, raw, label)
      deep_freeze(schema)
    end

    def apply_shape!(schema, raw, type, label)
      case type
      when "array"
        raise ConfigurationError, "#{label} output type needs items" unless raw.key?(:items)

        schema[:items] = normalize(raw[:items], label: "#{label} items")
      when "object"
        raise ConfigurationError, "#{label} output type needs properties" unless raw.key?(:properties)

        schema[:properties] = properties(raw[:properties], label: label)
        schema[:required] = required_names(raw[:required], schema[:properties], label: label) if raw.key?(:required)
      end
    end

    def apply_constraints!(schema, raw, label)
      schema[:enum] = enum(raw[:enum], label: label) if raw.key?(:enum)
      schema[:nullable] = bool(raw[:nullable], "#{label} nullable") if raw.key?(:nullable)
      schema[:additionalProperties] = bool(raw[:additionalProperties], "#{label} additionalProperties") if raw.key?(:additionalProperties)
      schema[:format] = text(raw[:format], "#{label} format") if raw.key?(:format)
      schema[:description] = text(raw[:description], "#{label} description") if raw.key?(:description)
      schema[:example] = raw[:example] if raw.key?(:example)
      schema[:minimum] = number(raw[:minimum], "#{label} minimum") if raw.key?(:minimum)
      schema[:minLength] = number(raw[:minLength], "#{label} minLength") if raw.key?(:minLength)
    end

    def properties(value, label:)
      raise ConfigurationError, "#{label} properties must be a hash" unless value.is_a?(Hash)

      value.each_with_object({}) do |(name, child), output|
        key = name.to_s
        raise ConfigurationError, "#{label} property #{key} is invalid" unless key.match?(/\A[a-zA-Z_][a-zA-Z0-9_]*\z/)

        output[key.to_sym] = normalize(child, label: "#{label} #{key}")
      end
    end

    def required_names(value, properties, label:)
      raise ConfigurationError, "#{label} required must be an array" unless value.is_a?(Array)

      names = value.map(&:to_s)
      missing = names - properties.keys.map(&:to_s)
      raise ConfigurationError, "#{label} required names are not properties: #{missing.join(', ')}" if missing.any?

      names
    end

    def enum(value, label:)
      raise ConfigurationError, "#{label} enum must be an array" unless value.is_a?(Array) && value.any?

      value.dup.freeze
    end

    def bool(value, label)
      return value if [true, false].include?(value)

      raise ConfigurationError, "#{label} must be true or false"
    end

    def text(value, label)
      raise ConfigurationError, "#{label} must be a string" unless value.is_a?(String)

      value
    end

    def number(value, label)
      raise ConfigurationError, "#{label} must be a number" unless value.is_a?(Numeric)

      value
    end

    def symbolize(value)
      return value unless value.is_a?(Hash)

      value.each_with_object({}) do |(key, child), output|
        output[key.to_sym] = child
      end
    end

    def deep_freeze(value)
      case value
      when Hash
        value.each_value { |child| deep_freeze(child) }
        value.freeze
      when Array
        value.each { |child| deep_freeze(child) }
        value.freeze
      else
        value.freeze if value.respond_to?(:freeze)
        value
      end
    end
  end
end
