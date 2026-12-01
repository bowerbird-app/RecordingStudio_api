# frozen_string_literal: true

module RecordingStudioApi
  module Services
    class ProvisionAccessRequest < RecordingStudio::Services::BaseService
      include RedactsHookSecrets

      def initialize(access_point_recording:, actor:, role:, api_client_name:, expires_at: nil)
        @access_point_recording = access_point_recording
        @actor = actor
        @role = role
        @api_client_name = api_client_name
        @expires_at = expires_at
      end

      private

      attr_reader :access_point_recording, :actor, :role, :api_client_name, :expires_at

      def perform
        return failure("Access point recording is required") if access_point_recording.nil?
        return failure("API keys aren't available here") if bound_api_name.blank?
        return failure("Access point recording does not allow API access") unless valid_access_point_recording?
        return failure("Actor is required") if actor.nil?
        return failure("Access role is required") if role.blank?
        return failure("API client name is required") if api_client_name.blank?
        return failure("Actor is not authorized to manage API access for this recording") unless access_management_policy.can_manage_recording?(access_point_recording)
        return failure("Requested API access role exceeds the manager's access") unless access_management_policy.can_assign_role?(access_point_recording, role)

        payload = nil

        ApiCredential.transaction do
          provision_result = ProvisionApiClient.call(
            access_point_recording: access_point_recording,
            manager_actor: actor,
            role: role,
            name: api_client_name,
            expires_at: expires_at
          )

          raise RecordingStudioApi::Error, provision_result.error if provision_result.failure?

          payload = provision_result.value.merge(
            root_recording: root_recording,
            access_point_recording: access_point_recording,
            access_recording: provision_result.value.fetch(:access_recording)
          )
        end

        success(payload)
      rescue ActiveRecord::ActiveRecordError, RecordingStudioApi::Error => e
        failure(e)
      end

      def bound_api_name
        return @bound_api_name if defined?(@bound_api_name)

        root = access_point_recording&.root_recording_or_self
        @bound_api_name = root && RecordingStudioApi.configuration.api_for_root_type(root.recordable_type)&.name
      end

      def valid_access_point_recording?
        return false unless RecordingStudioApi.api_access_point_recordable_types(api: bound_api_name).include?(access_point_recording.recordable_type)

        RecordingStudio.parent_allowed?(
          child_type: "RecordingStudio::Access",
          parent_recording: access_point_recording
        )
      end

      def root_recording
        access_point_recording.root_recording_or_self
      end

      def service_args
        {
          access_point_recording_id: access_point_recording&.id,
          actor_id: actor&.id,
          actor_type: actor&.class&.name,
          role: role,
          api_client_name: api_client_name,
          expires_at: expires_at,
          api_key: bound_api_name
        }
      end

      def access_management_policy
        @access_management_policy ||= RecordingStudioApi::AccessManagementPolicy.new(actor: actor)
      end
    end
  end
end