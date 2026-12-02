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
    created_secret = find("[data-secret-reveal-target='secret']").text.strip
    assert created_secret.present?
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
    assert_selector "a[aria-label='Close']"
    rotated_secret = find("[data-secret-reveal-target='secret']").text.strip
    assert rotated_secret.present?
    refute_equal created_secret, rotated_secret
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
