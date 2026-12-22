# frozen_string_literal: true

module RecordingStudioApi
  class AdminCredentialsController < AdminController
    before_action :authorize_admin_api_management!
    before_action :load_credential

    def revoke
      @credential.revoke! if @credential.revoked_at.nil?

      redirect_to credentials_screen_path, notice: "API credential revoked."
    end

    private

    def authorize_admin_api_management!
      return if RecordingStudioAccessible.authorized?(
        actor: current_request_actor,
        recording: @admin_api_recording,
        role: RecordingStudioApi.configuration.access_management_edit_role
      )

      raise RecordingStudioApi::AuthorizationError, "API credential management requires higher access"
    end

    # This screen lists every credential for the named API. Workspace key
    # screens stay on the current workspace. An admin reviews the whole API.
    def credentials_screen_path
      RecordingStudioApi::Admin::NavigationUrlHelpers.credentials_screen_path(
        controller: self,
        api: @current_admin_api
      )
    end

    def load_credential
      @credential = RecordingStudioApi::ApiCredential
                    .joins(:api_client)
                    .where(api_client: { api_key: @current_admin_api.name })
                    .find(params[:id])
    end
  end
end
