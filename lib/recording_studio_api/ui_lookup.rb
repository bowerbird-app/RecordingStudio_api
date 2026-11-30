# frozen_string_literal: true

module RecordingStudioApi
  module UiLookup
    def ui_for(action_name, api: :public, version: nil, recordable_type: nil)
      return if action_name.blank?

      resolved_action_for_ui(action_name, api: api, version: version, recordable_type: recordable_type)&.ui
    end

    def actions_for_ui(widget_id, api: :public, version: nil)
      id = UiWidgetId.normalize(widget_id, name: "ui")
      return [] if id.blank?

      definition = configuration.fetch_api(api)
      profile = api_version_profile_for(version, api: api)

      definition.action_registry.all(profile: profile).select { |action| action.ui == id } +
        definition.registered_endpoint_registry.all.select { |endpoint| endpoint.ui == id } +
        resource_operations_for_ui(definition, id)
    end

    private

    def resolved_action_for_ui(action_name, api:, version:, recordable_type: nil)
      resource = resource_operation_for_ui(action_name, api: api, recordable_type: recordable_type)
      return resource if resource&.ui

      capability_action(action_name, version: version, api: api) || registered_endpoint(action_name, api: api)
    end

    def resource_operation_for_ui(action_name, api:, recordable_type:)
      return if recordable_type.blank?

      recordable_registration_for(recordable_type, api: api)&.resource_operation_ui(action_name)
    end

    def resource_operations_for_ui(definition, widget_id)
      definition.recordable_registry.all.flat_map do |registration|
        registration.operation_uis.filter_map do |operation, id|
          next unless id == widget_id

          ResourceOperationUi.new(name: operation.to_s, recordable_type: registration.recordable_type, ui: id)
        end
      end
    end
  end
end
