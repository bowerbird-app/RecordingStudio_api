# frozen_string_literal: true

require_relative "record_response_schema"

module RecordingStudioApi
  class Lookup
    Result = Data.define(:handler, :input_contract, :output_schema, :sensitive, :apis) do
      def initialize(handler:, input_contract:, output_schema:, sensitive:, apis:, contract_for: nil)
        @contract_for = contract_for
        super(handler:, input_contract:, output_schema:, sensitive:, apis:)
      end

      def input_contract_for(type)
        return if @contract_for.nil?

        @contract_for.call(type)
      end
    end

    def self.call(api: :public, recordable_type: nil, operation: nil, action: nil, endpoint: nil, version: nil)
      new(
        api: api,
        recordable_type: recordable_type,
        operation: operation,
        action: action,
        endpoint: endpoint,
        version: version
      ).call
    end

    def initialize(api:, recordable_type:, operation:, action:, endpoint:, version:)
      @api = api
      @recordable_type = recordable_type
      @operation = operation
      @action = action
      @endpoint = endpoint
      @version = version
    end

    def call
      kinds = [type_operation?, action_target?, endpoint_target?].count(true)
      raise ArgumentError, "lookup requires exactly one of operation, action, or endpoint" unless kinds == 1
      raise ArgumentError, "recordable_type is required when looking up an operation" if type_operation? && @recordable_type.blank?

      if type_operation?
        lookup_type_operation
      elsif action_target?
        lookup_capability_action
      else
        lookup_endpoint
      end
    end

    private

    def type_operation?
      !@operation.nil?
    end

    def action_target?
      !@action.nil?
    end

    def endpoint_target?
      !@endpoint.nil?
    end

    def lookup_type_operation
      operation = @operation.to_sym
      registration = RecordingStudioApi.recordable_registration_for(@recordable_type, api: @api)
      return unless registration&.supports_operation?(operation)

      handler = RecordingStudioApi.resource_handler(@recordable_type, operation, api: @api)
      handler ||= RecordingStudioApi.resource_action(operation, version: @version, api: @api)&.handler
      return unless handler

      Result.new(
        handler: handler,
        input_contract: dup_payload(type_operation_input_contract(registration, operation)),
        output_schema: dup_payload(type_operation_output_schema(operation)),
        sensitive: registration.sensitive_operation?(operation, api: @api),
        apis: apis_for { |api| type_operation_on?(api, operation) }
      )
    end

    def lookup_capability_action
      action = RecordingStudioApi.capability_action(@action, version: @version, api: @api)
      return unless action

      handler = RecordingStudioApi.resource_handler(@recordable_type, action.name, api: @api) if @recordable_type.present?
      handler ||= action.handler

      Result.new(
        handler: handler,
        input_contract: contract_fields(resolved_capability_contract(action)),
        output_schema: dup_payload(action_output_schema(action)),
        sensitive: action.sensitive,
        apis: apis_for { |api| RecordingStudioApi.capability_action(@action, version: @version, api: api) },
        contract_for: capability_contract_reader(action)
      )
    end

    def lookup_endpoint
      endpoint = RecordingStudioApi.registered_endpoint(@endpoint, api: @api)
      return unless endpoint

      Result.new(
        handler: endpoint.handler,
        input_contract: contract_fields(endpoint.input_contract),
        output_schema: dup_payload(endpoint_output_schema(endpoint)),
        sensitive: endpoint.sensitive,
        apis: apis_for { |api| RecordingStudioApi.registered_endpoint(@endpoint, api: api) }
      )
    end

    def type_operation_output_schema(operation)
      return Services::DocumentationCatalog.index_output_schema(@recordable_type, api: @api, filter_meta: true) if operation == :index

      Services::DocumentationCatalog.recording_schema(@recordable_type, api: @api)
    end

    def type_operation_on?(api, operation)
      RecordingStudioApi.recordable_registration_for(@recordable_type, api: api)&.supports_operation?(operation)
    end

    def apis_for(&)
      RecordingStudioApi.configuration.each_api.filter_map do |definition|
        name = definition.name.to_sym
        name if yield(name)
      end
    end

    def type_operation_input_contract(registration, operation)
      return {} unless %i[create update].include?(operation)

      names = Array(registration.writable_attributes).map(&:to_s)
      names -= Array(registration.immutable_fields).map(&:to_s) if operation == :update
      schema = Services::DocumentationCatalog.attributes_schema_for(
        @recordable_type,
        mutable: operation == :update,
        api: @api
      )
      properties = Hash(schema[:properties]).transform_keys { |key| key.to_s.to_sym }
      required_names = create_required_names(registration, operation)

      names.to_h do |name|
        [name.to_sym, write_field_contract(name, properties[name.to_sym], required_names)]
      end
    end

    def create_required_names(registration, operation)
      return [] unless operation == :create

      details = registration.openapi&.dig(:details_schema)
      return [] unless details.is_a?(Hash)

      Array(details[:required] || details["required"]).map(&:to_s)
    end

    def write_field_contract(name, overlay, required_names)
      required = required_names.include?(name)
      field = {
        type: :string,
        required: required,
        allow_blank: !required
      }
      return field unless overlay.is_a?(Hash)

      overlay = overlay.deep_dup.deep_symbolize_keys
      field[:type] = Services::DocumentationCatalog.contract_type_for(overlay[:type]) if overlay[:type]
      field[:enum] = overlay[:enum] if overlay[:enum].is_a?(Array)
      field[:items] = overlay[:items] if overlay[:items]
      field[:properties] = overlay[:properties] if overlay[:properties]
      min_length = overlay[:minLength]
      field[:allow_blank] = false if min_length.is_a?(Numeric) && min_length >= 1
      field
    end

    def resolved_capability_contract(action)
      return action.input_contract unless @recordable_type.present?

      per_type_contract(action, @recordable_type) || action.input_contract
    end

    def per_type_contract(action, type)
      return unless action.respond_to?(:input_contract_for)

      action.input_contract_for(type)
    end

    def capability_contract_reader(action)
      lambda do |type|
        contract = per_type_contract(action, type)
        return if contract.nil?

        contract_fields(contract)
      end
    end

    def contract_fields(contract)
      return {} unless contract

      payload = contract.as_json
      fields = payload.is_a?(Hash) ? payload[:fields] || payload["fields"] : nil
      dup_payload(fields)
    end

    def dup_payload(value)
      copied = value.nil? ? {} : value.deep_dup
      copied.freeze if copied.respond_to?(:freeze)
      copied
    end

    def action_output_schema(action)
      RecordResponseSchema.schema(
        openapi: action_openapi_for_schema(action),
        returns: registration_returns(action),
        recordable_type: @recordable_type,
        api: @api
      )
    end

    def endpoint_output_schema(endpoint)
      RecordResponseSchema.schema(
        openapi: endpoint.openapi,
        returns: endpoint.returns,
        recordable_type: endpoint.recordable_type,
        api: @api
      )
    end

    def action_openapi_for_schema(action)
      return action.openapi unless registration_returns(action) == RecordResponseSchema::RECORD
      return action.openapi unless @recordable_type.present? && action.respond_to?(:openapi_for)

      resolved = action.openapi_for(type: @recordable_type)
      resolved.is_a?(Hash) ? resolved : action.openapi
    end

    def registration_returns(action)
      action.respond_to?(:returns) ? action.returns : nil
    end
  end

  def self.lookup(...) = Lookup.call(...)
end
