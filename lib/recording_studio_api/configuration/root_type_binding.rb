# frozen_string_literal: true

module RecordingStudioApi
  class Configuration
    # Which root recordable type an API's keys belong to.
    module RootTypeBinding
      attr_reader :root_type

      def root_type=(value)
        normalized = value.to_s.strip
        @root_type = normalized.empty? ? nil : normalized
      end

      def api_for_root_type(type_name)
        normalized = type_name.to_s.strip
        return if normalized.empty?

        matches = each_api.select { |api| api.root_type.to_s == normalized }
        return if matches.empty?
        return matches.first if matches.one?

        raise ConfigurationError, "root type #{normalized} is bound to more than one API"
      end

      private

      def validate_root_types!
        claimed = {}
        each_api.each do |api|
          type_name = api.root_type.to_s
          raise ConfigurationError, "#{api.name} must declare root_type" if type_name.empty?

          if (previous = claimed[type_name])
            raise ConfigurationError, "root type #{type_name} is already bound to #{previous}; #{api.name} cannot use it"
          end

          claimed[type_name] = api.name
        end
      end
    end
  end
end
