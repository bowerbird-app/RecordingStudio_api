# frozen_string_literal: true

require "test_helper"

class ApplicationSystemTestCase < ActionDispatch::SystemTestCase
  driven_by :selenium, using: :headless_chrome, screen_size: [1400, 900] do |options|
    options.add_argument("--no-sandbox")
    options.add_argument("--disable-dev-shm-usage")
    options.add_argument("--disable-gpu")
  end

  Capybara.default_max_wait_time = 5
end

# Chrome 158 rejects Storage.clearDataForOrigin origin "*". Capybara 3.40 sends that
# during reset, after the test has finished. Clear cookies and continue.
module ChromeResetIgnoresWildcardOrigin
  def reset!
    super
  rescue Selenium::WebDriver::Error::InvalidArgumentError => error
    raise unless error.message.include?("* is not a valid URL")

    begin
      browser.manage.delete_all_cookies
    rescue Selenium::WebDriver::Error::WebDriverError
      nil
    end
  end
end

Capybara::Selenium::Driver::ChromeDriver.prepend(ChromeResetIgnoresWildcardOrigin)

# Chrome 158 answers "Node with given id does not belong to the document" when Turbo
# replaces a node mid-check. Capybara retries a stale element. It does not retry that
# unknown error, so the system test dies instead of looking again.
module ChromeDetachedNodeIsStale
  DETACHED_NODE = "Node with given id does not belong to the document"

  def visible?
    super
  rescue Selenium::WebDriver::Error::UnknownError => e
    raise unless e.message.include?(DETACHED_NODE)

    raise Selenium::WebDriver::Error::StaleElementReferenceError, e.message
  end
end

Capybara::Selenium::ChromeNode.prepend(ChromeDetachedNodeIsStale)
