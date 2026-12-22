# frozen_string_literal: true

require "recording_studio_api/admin/api_request_log_helpers"

module RecordingStudioApi
  class AdminErrorNotification
    SCREEN_KEY = :admin_api_requests
    SERVER_ERROR_STATUS = "server_error"

    def self.call(...)
      new(...).call
    end

    def initialize(api_key:, request_method:, request_path:, status_code:, error_class:)
      @api_key = api_key.to_s.presence || "public"
      @request_method = request_method.to_s
      @request_path = request_path.to_s
      @status_code = status_code
      @error_class = error_class.to_s.presence
    end

    def call
      return unless enabled?
      return unless server_error?
      return if emergency_disabled?

      dispatch
    rescue StandardError => e
      Rails.logger.warn("[RecordingStudioApi] admin error notification failed: #{e.class}: #{e.message}")
      nil
    end

    def self.requests_url(api_key:)
      new(
        api_key: api_key,
        request_method: "GET",
        request_path: "/",
        status_code: 500,
        error_class: nil
      ).requests_url
    end

    def requests_url
      return unless admin_screen_path_available?

      query = requests_query
      path = ::RecordingStudioAdmin.screen_path(SCREEN_KEY, **query)
      return path if path.present?

      ::RecordingStudioAdmin.screen_path(SCREEN_KEY, surface: admin_section_key, **query)
    end

    private

    def enabled?
      RecordingStudioApi.configuration.admin_error_notifications_enabled && Notifications.available?
    end

    def server_error?
      @status_code.to_i >= 500 || @error_class.present?
    end

    def emergency_disabled?
      return false unless @status_code.to_i == 503

      !ApiSetting.api_access_enabled?(api: @api_key)
    rescue StandardError
      false
    end

    def dispatch
      ::RecordingStudioNotifications.notify_admin(
        notification_type: Notifications::TYPE_KEY,
        idempotency_key: idempotency_key,
        params: notification_params,
        url: requests_url,
        metadata: notification_metadata
      )
    end

    def idempotency_key
      [
        Notifications::TYPE_KEY,
        Time.current.utc.to_i / Notifications::WINDOW_SECONDS,
        @api_key,
        @request_method,
        compacted_path,
        @status_code,
        @error_class
      ].compact.join(":")
    end

    def notification_params
      {
        api: @api_key,
        method: @request_method,
        path: compacted_path,
        status: status_label
      }
    end

    def notification_metadata
      {
        api: @api_key,
        request_method: @request_method,
        request_path: compacted_path,
        status_code: @status_code,
        error_class: @error_class
      }.compact
    end

    def compacted_path
      Admin::ApiRequestLogHelpers.compact_path(@request_path)
    end

    def status_label
      (@status_code.presence || @error_class || "500").to_s
    end

    def requests_query
      query = { status: SERVER_ERROR_STATUS }
      query[:api_key] = @api_key unless @api_key == "public"
      query
    end

    def admin_section_key
      @api_key == "public" ? :admin_api : :"admin_#{@api_key}_api"
    end

    def admin_screen_path_available?
      defined?(::RecordingStudioAdmin) && ::RecordingStudioAdmin.respond_to?(:screen_path)
    end
  end
end
