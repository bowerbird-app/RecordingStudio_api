# frozen_string_literal: true

module RecordingStudioApi
  module Admin
    module NavigationUrlHelpers
      module_function

      def admin_screen_url(context, key, params = {})
        query = params.compact
        path = context.admin_screen_path(key)

        query.present? ? "#{path}?#{query.to_query}" : path
      end

      # Hosts mount Admin at their own path. A surface whose root section matches
      # the API section is that mount. The engine list is the fallback when Admin
      # is not mounted.
      def api_keys_finish_path(controller, api_key)
        section_key = ApiSectionFactory.user_section_key(api_key)
        mounted_screen_path(section_key, "api_keys") || controller.api_clients_path
      end

      def credentials_screen_path(controller:, api:)
        api_name = ApiContext.resolve(api).name
        section_key = ApiSectionFactory.admin_section_key(api_name)
        path = mounted_screen_path(section_key, "admin_api_credentials")
        query = ApiContext.query_params(api_name)
        return RecordingStudioApi.admin_dashboard_path(controller: controller, **query) if path.blank?
        return path if query.blank?

        "#{path}?#{query.to_query}"
      end

      def mounted_screen_path(section_key, screen_key)
        return unless defined?(::RecordingStudioAdmin)

        surface = ::RecordingStudioAdmin.configuration.surfaces.values.find do |candidate|
          candidate.root_section.to_s == section_key.to_s && candidate.path.present?
        end
        return if surface.nil?

        mount = surface.path.to_s.chomp("/")
        mount = "" if mount == "/"
        "#{mount}/screens/#{screen_key}"
      end
    end
  end
end