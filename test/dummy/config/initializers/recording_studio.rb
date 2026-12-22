# frozen_string_literal: true

RecordingStudio.configure do |config|
  # Host app recordables; addon engines append their own internal recordables.
  config.recordable_types = [ "Workspace", "Folder", "Page", "AdminRoot", "AdminSection", "AdminHomeWidget" ]
  config.require_recordable_declarations = true
  config.app_name = "API Demo" if config.respond_to?(:app_name=)

  # Actor resolver for events when no actor is explicitly supplied
  config.actor = -> { Current.actor }

  # Writes fail closed without this callback. Missing authorizer raises
  # AuthorizationError; missing actor raises ActorRequired. Check the actor
  # and the action. Users and API clients both write. The dummy does not set
  # allow_unauthorized_writes.
  config.authorize_write = lambda { |actor:, action:, **|
    actor.is_a?(ActiveRecord::Base) && action.to_s.strip.present?
  }

  # Emit ActiveSupport::Notifications events
  config.event_notifications_enabled = true

  # Idempotency behavior for log_event!
  config.idempotency_mode = :return_existing # or :raise

  # Recordable duplication strategy for revisions
  config.recordable_dup_strategy = :dup

  # Built-in capabilities remain disabled until you opt a recordable type into
  # them by including the relevant RecordingStudio capability module.
  config.enable_capability(:accessible, on: "Workspace")
  config.enable_capability(:accessible, on: "Folder")
  config.enable_capability(:accessible, on: "Page")
  config.enable_capability(:accessible, on: "AdminRoot")
  config.enable_capability(:api_access_point, on: "Workspace")
  config.enable_capability(:api_access_point, on: "Folder")
  config.enable_capability(:api_access_point, on: "AdminRoot")
  config.enable_capability(:movable, on: "Folder")
  config.enable_capability(:trashable, on: "Folder")
end

RecordingStudio::Labels.register_formatter(
  "RecordingStudio::Access",
  name: lambda do |access|
    actor = access.respond_to?(:actor) ? access.actor : nil
    actor_email = actor&.respond_to?(:email) ? actor.email.to_s.squish : ""
    role_label = access.respond_to?(:role) ? access.role.to_s.humanize : ""

    if role_label.present? && actor_email.present?
      "#{role_label} for #{actor_email}"
    elsif role_label.present?
      role_label
    else
      nil
    end
  end
)
