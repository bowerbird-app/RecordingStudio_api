# frozen_string_literal: true

module RecordingStudioApi
  # One predicate per recordable type, owned by a single named API.
  class PublicTargetChecks
    def initialize
      @checks = {}
    end

    def register(recordable_type, check, api:)
      type_name = recordable_type.to_s.strip
      raise ArgumentError, "recordable_type is required" if type_name.empty?
      raise ArgumentError, "A callable check is required" unless check.respond_to?(:call)
      raise ConfigurationError, "A public target check for #{type_name} is already registered on #{api}" if @checks.key?(type_name)

      @checks[type_name] = check
    end

    def [](recordable_type)
      @checks[recordable_type.to_s]
    end
  end
end
