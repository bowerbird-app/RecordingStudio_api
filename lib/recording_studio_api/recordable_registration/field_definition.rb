# frozen_string_literal: true

module RecordingStudioApi
  class RecordableRegistration::FieldDefinition
    attr_reader :resolver, :include, :authorize, :schema

    def initialize(resolver:, include:, authorize:, schema:)
      @resolver = resolver
      @include = include
      @authorize = authorize
      @schema = schema
      freeze
    end

    def ==(other)
      other.is_a?(self.class) && to_h == other.to_h
    end
    alias eql? ==

    def to_h
      { resolver: resolver, include: include, authorize: authorize, schema: schema }.freeze
    end

    def [](key)
      public_send(key)
    end
  end
end
