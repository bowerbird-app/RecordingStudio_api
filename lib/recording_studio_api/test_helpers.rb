# frozen_string_literal: true

require_relative "output_schema_check"

module RecordingStudioApi
  # Assertions for gems and hosts. Require it from the test helper:
  #
  #   require "recording_studio_api/test_helpers"
  #
  #   class ActionTest < ActionDispatch::IntegrationTest
  #     include RecordingStudioApi::TestHelpers
  #   end
  module TestHelpers
    DETAIL_KEYS = BillingCodes::DETAIL_KEYS.map(&:to_s).freeze

    def assert_billing_denial(code, details: {}, response: nil)
      denial_code = begin
        BillingCodes::Registry.normalize(code)
      rescue ArgumentError
        flunk "#{code.inspect} is not a registered billing code"
      end
      assert(
        RecordingStudioApi.configuration.billing_code?(denial_code),
        "#{denial_code} is not a registered billing code"
      )

      http_response = response || (respond_to?(:response) ? self.response : nil)
      flunk "Pass the response to assert_billing_denial" if http_response.nil?

      assert_equal 402, http_response.status
      body = JSON.parse(http_response.body)
      error = body.fetch("error")
      assert_equal denial_code.to_s, error.fetch("code")
      assert_equal [], error.keys - %w[code message details]
      returned = error["details"] || {}
      assert_instance_of Hash, returned
      extra = returned.keys - DETAIL_KEYS
      assert_empty extra, "billing denial leaked details: #{extra.join(', ')}"
      assert_equal returned.fetch("message"), error.fetch("message") if returned.key?("message")
      details.each do |key, value|
        assert_equal value, returned[key.to_s], "details.#{key}"
      end
      error
    end

    # Checks the response JSON against the output schema for a recordable type and operation.
    # operation is :show, :index, :create, or :update. Pass count: true for an index count.
    def assert_output_schema(recordable_type, operation, count: false, api: :public, response: nil)
      http_response = response || (respond_to?(:response) ? self.response : nil)
      flunk "Pass the response to assert_output_schema" if http_response.nil?

      body = JSON.parse(http_response.body)
      looked_up = RecordingStudioApi.lookup(api: api, recordable_type: recordable_type, operation: operation)
      schema = looked_up&.output_schema
      flunk "No output schema for #{recordable_type} #{operation}" if schema.nil? || (schema.respond_to?(:empty?) && schema.empty?)

      schema = index_output_branch(schema, count) if operation.to_sym == :index
      OutputSchemaCheck.call(body, schema)
      body
    rescue OutputSchemaCheck::Mismatch => e
      flunk e.message
    end

    private

    def index_output_branch(schema, count)
      branches = schema[:oneOf] || schema["oneOf"]
      return schema unless branches

      title = count ? "Count" : "Resource list"
      branches.find { |branch| (branch[:title] || branch["title"]) == title } || schema
    end
  end
end
