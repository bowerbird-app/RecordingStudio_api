# frozen_string_literal: true

module RecordingStudioApi
  # A token is usable only for the API bound to its access point's root type,
  # and only while the human who owns the client can still open that root.
  module CredentialBinding
    module_function

    def allow?(credential, api_name, root_recording: nil)
      client = credential&.api_client
      return false if client.nil?

      api = RecordingStudioApi.configuration.fetch_api(api_name)
      bound_type = api.root_type.to_s
      return false if bound_type.blank?

      root = root_recording || root_for(credential)
      return false if root.nil?
      return false if root.respond_to?(:kept?) && !root.kept?
      return false unless root.recordable_type.to_s == bound_type

      access_point = credential.effective_access_recording&.parent_recording
      return false if access_point.nil?
      return false unless access_point.root_recording_or_self&.id == root.id

      owner = human_owner(credential, client)
      return false if owner.nil?

      RecordingStudioAccessible.authorized?(
        actor: owner,
        recording: root,
        role: RecordingStudioApi.configuration.access_management_view_role
      )
    rescue RecordingStudioApi::ConfigurationError
      false
    end

    def root_for(credential)
      credential.effective_access_recording&.root_recording
    end

    # API keys store the person on the client. Delegated OAuth stores that
    # person on the authorization. A client-credentials stand-in can hide the
    # API client, so the stored client is the fallback.
    def human_owner(credential, client)
      if credential.respond_to?(:oauth_authorization) && credential.oauth_authorization.present?
        user = AuthorizedBy.actor_for(credential: credential)
        return user if user.present?
      end

      owner_of(client) || owner_of(stored_api_client(credential, client))
    end

    def owner_of(client)
      return unless client.respond_to?(:owner)

      client.owner
    end

    def stored_api_client(credential, client)
      target = credential.respond_to?(:__getobj__) ? credential.__getobj__ : credential
      stored = target.api_client if target.respond_to?(:api_client)
      stored unless stored.equal?(client)
    end
  end
end
