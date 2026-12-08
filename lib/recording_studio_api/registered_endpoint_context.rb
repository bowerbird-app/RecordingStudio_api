# frozen_string_literal: true

module RecordingStudioApi
  RegisteredEndpointContext = Data.define(
    :api_client,
    :credential,
    :access_recording,
    :access_grant,
    :root_recording,
    :params,
    :progress_reporter,
    :recording,
    :public_target
  ) do
    include ProgressReporting
    include AuthorizedBy::Context

    def initialize(
      api_client:,
      credential:,
      access_recording:,
      access_grant:,
      root_recording:,
      params:,
      progress_reporter: nil,
      recording: nil,
      public_target: false
    )
      super
    end

    def public_target?
      public_target == true
    end

    def api_key
      api_client&.api_key.presence || "public"
    end
  end
end
