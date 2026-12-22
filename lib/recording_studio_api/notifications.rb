# frozen_string_literal: true

begin
  require "recording_studio_notifications"
rescue LoadError
  nil
end

module RecordingStudioApi
  module Notifications
    MINIMUM_VERSION = "0.32.0"
    TYPE_KEY = :api_server_error
    WINDOW_SECONDS = 900
    PARAMS = %i[api method path status].freeze

    def self.ensure_supported_version!
      return unless defined?(::RecordingStudioNotifications::VERSION)

      loaded = Gem::Version.new(::RecordingStudioNotifications::VERSION.to_s)
      return if loaded >= Gem::Version.new(MINIMUM_VERSION)

      raise ConfigurationError,
            "recording_studio_notifications #{MINIMUM_VERSION} or newer is required (loaded #{::RecordingStudioNotifications::VERSION})"
    end

    ensure_supported_version!

    module_function

    # rubocop:disable Naming/PredicateMethod
    def available?
      defined?(::RecordingStudioNotifications) &&
        ::RecordingStudioNotifications.respond_to?(:notify_admin) &&
        defined?(::RecordingStudioNotifications::VERSION) &&
        Gem::Version.new(::RecordingStudioNotifications::VERSION.to_s) >= Gem::Version.new(MINIMUM_VERSION)
    end

    def register!
      return false unless available?

      ::RecordingStudioNotifications.register_notification_type(
        TYPE_KEY,
        label_key: "recording_studio_api.notifications.api_server_error.label",
        description_key: "recording_studio_api.notifications.api_server_error.description",
        title_key: "recording_studio_api.notifications.api_server_error.title",
        body_key: "recording_studio_api.notifications.api_server_error.body",
        trigger_key: "recording_studio_api.notifications.api_server_error.trigger",
        params: PARAMS,
        sample_params: {
          api: "public",
          method: "GET",
          path: "/pages/:id",
          status: "500"
        },
        audience: :admin,
        scope: :root,
        category: :system,
        icon: :exclamation_triangle,
        default_channels: [:in_app],
        available_channels: [:in_app]
      )
      true
    end
    # rubocop:enable Naming/PredicateMethod
  end
end
