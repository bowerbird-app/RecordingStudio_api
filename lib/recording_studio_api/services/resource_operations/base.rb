# frozen_string_literal: true

module RecordingStudioApi
  module Services
    module ResourceOperations
      def self.trashable_type?(recordable_type)
        RecordingStudio.capability_enabled?(:trashable, for: recordable_type)
      end

      class Base
        class << self
          def call(context)
            new(context).call
          end
        end

        def initialize(context)
          @context = context
        end

        private

        attr_reader :context

        def recording
          context.recording
        end

        def recordable_type
          context.recordable_type
        end

        def resource_name
          context.resource_name
        end

        def params
          context.params
        end

        def scoped_recordings
          context.scoped_recordings
        end

        def root_recording
          context.root_recording
        end

        def api_version
          context.api_version
        end

        def api_key
          context.api_key
        end

        def api_client
          context.api_client
        end

        # API-client requests keep `api_client.id` and `client:<id>`.
        # An in-process grant with only an actor uses `actor:<Type>:<id>`
        # for both the idempotency client slot and the pagination scope.
        def idempotency_client_id
          RecordingStudioApi::Idempotency.client_id(api_client: api_client, actor: access_grant.actor)
        end

        def pagination_scope_key
          client = api_client
          return "client:#{client.id}" if client

          actor_scope_key
        end

        def credential
          context.credential
        end

        def access_grant
          context.access_grant || RecordingStudioApi::AccessGrant.new(
            api_client: api_client,
            credential: credential,
            access_recording: context.access_recording,
            root_recording: root_recording
          )
        end

        def access_scope_recording
          access_grant.scope_recording || root_recording
        end

        def serialize_recording(target_recording, context: nil)
          RecordingStudioApi::Serializers::ResourceRecordingSerializer.call(
            target_recording,
            version: api_version,
            api: api_key,
            context: context
          )
        end

        def relationship_context_for(recordings, batch: false)
          RecordingStudioApi::RelationshipContext.for(
            recordings: recordings,
            include_values: params[:include],
            scoped_recordings: context.scoped_recordings_source,
            api_key: api_key,
            api_version: api_version,
            access_grant: access_grant,
            params: params,
            batch: batch
          )
        end

        def resource_attributes
          payload = request_payload
          if payload.key?("attributes") || payload.key?(:attributes)
            raise RecordingStudioApi::InvalidActionInputError.new(
              "The attributes envelope is no longer supported; send writable fields at the request body root",
              details: [
                {
                  attribute: :attributes,
                  message: "is not supported",
                  full_message: "Attributes is not supported",
                  type: :unsupported
                }
              ]
            )
          end

          normalized = payload.respond_to?(:to_h) ? payload.to_h : {}
          symbolized = normalized.respond_to?(:deep_symbolize_keys) ? normalized.deep_symbolize_keys : {}
          symbolized.slice(*allowed_attribute_keys)
        end

        def request_payload
          RecordingStudioApi::RequestPayload.call(context)
        end

        def allowed_attribute_keys
          registration = RecordingStudioApi.recordable_registration_for(recordable_type, api: api_key)
          Array(registration&.writable_attributes).map(&:to_sym)
        end

        def mutable_attribute_keys
          registration = RecordingStudioApi.recordable_registration_for(recordable_type, api: api_key)
          allowed_attribute_keys - Array(registration&.immutable_fields).map(&:to_sym)
        end

        def parent_recording_for_create
          return context.parent_recording if context.parent_recording
          return parent_recording_from_server if server_picks_create_parent?

          parent_id = request_payload["parent_id"] || request_payload[:parent_id]
          if parent_id.blank?
            return access_scope_recording if root_recordable_type?

            raise RecordingStudioApi::InvalidActionInputError.new(
              "parent_id is required for #{public_recordable_name}",
              details: [
                {
                  attribute: :parent_id,
                  message: "is required",
                  full_message: "Parent is required",
                  type: :blank
                }
              ]
            )
          end

          parent_recording = scoped_recordings.find_by(id: parent_id)
          raise RecordingStudioApi::NotFoundError, "We couldn't find that parent, or you don't have access to it." if parent_recording.nil?

          parent_recording
        end

        def server_picks_create_parent?
          RecordingStudioApi.server_create_parent?(recordable_type, api: api_key)
        end

        def parent_recording_from_server
          registration = RecordingStudioApi.recordable_registration_for(recordable_type, api: api_key)
          resolver = registration&.parent_resolver
          unless resolver.respond_to?(:call)
            raise RecordingStudioApi::ConfigurationError,
                  "parent_resolver is required when create_parent is :server for #{public_recordable_name}"
          end

          candidate = resolver.call(context)
          return if parent_candidate_id(candidate).blank?

          parent = parent_inside_scope(candidate)
          raise RecordingStudioApi::NotFoundError, "We couldn't find that parent, or you don't have access to it." if parent.nil?

          parent
        end

        def parent_inside_scope(candidate)
          parent = scoped_recordings.find_by(id: parent_candidate_id(candidate))
          return if parent.nil?
          return if outside_grant_root?(parent)

          parent
        end

        def parent_candidate_id(candidate)
          return if candidate.nil?
          return candidate unless candidate.respond_to?(:id)

          candidate.id
        end

        def outside_grant_root?(parent)
          root = root_recording
          return false if root.nil?
          return false if parent.id == root.id

          root_id = parent.root_recording_id if parent.respond_to?(:root_recording_id)
          root_id.present? && root_id != root.id
        end

        def public_recordable_name
          RecordingStudioApi.recordable_registration_for(recordable_type, api: api_key)&.public_name || recordable_type
        end

        def root_recordable_type?
          RecordingStudio::RecordableDeclarations.root_allowed?(recordable_type)
        end

        def authorize_access!(target_recording, role:, include_trashed: false)
          access_grant.authorize!(recording: target_recording, role: role, include_trashed: include_trashed)
        end

        def write_actor
          access_grant.actor || api_client
        end

        def write_impersonator
          client = api_client
          actor = write_actor
          return if client.nil? || actor.nil?
          return if client.class.table_name == actor.class.table_name && client.id == actor.id

          client
        end

        def assert_index_enabled!
          registration = RecordingStudioApi.recordable_registration_for(recordable_type, api: api_key)
          return if registration&.supports_operation?(:index)

          raise RecordingStudioApi::UnsupportedActionError, "index is not enabled for #{recordable_type}"
        end

        def actor_scope_key
          identity = actor_identity
          raise RecordingStudioApi::AuthorizationError, RecordingStudioApi::AuthorizationError::MISSING_REQUEST_PRINCIPAL if identity.blank?

          "actor:#{identity}"
        end

        def actor_identity
          actor = access_grant.actor
          return if actor.blank?

          type_name = actor_type_name(actor)
          identifier = actor.id if actor.respond_to?(:id)
          return if type_name.blank? || identifier.blank?

          "#{type_name}:#{identifier}"
        end

        def actor_type_name(actor)
          klass = actor.class
          return klass.polymorphic_name if klass.respond_to?(:polymorphic_name)

          klass.name
        end

        def serialize_delete_result(serialized_recording, deleted_via:)
          serialized_recording.merge(
            deleted: true,
            deleted_via: deleted_via
          )
        end
      end
    end
  end
end