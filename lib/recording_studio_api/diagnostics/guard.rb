# frozen_string_literal: true

module RecordingStudioApi
  module Diagnostics
    module Guard
      module_function

      def authorize!(context)
        admin_root = admin_root_recording
        deny_foreign_root!(context, admin_root)
        deny_without_view!(context, admin_root)
        admin_root
      end

      def admin_root_recording
        return unless defined?(RecordingStudioAccessible)

        RecordingStudioAccessible.admin_root
      rescue StandardError
        nil
      end
      private_class_method :admin_root_recording

      def deny_foreign_root!(context, admin_root)
        root = context.root_recording
        return if admin_root.present? && root.present? && admin_root.id == root.id

        raise RecordingStudioApi::NotFoundError, "Root was not found"
      end
      private_class_method :deny_foreign_root!

      def deny_without_view!(context, admin_root)
        actor = context.access_grant&.actor
        return if actor.present? && RecordingStudioAccessible.authorized?(
          actor: actor,
          recording: admin_root,
          role: :view
        )

        raise RecordingStudioApi::AuthorizationError,
              "API access grant is not authorized for this capability"
      end
      private_class_method :deny_without_view!
    end
  end
end
