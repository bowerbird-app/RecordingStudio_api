# frozen_string_literal: true

module RecordingStudioApi
  class ApiClientManagementPolicy
    def initialize(actor:)
      @actor = actor
    end

    def view?(api_client)
      authorized?(api_client, role: RecordingStudioApi.configuration.access_management_view_role)
    end

    def manage?(api_client)
      authorized?(api_client, role: RecordingStudioApi.configuration.access_management_edit_role)
    end

    private

    attr_reader :actor

    def authorized?(api_client, role:)
      return false if actor.nil? || api_client.nil?

      RecordingStudioAccessible.authorized?(
        actor: actor,
        recording: access_point_recording(api_client),
        role: role
      )
    end

    def access_point_recording(api_client)
      access_recording = api_client.access_recording
      access_recording&.parent_recording
    end
  end
end