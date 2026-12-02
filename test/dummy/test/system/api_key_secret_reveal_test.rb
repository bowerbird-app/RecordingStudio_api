# frozen_string_literal: true

require "application_system_test_case"
require_relative "../../../support/api_dummy_helpers"

class ApiKeySecretRevealTest < ApplicationSystemTestCase
  include ApiDummyHelpers

  setup do
    @user = create_user(email: "api-key-secret-#{SecureRandom.hex(4)}@example.com")
    @workspace_root_recording, = create_access_recording_for(
      user: @user,
      workspace_name: "Secret reveal workspace",
      role: :admin
    )
  end

  test "create and rotate show the secret before finish" do
    sign_in_through_the_form
    switch_browser_to(@workspace_root_recording)

    click_link "Create API key", match: :first

    assert_current_path %r{/recording_studio_api/api_clients/new}
    assert_text "Name"
    assert_includes current_url, "close_url="
    assert_includes current_url, "api_keys"
    assert_return_to_controller_connected
    fill_in "Name", with: "Browser key"
    click_button "Create"

    assert_text "Copy secret"
    assert_selector "a[aria-label='Close']"
    created_secret = secret_field.value.to_s.strip
    assert created_secret.present?
    assert_secret_is_a_readonly_copy_field
    assert_clipboard_pin_loaded
    assert_secret_field_layout
    stub_clipboard
    click_secret_copy
    assert_clipboard_received(created_secret)
    scrub_secret("pagehide")
    assert_secret_scrubbed
    refute_further_copy_of(created_secret)
    refute_includes current_url, created_secret
    click_button "Finish"

    assert_text "API keys"
    refute_includes page.text, created_secret

    click_link "Browser key", match: :first
    assert_text "Hidden after creation"
    click_link "Edit", match: :first
    assert_selector "header .fp-button-group-menu__row a", text: "Rotate key"
    assert_no_selector "[data-api-key-form-column='1'] a", text: "Rotate key"
    assert_no_selector "[data-api-key-form-column='1'] a", text: "Revoke"

    accept_confirm "Rotate this API key? This will revoke the current key." do
      find("header .fp-button-group-menu__row a", text: "Rotate key").click
    end

    assert_text "API key rotated"
    assert_text "New client secret"
    assert_selector "a[aria-label='Close']"
    rotated_secret = secret_field.value.to_s.strip
    assert rotated_secret.present?
    refute_equal created_secret, rotated_secret
    client_id = find("input[name='client_id']").value.to_s.strip
    assert client_id.present?
    refute_equal rotated_secret, client_id
    assert_nil find("input[name='client_id']")["data-secret-reveal-target"]
    assert_secret_is_a_readonly_copy_field
    assert_clipboard_pin_loaded
    assert_secret_field_layout
    stub_clipboard
    click_secret_copy
    assert_clipboard_received(rotated_secret)
    scrub_secret("turbo:before-cache")
    assert_secret_scrubbed
    refute_further_copy_of(rotated_secret)
    refute_includes current_url, rotated_secret
    click_link "Finish"

    assert_text "Hidden after creation"
    refute_includes page.text, rotated_secret
    refute_includes page.text, created_secret
  end

  private

  def assert_return_to_controller_connected
    assert_selector "[data-controller~='flat-pack--return-to']"
    connected = page.evaluate_script(<<~JS)
      (function() {
        var el = document.querySelector("[data-controller~='flat-pack--return-to']")
        var app = window.Stimulus
        if (!window.Turbo || !app || !el) return false
        return !!app.getControllerForElementAndIdentifier(el, "flat-pack--return-to")
      })()
    JS
    assert connected, "Flatpack return-to did not connect. Turbo is on, so this path must load that controller."
  end

  def secret_field
    find("input[data-secret-reveal-target='secret']")
  end

  def assert_secret_is_a_readonly_copy_field
    field = secret_field
    assert_equal "input", field.tag_name
    assert field.readonly?
    assert_equal "off", field["autocomplete"]
    assert_equal "false", field["spellcheck"]
    assert_equal "input", field["data-flat-pack--text-input-target"]
    assert_selector "input[data-secret-reveal-target='secret'] ~ button[data-flat-pack--clipboard-target='button'], .fp-quick-copy button[data-flat-pack--clipboard-target='button']"
    assert_no_selector "pre"
  end

  def assert_clipboard_pin_loaded
    pinned = page.evaluate_script(<<~JS)
      (function() {
        var node = document.querySelector("script[type='importmap']")
        if (!node) return false
        var map = JSON.parse(node.textContent)
        return Object.prototype.hasOwnProperty.call(map.imports || {}, "flat_pack/clipboard")
      })()
    JS
    assert pinned, "flat_pack/clipboard is not pinned in the import map"

    connected = page.evaluate_script(<<~JS)
      (function() {
        var input = document.querySelector("[data-secret-reveal-target='secret']")
        var el = input && input.closest("[data-controller~='flat-pack--clipboard']")
        var app = window.Stimulus
        if (!el || !app) return false
        return !!app.getControllerForElementAndIdentifier(el, "flat-pack--clipboard")
      })()
    JS
    assert connected, "flat-pack--clipboard did not connect. The flat_pack/clipboard pin must load."
  end

  def assert_secret_field_layout
    with_window(1400, 900) { assert_secret_field_width(desktop: true) }
    with_window(390, 844) { assert_secret_field_width(desktop: false) }
  end

  def assert_secret_field_width(desktop:)
    metrics = page.evaluate_script(<<~JS)
      (function() {
        var input = document.querySelector("[data-secret-reveal-target='secret']")
        var box = input.closest(".fp-quick-copy")
        var grid = input.closest(".grid")
        var field = input.getBoundingClientRect()
        var container = grid.getBoundingClientRect()
        return {
          ratio: field.width / container.width,
          scrollWidth: box.scrollWidth,
          clientWidth: box.clientWidth,
          pageScrollWidth: document.documentElement.scrollWidth,
          pageClientWidth: document.documentElement.clientWidth
        }
      })()
    JS

    if desktop
      assert_operator metrics.fetch("ratio"), :<=, 0.55
    else
      assert_operator metrics.fetch("ratio"), :>=, 0.9
      assert_operator metrics.fetch("scrollWidth"), :<=, metrics.fetch("clientWidth")
      assert_operator metrics.fetch("pageScrollWidth"), :<=, metrics.fetch("pageClientWidth")
    end
  end

  def with_window(width, height)
    page.current_window.resize_to(width, height)
    yield
  ensure
    page.current_window.resize_to(1400, 900)
  end

  def stub_clipboard
    page.execute_script(<<~JS)
      window.__copiedTexts = []
      const writeText = (text) => {
        window.__copiedTexts.push(String(text))
        return Promise.resolve()
      }
      try {
        if (!navigator.clipboard) throw new Error("missing clipboard")
        navigator.clipboard.writeText = writeText
      } catch (error) {
        Object.defineProperty(navigator, "clipboard", {
          configurable: true,
          value: { writeText: writeText }
        })
      }
    JS
  end

  def click_secret_copy
    secret_field.find(:xpath, "./ancestor::div[contains(@class,'fp-quick-copy')][1]").find("button").click
  end

  def copied_texts
    page.evaluate_script("window.__copiedTexts || []")
  end

  def assert_clipboard_received(secret)
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + Capybara.default_max_wait_time
    texts = []
    loop do
      texts = copied_texts
      break if texts.include?(secret)
      flunk "copy did not write the secret" if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.05
    end
    assert_includes texts, secret
  end

  def scrub_secret(event_name)
    page.execute_script(<<~JS, event_name)
      if (arguments[0] === "turbo:before-cache") {
        document.dispatchEvent(new Event(arguments[0]))
      } else {
        window.dispatchEvent(new Event(arguments[0]))
      }
    JS
  end

  def assert_secret_scrubbed
    field = secret_field
    assert_equal "", field.value.to_s
    assert_nil page.evaluate_script("document.querySelector(\"[data-secret-reveal-target='secret']\").getAttribute('value')")
    assert_equal "Secret hidden after leaving this page.", field["placeholder"]
  end

  def refute_further_copy_of(secret)
    before = copied_texts.length
    click_secret_copy
    deadline = Process.clock_gettime(Process::CLOCK_MONOTONIC) + 1
    loop do
      gained = copied_texts.drop(before)
      refute_includes gained, secret
      break if Process.clock_gettime(Process::CLOCK_MONOTONIC) > deadline

      sleep 0.05
    end
  end

  def sign_in_through_the_form
    visit new_user_session_path
    fill_in "user[email]", with: @user.email
    fill_in "user[password]", with: ApiDummyHelpers::TEST_PASSWORD
    click_button "Sign In"
    assert_no_selector "input[name='user[email]']"
  end

  def switch_browser_to(root_recording)
    visit "/"
    page.execute_script(<<~JS, recording_studio_root_switchable.root_switch_path(scope: "all_roots"), root_recording.id)
      const form = document.createElement("form")
      form.method = "post"
      form.action = arguments[0]
      const method = document.createElement("input")
      method.type = "hidden"
      method.name = "_method"
      method.value = "patch"
      form.appendChild(method)
      const root = document.createElement("input")
      root.type = "hidden"
      root.name = "root_switch[root_recording_id]"
      root.value = arguments[1]
      form.appendChild(root)
      const back = document.createElement("input")
      back.type = "hidden"
      back.name = "root_switch[return_to]"
      back.value = "/api/sections/api"
      form.appendChild(back)
      document.body.appendChild(form)
      form.submit()
    JS
    assert_text "Create API key"
  end
end
