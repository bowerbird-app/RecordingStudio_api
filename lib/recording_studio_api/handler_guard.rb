# frozen_string_literal: true

module RecordingStudioApi
  # Scope and authorize a recording before a caller runs the handler.
  class HandlerGuard
    Result = Data.define(:recording, :parent_recording, :public_target) do
      def initialize(recording:, parent_recording:, public_target: false)
        super
      end

      def public_target?
        public_target == true
      end
    end
    MISSING = "We couldn't find that item, or you don't have access to it."
    SCOPED_RESOURCE_ACTIONS = %i[show update destroy].freeze

    class << self
      def resource!(access_grant:, recordable_type:, action_name:, id:, registration:)
        action = action_name.to_sym
        return empty_result if HandlerScope.resource_opt_out?(registration.owns_scoping?, action) || !SCOPED_RESOURCE_ACTIONS.include?(action)

        role = HandlerScope.resource_role(action)
        if registration.owns_scoping?
          authorize_recording!(access_grant, access_grant.scope_recording, role, false)
          return empty_result
        end

        include_trashed = include_trashed?(registration, role: role)
        recording = find_recording!(access_grant:, id:, recordable_type:, include_trashed:)
        authorize_recording!(access_grant, recording, role, include_trashed)
        result_for(recording)
      end

      def capability!(access_grant:, api_client:, recordable_type:, action:, id:, registration:, before_authorize: nil, api: nil, &)
        grant_api!(access_grant, api)
        source = registration || action
        # An owns_scoping read yields nil and returns. The handler owns scoping.
        # Lookup, before_authorize, and authorize! do not run. The block still runs.
        if source.owns_scoping? && dispatch_read?(action, recording: nil, api_client:, access_grant:)
          yield nil if block_given?
          return empty_result
        end

        if source.owns_scoping? && action.http_verb.to_sym != :get
          role = action_role(action, recording: nil, api_client:, access_grant:)
          authorize_recording!(access_grant, access_grant.scope_recording, role, false)
          yield nil if block_given?
          return empty_result
        end

        if public_published_target?(source)
          return public_published_capability!(
            access_grant:, api_client:, recordable_type:, action:, id:, api:, before_authorize:, &
          )
        end

        include_trashed = include_trashed_for?(
          source:,
          action:,
          access_grant:,
          api_client:,
          recordable_type:,
          id:
        )
        recording = find_recording!(access_grant:, id:, recordable_type:, include_trashed:)
        role = action_role(action, recording:, api_client:, access_grant:)
        disabled_action = disabled_action_error(before_authorize, recording)
        authorize_recording!(access_grant, recording, role, include_trashed)
        raise disabled_action if disabled_action

        yield recording if block_given?
        result_for(recording)
      end

      def endpoint!(access_grant:, endpoint:, id:, api: nil)
        grant_api!(access_grant, api)
        return authorize_unscoped_endpoint!(access_grant, endpoint) unless endpoint.scopes_recording?
        return empty_result if HandlerScope.endpoint_opt_out?(endpoint)
        return authorize_unscoped_endpoint!(access_grant, endpoint) if endpoint.owns_scoping? && endpoint.http_verb != :get

        return public_published_endpoint!(access_grant:, endpoint:, id:, api:) if endpoint.public_published_target?

        role = endpoint.authorization_role
        include_trashed = include_trashed?(endpoint, role: role)
        recording = find_recording!(
          access_grant:,
          id:,
          recordable_type: endpoint.recordable_type,
          include_trashed:
        )
        authorize_recording!(access_grant, recording, role, include_trashed)
        result_for(recording)
      end

      def resolve_target!(access_grant:, id:, recordable_type:, include_trashed: false, target: nil, api: nil)
        resolved_api = grant_api!(access_grant, api)
        mode = HandlerScope.target_mode(target, name: "resolve_target!")
        if mode == HandlerScope::PUBLIC_PUBLISHED_TARGET
          raise ConfigurationError, "target: :public_published cannot be combined with include_trashed for resolve_target!" if include_trashed

          recording, public_target = lookup_public_or_scoped!(
            access_grant:,
            id:,
            recordable_type:,
            api: resolved_api
          )
          return result_for(recording, public_target:)
        end

        result_for(find_recording!(access_grant:, id:, recordable_type:, include_trashed:))
      end

      private

      def disabled_action_error(check, recording)
        return if check.nil?

        check.call(recording)
        nil
      rescue UnsupportedActionError => e
        e
      end

      def include_trashed_for?(source:, action:, access_grant:, api_client:, recordable_type:, id:)
        return include_trashed?(source, role: nil) if source.trashed_semantics.nil?
        return false unless source.include_trashed

        candidate = find_recording!(access_grant:, id:, recordable_type:, include_trashed: true)
        include_trashed?(
          source,
          role: action_role(action, recording: candidate, api_client:, access_grant:)
        )
      end

      def dispatch_read?(action, recording:, api_client:, access_grant:)
        HandlerScope.dispatch_read?(
          action: action,
          role: action_role(action, recording:, api_client:, access_grant:)
        )
      end

      def action_role(action, recording:, api_client:, access_grant:)
        RecordingStudioApi.configuration.capability_action_role_for(
          action: action,
          recording: recording,
          api_client: api_client,
          access_grant: access_grant
        )
      end

      def include_trashed?(source, role:)
        HandlerScope.dispatch_include_trashed?(
          include_trashed: source.include_trashed,
          trashed_semantics: source.trashed_semantics,
          role: role
        )
      end

      def find_recording!(access_grant:, id:, recordable_type:, include_trashed:)
        if id.blank?
          api = access_grant.api_client&.api_key.presence || :public
          raise NotFoundError, ScopedRecording.missing_message(recordable_type, api: api)
        end

        ScopedRecording.find!(
          access_grant: access_grant,
          id: id,
          recordable_type: recordable_type,
          include_trashed: include_trashed
        )
      end

      def authorize_recording!(access_grant, recording, role, include_trashed)
        return if role.nil?

        access_grant.authorize!(
          recording: recording,
          role: role,
          include_trashed: include_trashed
        )
      end

      def authorize_unscoped_endpoint!(access_grant, endpoint)
        authorize_recording!(
          access_grant,
          access_grant.scope_recording,
          endpoint.authorization_role,
          false
        )
        empty_result
      end

      def empty_result
        Result.new(recording: nil, parent_recording: nil)
      end

      def result_for(recording, public_target: false)
        Result.new(recording: recording, parent_recording: nil, public_target: public_target)
      end

      def public_published_target?(source)
        source.respond_to?(:public_published_target?) && source.public_published_target?
      end

      def public_published_capability!(access_grant:, api_client:, recordable_type:, action:, id:, api:, before_authorize:)
        result = resolve_target!(
          access_grant:,
          id:,
          recordable_type:,
          target: :public_published,
          api: api
        )
        recording = result.recording
        role = action_role(action, recording:, api_client:, access_grant:)
        disabled_action = disabled_action_error(before_authorize, recording)
        authorize_recording!(access_grant, authorization_subject(access_grant, result), role, false)
        raise disabled_action if disabled_action

        yield recording, result.public_target? if block_given?
        result
      end

      def public_published_endpoint!(access_grant:, endpoint:, id:, api:)
        result = resolve_target!(
          access_grant:,
          id:,
          recordable_type: endpoint.recordable_type,
          target: :public_published,
          api: api
        )
        authorize_recording!(access_grant, authorization_subject(access_grant, result), endpoint.authorization_role, false)
        result
      end

      def authorization_subject(access_grant, result)
        return access_grant.scope_recording if result.public_target?

        result.recording
      end

      def lookup_public_or_scoped!(access_grant:, id:, recordable_type:, api:)
        return [find_recording!(access_grant:, id:, recordable_type:, include_trashed: false), false] if id.blank? || in_caller_scope?(access_grant, id)

        [load_public_published!(id:, recordable_type:, api:), true]
      end

      def in_caller_scope?(access_grant, id)
        access_grant.accessible_recordings(include_trashed: true).exists?(id: id)
      end

      def load_public_published!(id:, recordable_type:, api:)
        recording = RecordingStudio::Recording.unscoped.find_by(id: id)
        refuse_public_target! unless readable_public_target?(recording, recordable_type, api)

        seal_cross_root_target!(recording)
      end

      def readable_public_target?(recording, recordable_type, api)
        return false if recording.nil?
        return false unless recording.recordable_type.to_s == recordable_type.to_s
        return false if trashed_target?(recording)

        check = RecordingStudioApi.public_target_check_for(recordable_type, api: api)
        return false if check.nil?

        public_target_check_passes?(check, recording)
      end

      def public_target_check_passes?(check, recording)
        return true if check.call(recording)

        false
      rescue StandardError => e
        log_public_target_check_error(e)
        false
      end

      def log_public_target_check_error(error)
        return unless defined?(Rails) && Rails.respond_to?(:logger) && Rails.logger

        Rails.logger.warn("[RecordingStudioApi] public target check failed: #{error.class}")
      end

      def trashed_target?(recording)
        table = recording.class.table_name
        kept = recording.class.unscoped.where(id: recording.id).where(RecordingStudio.kept_sql(table))
        !kept.exists?
      end

      def seal_cross_root_target!(recording)
        recording.readonly!
        recordable = recording.recordable if recording.respond_to?(:recordable)
        recordable.readonly! if recordable.respond_to?(:readonly!)
        recording
      end

      def refuse_public_target!
        raise NotFoundError, MISSING
      end

      def grant_api!(access_grant, api)
        grant_api = RecordingStudioApi.configuration.canonical_api_name(access_grant.api_client&.api_key.presence || :public)
        return grant_api if api.nil?

        requested = RecordingStudioApi.configuration.canonical_api_name(api)
        return grant_api if requested == grant_api

        raise ArgumentError, "api #{requested} does not match the access grant api #{grant_api}"
      end
    end
  end
end
