# frozen_string_literal: true

module RecordingStudioApi
  ActionContext = Data.define(
    :recording,
    :api_client,
    :credential,
    :access_recording,
    :access_grant,
    :root_recording,
    :params,
    :progress_reporter,
    :id,
    :recordable_type,
    :idempotency_key,
    :public_target
  ) do
    include ProgressReporting
    include AuthorizedBy::Context

    def initialize(
      recording:,
      api_client:,
      credential:,
      access_recording:,
      access_grant:,
      root_recording:,
      params:,
      progress_reporter: nil,
      id: nil,
      recordable_type: nil,
      idempotency_key: nil,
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

    def actor
      access_grant&.actor
    end
  end
end
