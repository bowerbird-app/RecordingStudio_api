# frozen_string_literal: true

require "date"
require "rubygems/version"

require_relative "action_input_contract"
require_relative "handler_scope"
require_relative "record_response_schema"
require_relative "ui_widget_id"

module RecordingStudioApi
  class ActionRegistration
    ALLOWED_HTTP_VERBS = %i[get post patch put delete].freeze
    ALLOWED_SCOPES = %i[collection resource member].freeze

    attr_reader :name, :capability, :version, :version_notes, :deprecation, :http_verb, :handler, :serializer, :scope, :openapi, :input_contract, :required_role, :ui, :include_trashed, :owns_scoping, :trashed_semantics, :creates, :parent, :sensitive, :returns, :target

    def initialize(name:, capability:, http_verb:, handler:, version: nil, version_notes: nil, deprecation: nil, serializer: nil, scope: :member, openapi: nil, input_contract: nil, required_role: nil, **options)
      @name = name.to_s
      @returns = RecordResponseSchema.coerce(options.delete(:returns), name: @name)
      @capability = capability&.to_sym
      @version = normalize_version(version)
      @version_notes = normalize_version_notes(version_notes)
      @deprecation = normalize_deprecation(deprecation)
      @http_verb = http_verb.to_sym
      @handler = handler
      @serializer = serializer
      @scope = scope.to_sym
      @openapi = normalize_openapi(openapi)
      @per_type_openapi = options.delete(:openapi_for)
      @input_contract = normalize_input_contract(input_contract)
      @per_type_input_contract = options.delete(:input_contract_for)
      @required_role = normalize_required_role(required_role)
      @include_trashed = HandlerScope.flag(options.delete(:include_trashed) { false }, name: :include_trashed)
      @owns_scoping = HandlerScope.flag(options.delete(:owns_scoping) { false }, name: :owns_scoping)
      @trashed_semantics = HandlerScope.trashed_semantics(options.delete(:trashed_semantics), name: @name)
      @ui = UiWidgetId.normalize(options.delete(:ui), name: name)
      @creates = HandlerScope.flag(options.delete(:creates) { false }, name: :creates)
      @parent = normalize_parent(options.delete(:parent))
      @sensitive = SensitiveFlag.boolean!(options.delete(:sensitive) { false }, name: name)
      @target = HandlerScope.target_mode(options.delete(:target), name: name)
      raise ArgumentError, "unknown keywords: #{options.keys.join(', ')}" if options.any?
    end

    # rubocop:disable-next Metrics/AbcSize, Metrics/CyclomaticComplexity
    def validate!
      raise ConfigurationError, "API action name is required" if name.blank?
      raise ConfigurationError, "Capability is required for #{name}" if capability.blank? && scope == :member
      raise ConfigurationError, "Handler is required for #{name}" unless handler.respond_to?(:call)
      raise ConfigurationError, "Unsupported HTTP verb #{http_verb} for #{name}" unless ALLOWED_HTTP_VERBS.include?(http_verb)
      raise ConfigurationError, "Unsupported scope #{scope} for #{name}" unless ALLOWED_SCOPES.include?(scope)
      raise ConfigurationError, "Serializer must respond to call for #{name}" if serializer && !serializer.respond_to?(:call)
      raise ConfigurationError, "OpenAPI metadata must be a hash for #{name}" unless openapi.is_a?(Hash)

      validate_openapi_for!
      validate_input_contract_for!
      raise ConfigurationError, "Input contract must be a RecordingStudioApi::ActionInputContract for #{name}" if input_contract && !input_contract.is_a?(ActionInputContract)
      raise ConfigurationError, "required_role must be one of: #{valid_access_roles.join(', ')} for #{name}" if required_role && !valid_access_roles.include?(required_role)

      validate_parent!
      validate_handler_scope!

      raise ConfigurationError, "version_notes must be a string or array of strings for #{name}" unless version_notes.is_a?(Array)
      raise ConfigurationError, "deprecation must be a hash for #{name}" unless deprecation.is_a?(Hash)
    end

    def validate_parent!
      return unless server_parent?
      return if creates?

      raise ConfigurationError, "parent: :server requires creates: true for #{name}"
    end

    def normalize_parent(value)
      return if value.nil?

      CreateParent.normalize(value, name: "parent for #{name}")
    end
    private :validate_parent!, :normalize_parent

    def validate_handler_scope!
      HandlerScope.assert_public_target!(
        name: name,
        target: target,
        owns_scoping: owns_scoping,
        include_trashed: include_trashed
      )
      HandlerScope.assert_trashed_semantics!(
        name: name,
        trashed_semantics: trashed_semantics,
        http_verb: http_verb,
        required_role: required_role,
        owns_scoping: owns_scoping
      )
      HandlerScope.assert_include_trashed!(name: name, http_verb: http_verb, action_name: name, trashed_semantics: trashed_semantics) if include_trashed
      HandlerScope.assert_read_opt_out!(name: name, http_verb: http_verb, required_role: required_role, action_name: name) if owns_scoping
    end

    def read_action?
      HandlerScope.real_read?(http_verb: http_verb, required_role: required_role, action_name: name)
    end

    def owns_scoping?
      owns_scoping
    end

    def public_published_target?
      target == HandlerScope::PUBLIC_PUBLISHED_TARGET
    end

    def creates?
      creates
    end

    def server_parent?
      CreateParent.server?(parent)
    end

    def input_contract_for(type)
      return if @per_type_input_contract.nil? || type.nil?

      raw = @per_type_input_contract.call(type: type)
      return if raw.nil?

      normalize_input_contract(raw)
    end

    def request_input_contract(type: nil)
      contract = input_contract_for(type) || input_contract
      return contract unless server_parent?

      contract&.without_field(:parent_id)
    end

    def applicable_to?(recordable_type)
      capability_enabled_for?(recordable_type)
    end

    def openapi_for(type: nil, action: nil)
      overlay = per_type_openapi_overlay(type: type, action: action)
      return openapi unless overlay.is_a?(Hash)

      present = overlay.each_with_object({}) do |(key, value), memo|
        next if value.nil?

        memo[key.to_sym] = value
      end
      return openapi if present.empty?

      openapi.merge(present)
    end

    def contribution_keys
      keys = [capability, name.to_sym].compact
      keys << :moveable if keys.include?(:movable)
      keys << :movable if keys.include?(:moveable)
      keys.uniq
    end

    def as_json(*)
      {
        name: name,
        action: capability,
        version: version.to_s,
        version_notes: version_notes,
        deprecation: deprecation,
        http_verb: http_verb,
        scope: scope,
        required_role: required_role,
        openapi: openapi,
        input_contract: input_contract&.as_json,
        ui: ui
      }
    end

    private

    def normalize_version(value)
      raw_version = value.nil? ? "1.0" : value.to_s.strip
      raise ConfigurationError, "API action version is required for #{name}" if raw_version.empty?

      Gem::Version.new(raw_version)
    rescue ArgumentError => e
      raise ConfigurationError, "Invalid API action version for #{name}: #{e.message}"
    end

    def normalize_version_notes(value)
      return [] if value.nil?

      notes = value.is_a?(Array) ? value : [value]
      notes.map do |note|
        normalized = note.to_s.strip
        raise ConfigurationError, "version_notes entries must be present for #{name}" if normalized.empty?

        normalized
      end
    end

    def normalize_deprecation(value)
      return {} if value.nil?
      raise ConfigurationError, "deprecation must be a hash for #{name}" unless value.respond_to?(:to_h)

      normalized = value.to_h.deep_symbolize_keys
      deprecated = normalized[:deprecated]
      removal_date = normalized[:removal_date]
      reason = normalized[:reason]

      raise ConfigurationError, "deprecation[:deprecated] must be true or false for #{name}" unless deprecated.nil? || deprecated == true || deprecated == false

      if removal_date.present?
        parsed_date = Date.iso8601(removal_date.to_s)
        normalized[:removal_date] = parsed_date.iso8601
      end

      if reason.present?
        normalized[:reason] = reason.to_s.strip
        raise ConfigurationError, "deprecation[:reason] must be present for #{name}" if normalized[:reason].empty?
      elsif normalized.key?(:reason)
        raise ConfigurationError, "deprecation[:reason] must be present for #{name}"
      end

      normalized.slice(:deprecated, :removal_date, :reason)
    rescue ArgumentError
      raise ConfigurationError, "Invalid deprecation metadata for #{name}: #{$ERROR_INFO.message}"
    end

    def capability_enabled_for?(recordable_type)
      return recordable_type.present? if capability.blank?
      return false if recordable_type.blank?
      return false unless defined?(RecordingStudio) && RecordingStudio.respond_to?(:capability_enabled?)

      RecordingStudio.capability_enabled?(capability, for: recordable_type)
    end

    def validate_openapi_for!
      return if @per_type_openapi.nil? || @per_type_openapi.respond_to?(:call)

      raise ConfigurationError, "openapi_for must respond to call for #{name}"
    end

    def validate_input_contract_for!
      return if @per_type_input_contract.nil? || @per_type_input_contract.respond_to?(:call)

      raise ConfigurationError, "input_contract_for must respond to call for #{name}"
    end

    def per_type_openapi_overlay(type:, action:)
      return unless @per_type_openapi.respond_to?(:call)
      return if type.nil?

      @per_type_openapi.call(type: type, action: action.presence || name)
    end

    def normalize_openapi(value)
      return {} if value.nil?
      return value.deep_symbolize_keys if value.respond_to?(:deep_symbolize_keys)

      value
    end

    def normalize_input_contract(value)
      return if value.nil?
      return value if value.is_a?(ActionInputContract)

      ActionInputContract.new(value)
    end

    def normalize_required_role(value)
      return :edit if value.nil? && scope == :member
      return if value.nil?

      value.to_s.strip.to_sym
    end

    def valid_access_roles
      RecordingStudio::AccessRoles::ORDER.keys.map(&:to_sym)
    end
  end
end
