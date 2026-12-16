# frozen_string_literal: true

module RecordingStudioApi
  class RecordableRegistration::RelationshipDefinition
    attr_reader :source, :child_type, :many, :include, :resolver, :serializer, :output_keys,
                :limit, :order, :endpoints, :authorize, :description, :openapi

    def initialize(source:, child_type:, many:, include:, resolver:, serializer:, output:, limit:, order:, endpoints:, authorize:, description:, openapi:)
      @source = source
      @child_type = child_type
      @many = many
      @include = include
      @resolver = resolver
      @serializer = serializer
      @output = output
      @output_keys = output.keys.freeze
      @limit = limit
      @order = order
      @endpoints = endpoints
      @authorize = authorize
      @description = description
      @openapi = openapi
      freeze
    end

    def output_schema
      @output
    end

    def output_schema_for(name)
      @output[name.to_s]
    end

    def ==(other)
      other.is_a?(self.class) && to_h == other.to_h
    end
    alias eql? ==

    def to_h
      {
        source: source, child_type: child_type, many: many, include: include, resolver: resolver,
        serializer: serializer, output_keys: output_keys, output_schemas: @output.compact, limit: limit, order: order,
        endpoints: endpoints, authorize: authorize, description: description, openapi: openapi
      }.freeze
    end

    def [](key)
      public_send(key)
    end
  end
end
