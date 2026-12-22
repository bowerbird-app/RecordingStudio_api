# frozen_string_literal: true

require "test_helper"

class McpCopyTest < Minitest::Test
  def test_tool_names_are_operations_only
    assert_equal [
      "api_diagnostics.failing_endpoints",
      "api_diagnostics.errors",
      "api_diagnostics.latency",
      "api_diagnostics.recent_requests",
      "api_diagnostics.credentials",
      "api_requests-over_time",
      "api_requests-errors_over_time",
      "api_requests-server_errors_over_time",
      "api_requests-rate_limited_over_time",
      "api_requests-by_status_class",
      "api_requests-rate_limited",
      "api_keys-active",
      "api_keys-expiring_soon",
      "api_keys-stale"
    ], RecordingStudioApi::McpCopy.tool_names(api: :operations)

    assert_equal [], RecordingStudioApi::McpCopy.tool_names(api: :public)
    assert_equal [], RecordingStudioApi::McpCopy.tool_names(api: :admin)
  end

  def test_register_is_a_no_op_when_mcp_is_absent
    hide_mcp_constant

    refute defined?(::RecordingStudioMcp)
    assert_nil RecordingStudioApi::McpCopy.register!
  ensure
    restore_mcp_constant
  end

  def test_register_is_a_no_op_when_register_tool_is_missing
    hide_mcp_constant
    Object.const_set(:RecordingStudioMcp, Module.new)

    refute_respond_to RecordingStudioMcp, :register_tool
    assert_nil RecordingStudioApi::McpCopy.register!
  ensure
    restore_mcp_constant
  end

  def test_register_declares_the_five_endpoint_tools
    hide_mcp_constant
    tools = {}
    mcp = Module.new
    mcp.define_singleton_method(:register_tool) do |**registration|
      tools[registration.fetch(:name)] = registration
    end
    Object.const_set(:RecordingStudioMcp, mcp)

    RecordingStudioApi::McpCopy.register!

    assert_equal %w[
      api_diagnostics.failing_endpoints
      api_diagnostics.errors
      api_diagnostics.latency
      api_diagnostics.recent_requests
      api_diagnostics.credentials
    ], tools.keys
    tools.each do |name, tool|
      assert_equal name.to_sym, tool[:endpoint]
      assert tool[:title].present?
      assert tool[:description].present?
      refute_includes tool[:description], "AdminRoot"
    end
    refute tools.key?("api_requests-over_time")
  ensure
    restore_mcp_constant
  end

  def test_gemspec_does_not_depend_on_mcp
    gemspec = File.read(File.expand_path("../recording_studio_api.gemspec", __dir__))
    engine = File.read(File.expand_path("../lib/recording_studio_api/engine.rb", __dir__))

    refute_includes gemspec, "recording_studio_mcp"
    assert_includes engine, "RecordingStudioApi::Diagnostics::Api.register!"
    assert_includes engine, "RecordingStudioApi::McpCopy.register!"
  end

  private

  def hide_mcp_constant
    @saved_mcp = defined?(::RecordingStudioMcp) ? ::RecordingStudioMcp : :absent
    Object.send(:remove_const, :RecordingStudioMcp) if defined?(::RecordingStudioMcp)
  end

  def restore_mcp_constant
    Object.send(:remove_const, :RecordingStudioMcp) if defined?(::RecordingStudioMcp)
    return if @saved_mcp == :absent || @saved_mcp.nil?

    Object.const_set(:RecordingStudioMcp, @saved_mcp)
  end
end
