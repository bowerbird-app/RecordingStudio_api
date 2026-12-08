# frozen_string_literal: true

require "application_system_test_case"

class ChromeDetachedNodeIsStaleTest < ActiveSupport::TestCase
  class Probe
    prepend ChromeDetachedNodeIsStale

    def initialize(error)
      @error = error
    end

    def visible?
      raise @error if @error

      :shown
    end
  end

  test "a node that left the document is stale" do
    probe = Probe.new(
      Selenium::WebDriver::Error::UnknownError.new(
        "Node with given id does not belong to the document"
      )
    )

    error = assert_raises(Selenium::WebDriver::Error::StaleElementReferenceError) { probe.visible? }

    assert_includes error.message, "does not belong to the document"
  end

  test "another unknown chrome error still raises" do
    probe = Probe.new(Selenium::WebDriver::Error::UnknownError.new("something else"))

    assert_raises(Selenium::WebDriver::Error::UnknownError) { probe.visible? }
  end

  test "a node still in the document stays visible" do
    assert_equal :shown, Probe.new(nil).visible?
  end
end
