# frozen_string_literal: true

require_relative "errors"

module RecordingStudioApi
  module RecordResponseSchema
    RECORD = :record

    module_function

    def coerce(returns, name:)
      return if returns.nil?
      return RECORD if returns.to_s.strip == "record"

      raise ConfigurationError, "returns must be :record for #{name}"
    end

    def schema(openapi:, returns:, recordable_type:, api:)
      explicit = explicit_schema(openapi)
      return explicit if explicit
      return bare_object unless returns == RECORD && recordable_type.present?

      Services::DocumentationCatalog.recording_schema(recordable_type, api: api)
    end

    def explicit_schema(openapi)
      json = json_media(openapi)
      return unless json.is_a?(Hash)

      json[:schema] || json["schema"]
    end

    def bare_object
      { type: "object" }
    end

    def json_media(openapi)
      response = success_response(openapi)
      return unless response.is_a?(Hash)

      content = response[:content] || response["content"]
      return unless content.is_a?(Hash)

      content[:"application/json"] || content["application/json"]
    end

    def success_response(openapi)
      return unless openapi.is_a?(Hash)

      responses = openapi[:responses]
      return unless responses.is_a?(Hash)

      responses["200"] || responses[:"200"] || responses[:ok]
    end
    private_class_method :explicit_schema, :bare_object, :json_media, :success_response
  end
end
