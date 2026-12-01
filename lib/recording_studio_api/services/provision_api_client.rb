# frozen_string_literal: true

require "securerandom"

module RecordingStudioApi
  module Services
    class ProvisionApiClient < RecordingStudio::Services::BaseService
      include RedactsHookSecrets

      def initialize(name:, access_recording: nil, access_point_recording: nil, manager_actor: nil, role: nil, expires_at: nil)
        @access_recording = access_recording
        @access_point_recording = access_point_recording
        @manager_actor = manager_actor
        @role = role
        @name = name
        @expires_at = expires_at
      end

      private

      attr_reader :access_recording, :access_point_recording, :manager_actor, :role, :name, :expires_at

      def perform
        error = creation_error
        return failure(error) if error

        token = Token.generate
        payload = nil

        ApiCredential.transaction do
          api_client = create_api_client!
          client_access_recording = create_client_access_recording!(api_client)
          api_client.update_columns(access_recording_id: client_access_recording.id, updated_at: Time.current)
          api_client.association(:access_recording).reset

          recording = RecordingStudio.record!(
            action: "created",
            recordable: api_client,
            root_recording: client_access_recording.root_recording,
            parent_recording: client_access_recording,
            actor: api_client
          ).recording

          credential = ApiCredential.create!(
            api_client: api_client,
            access_recording: client_access_recording,
            token_public_id: token.fetch(:public_id),
            token_digest: token.fetch(:digest),
            token_prefix: token.fetch(:prefix),
            expires_at: resolved_expiry
          )

          RecordingStudio.record!(
            action: "created",
            recordable: credential,
            root_recording: recording.root_recording,
            parent_recording: recording,
            actor: api_client
          )

          payload = {
            api_client: api_client,
            credential: credential,
            recording: recording,
            access_recording: client_access_recording,
            token: token.fetch(:token)
          }
        end

        success(payload)
      rescue ActiveRecord::ActiveRecordError, RecordingStudioApi::Error => e
        failure(e)
      end

      def create_api_client!
        ApiClient.create!(
          id: SecureRandom.uuid,
          name: name,
          api_key: resolved_api_key,
          owner: resolved_manager_actor
        )
      end

      def create_client_access_recording!(api_client)
        result = RecordingStudioAccessible.grant_access(
          recording: resolved_access_point_recording,
          actor: api_client,
          role: resolved_role,
          manager_actor: resolved_manager_actor
        )

        raise RecordingStudioApi::Error, result.error if result.failure?

        result.value
      end

      def resolved_access_point_recording
        @resolved_access_point_recording ||= access_point_recording || access_recording&.parent_recording
      end

      def resolved_manager_actor
        @resolved_manager_actor ||= manager_actor || access_recording&.recordable&.try(:actor)
      end

      def resolved_role
        @resolved_role ||= role.to_s.presence || access_recording&.recordable&.try(:role).to_s.presence
      end

      def access_management_policy
        @access_management_policy ||= RecordingStudioApi::AccessManagementPolicy.new(actor: resolved_manager_actor)
      end

      def resolved_api_key
        return @resolved_api_key if defined?(@resolved_api_key)

        root = resolved_access_point_recording&.root_recording_or_self
        @resolved_api_key = root && RecordingStudioApi.configuration.api_for_root_type(root.recordable_type)&.name
      end

      def valid_access_point_recording?
        return false unless RecordingStudioApi.api_access_point_recordable_types(api: resolved_api_key).include?(resolved_access_point_recording.recordable_type)

        RecordingStudio.parent_allowed?(
          child_type: "RecordingStudio::Access",
          parent_recording: resolved_access_point_recording
        )
      end

      def service_args
        {
          access_recording_id: access_recording&.id,
          access_point_recording_id: access_point_recording&.id,
          manager_actor_id: manager_actor&.id,
          manager_actor_type: manager_actor&.class&.name,
          role: role,
          name: name,
          expires_at: expires_at,
          api_key: resolved_api_key
        }
      end

      def creation_error
        return "Access point recording is required" if resolved_access_point_recording.nil?
        return "API keys aren't available here" if resolved_api_key.blank?
        return "Access point recording does not allow API access" unless valid_access_point_recording?
        return "Manager actor is required" if resolved_manager_actor.nil?
        return "Access role is required" if resolved_role.blank?
        return "API client name is required" if name.blank?
        return "Access recording must point to RecordingStudio::Access" if access_recording.present? && access_recording.recordable_type != "RecordingStudio::Access"
        return "Not authorized to manage access" unless access_management_policy.can_manage_recording?(resolved_access_point_recording)
        return "The owner needs access here" unless owner_can_open_root?
        return "Requested API access role exceeds the manager's access" unless access_management_policy.can_assign_role?(resolved_access_point_recording, resolved_role)

        nil
      end

      def owner_can_open_root?
        CredentialBinding.owner_can_open?(resolved_manager_actor, resolved_access_point_recording.root_recording_or_self)
      end

      def resolved_expiry
        return expires_at if expires_at.present?

        ttl = RecordingStudioApi::ApiRuntimePolicy.for(resolved_api_key).credential_ttl
        ttl.present? ? Time.current + ttl : nil
      end
    end
  end
end
