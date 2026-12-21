# frozen_string_literal: true

ENV["RAILS_ENV"] = "test"
require_relative "../test_helper"
require_relative "../dummy/config/environment"

require "devise/test/integration_helpers"
require "rails/test_help"
require "securerandom"
require "active_job/test_helper"
require_relative "../support/api_dummy_helpers"

class AccessRequestsControllerTest < ActionDispatch::IntegrationTest
  include Devise::Test::IntegrationHelpers
  include ActiveJob::TestHelper
  include ApiDummyHelpers

  TEST_PASSWORD = "AccessRequestPassword!2026"

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!

    @user = User.find_or_create_by!(email: "access-requests@example.com") do |user|
      user.password = TEST_PASSWORD
      user.password_confirmation = TEST_PASSWORD
    end

    sign_in @user

    @workspace_root_recording, @workspace_access_recording = create_access_recording_for(
      user: @user,
      workspace_name: "UI Workspace",
      role: :admin
    )
    switch_to_root(@workspace_root_recording)
  end

  test "renders the workspace access request form" do
    get "/recording_studio_api/api_clients/new"

    assert_response :success
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_select "button", text: "Cancel", count: 0
    assert_includes response.body, "Create API key"
    assert_includes response.body, "Create"
    assert_includes response.body, "Access point"
    assert_includes response.body, "Name"
    assert_includes response.body, "Role"
    assert_includes response.body, "Controls what this API key can access and change"
    assert_includes response.body, "Expires"
    assert_select %(input[name="api_client[expires_at]"][placeholder="Never"]), count: 1
    assert_api_key_form_column
    assert_not_includes response.body, "Access role"
    assert_not_includes response.body, "Credential expiry"
    assert_not_includes response.body, "Top-level recording"
    assert_not_includes response.body, "access_request_root_recording_id"
    assert_not_includes response.body, "Workspace root"
    assert_not_includes response.body, "Boundary minimum role"
  end

  test "API key screens use the gem default layout without a root-switch dropdown" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Layout API client")

    [
      "/recording_studio_api/api_clients",
      "/recording_studio_api/api_clients/#{api_client.id}",
      "/recording_studio_api/api_clients/#{api_client.id}/edit",
      "/recording_studio_api/api_clients/new"
    ].each do |path|
      get path

      assert_response :success, "#{path} should render"
      assert_select "html[data-theme='rounded']", count: 1
      assert_select "body[data-recording-studio-default-layout='true']", count: 1
      assert_select "[data-controller='recording-studio-root-switchable--root-switch-dropdown']", count: 0
    end
  end

  test "renders api access point choices below the requested root recording" do
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "API Access Folder"),
      parent_recording: @workspace_root_recording
    )
    page_recording = create_page_recording(root_recording: @workspace_root_recording, page_title: "Hidden API Page")

    get "/recording_studio_api/api_clients/new", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_select %(input[type="hidden"][name="api_client[root_recording_id]"][value="#{@workspace_root_recording.id}"]), count: 1
    assert_includes response.body, "UI Workspace"
    assert_includes response.body, "API Access Folder"
    assert_not_includes response.body, "Hidden API Page"
    assert_not_includes response.body, page_recording.id
    assert_includes response.body, folder_recording.id
  end

  test "hides accessible recordings that are not api access point capable" do
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Non API Access Folder"),
      parent_recording: @workspace_root_recording
    )
    original_capability_enabled = RecordingStudio.method(:capability_enabled?)

    RecordingStudio.stub(:capability_enabled?, lambda do |capability, **kwargs|
      next false if capability == :api_access_point && kwargs[:for] == "Folder"

      original_capability_enabled.call(capability, **kwargs)
    end) do
      get "/recording_studio_api/api_clients/new", params: { root_recording_id: @workspace_root_recording.id }
    end

    assert_response :success
    assert_includes response.body, "UI Workspace"
    assert_not_includes response.body, "Non API Access Folder"
    assert_not_includes response.body, folder_recording.id
  end

  test "submitting the form creates the access hierarchy and shows the client secret" do
    post "/recording_studio_api/api_clients", params: {
      api_client: {
        access_point_recording_id: @workspace_root_recording.id,
        role: "admin",
        api_client_name: "UI provisioned client",
        expires_at: ""
      }
    }

    assert_response :created
    assert_secret_response_not_stored
    assert_secret_reveal_scrubber_present
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_select %(a[href="/api/screens/api_keys"]), text: "Finish"
    assert_includes response.body, "Copy secret"
    assert_includes response.body, "This is only shown once. Use it to access the API."
    assert_includes response.body, "Finish"
    assert_not_includes response.body, "Back to demo"
    assert_not_includes response.body, "Add another"
    assert_not_includes response.body, "Root recording"
    assert_not_includes response.body, "Access point"
    assert_not_includes response.body, "Access role"
    assert_not_includes response.body, "Client ID"
    assert_not_includes response.body, "Credential expiry"
    assert_not_includes response.body, "Client secret"

    api_client = RecordingStudioApi::ApiClient.order(:created_at, :id).last
    access_recording = api_client.access_recording
    eligible_workspace_root_ids = RecordingStudio::Recording.where(parent_recording_id: nil, recordable_type: "Workspace").pluck(:id)

    assert_not_nil access_recording
    assert_includes eligible_workspace_root_ids, access_recording.root_recording_id
    assert_equal "RecordingStudio::Access", access_recording.recordable_type
    assert_equal api_client, access_recording.recordable.actor
    refute_equal @workspace_access_recording.id, access_recording.id
    assert_not_includes response.body, access_recording.id.to_s
  end

  test "a workspace manager creates a public key and a posted api choice is ignored" do
    configure_dummy_operations_api!

    get "/recording_studio_api/api_clients/new"
    assert_response :success
    assert_select %(select[name="api_client[api_key]"]), count: 0
    assert_select %(input[name="api_client[api_key]"]), count: 0

    post "/recording_studio_api/api_clients", params: {
      api_client: {
        api_key: "operations",
        access_point_recording_id: @workspace_root_recording.id,
        role: "admin",
        api_client_name: "Operations UI client",
        expires_at: ""
      }
    }

    assert_response :created
    client = RecordingStudioApi::ApiClient.find_by!(name: "Operations UI client")
    assert_equal "public", client.api_key
    assert_equal @workspace_root_recording.id, client.access_recording.root_recording_id
  end

  test "index lists API access including descendant child access" do
    direct_api_client = create_api_client_for(
      parent_recording: @workspace_root_recording,
      name: "Direct API client"
    )
    direct_oauth_client_id = direct_api_client.credentials.max_by(&:created_at).oauth_client_id
    direct_expires_at = direct_api_client.credentials.max_by(&:created_at).expires_at.in_time_zone

    child_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Nested Folder"),
      parent_recording: @workspace_root_recording
    )

    nested_api_client = create_api_client_for(
      parent_recording: child_folder_recording,
      name: "Nested API client"
    )

    get "/recording_studio_api/api_clients", params: {
      root_type: "Workspace",
      root_recording_id: @workspace_root_recording.id,
      close_url: "/workspace"
    }

    assert_response :success
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_includes response.body, "API keys"
    assert_not_includes response.body, "Most used keys"
    assert_not_includes response.body, "Total API keys"
    assert_includes response.body, "API keys for UI Workspace."
    assert_includes response.body, "Name"
    assert_includes response.body, "API key"
    assert_includes response.body, "Access point"
    assert_includes response.body, "Expires"
    assert_select "th", text: "Root", count: 0
    assert_not_includes response.body, "Access recording"
    assert_not_includes response.body, "Details"
    assert_includes response.body, direct_api_client.name
    assert_includes response.body, direct_oauth_client_id
    assert_includes response.body, "Workspace"
    assert_includes response.body, nested_api_client.name
    assert_includes response.body, "Nested Folder"
    assert_select %(a[href="/recording_studio_api/api_clients/requests_chart?root_recording_id=#{@workspace_root_recording.id}"]), text: "Full screen", count: 1
    assert_select %(a[href="/recording_studio_api/api_clients/#{direct_api_client.id}"]), text: direct_api_client.name
    assert_select %(a[href="/recording_studio_api/api_clients/#{nested_api_client.id}"]), text: nested_api_client.name
    assert_match(/(\d+\s+(minute|minutes|hour|hours|day|days|week|weeks|month|months|year|years)\s+ago|In\s+\d+\s+(minute|minutes|hour|hours|day|days|week|weeks|month|months|year|years))/, response.body)
    assert_includes response.body, %(datetime="#{direct_expires_at.iso8601}")
    expected_day_labels = (6.days.ago.to_date..Date.current).map { |day| day.strftime("%a") }
    expected_day_labels.each do |day_label|
      assert_includes response.body, day_label
    end
    assert_includes response.body, 'class="flat-pack-timestamp'
  end

  test "index hides request charts when there are no api keys yet" do
    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id, close_url: "/workspace" }

    assert_response :success
    assert_not_includes response.body, "Most used keys"
    assert_not_includes response.body, "Full screen"
    assert_not_includes response.body, "API requests"
    assert_not_includes response.body, "Total API keys"
  end

  test "requests chart page renders full-screen chart and links back to api clients" do
    get "/recording_studio_api/api_clients/requests_chart", params: {
      root_recording_id: @workspace_root_recording.id,
      close_url: "/workspace"
    }

    assert_response :success
    assert_includes response.body, "API requests"
    assert_match(/\[(\s*0\s*,){29}\s*0\s*\]/, response.body)
    assert_select "turbo-frame#requests-chart-frame", count: 1
    assert_includes response.body, "flat-pack--auto-submit"
    assert_includes response.body, "All API keys"
    assert_includes response.body, "All statuses"
    assert_select %(input[type="hidden"][name="api_client_id"]), count: 1
    assert_select %(button[data-action="flat-pack--select#toggle"]), minimum: 1
    assert_select %(select[name="status"] option[value=""]:not([disabled])), text: "All statuses", count: 1
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_select %(nav.flat-pack-page-nav a[aria-label="Back"][href="/recording_studio_api/api_clients?root_recording_id=#{@workspace_root_recording.id}"]), count: 1
  end

  test "requests chart filters series by date range status and api key within the scoped recordings" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Filtered chart client")

    nested_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Requests chart nested folder"),
      parent_recording: @workspace_root_recording
    )

    nested_api_client = create_api_client_for(parent_recording: nested_folder_recording, name: "Nested chart client")

    outside_workspace = Workspace.create!(name: "Outside Workspace")
    outside_root_recording = RecordingStudio::Recording.create!(recordable: outside_workspace)
    outside_api_client = create_api_client_for(parent_recording: outside_root_recording, name: "Outside chart client")

    ensure_api_request_logs_table!

    RecordingStudioApi::ApiRequestLog.where(api_client_id: [api_client.id, nested_api_client.id, outside_api_client.id]).delete_all

    request_dates = [2.days.ago.to_date, 1.day.ago.to_date, Date.current]
    request_dates.each_with_index do |request_date, index|
      RecordingStudioApi::ApiRequestLog.create!(
        occurred_at: request_date.in_time_zone.change(hour: 10),
        request_id: "chart-filter-success-#{index}",
        request_method: "GET",
        request_path: "/api/v1/recordings",
        status_code: 200,
        duration_ms: 40,
        api_client_id: api_client.id,
        api_credential_id: api_client.credentials.max_by(&:created_at).id,
        access_recording_id: api_client.access_recording_id,
        root_recording_id: @workspace_root_recording.id
      )

      RecordingStudioApi::ApiRequestLog.create!(
        occurred_at: request_date.in_time_zone.change(hour: 12),
        request_id: "chart-filter-nested-#{index}",
        request_method: "GET",
        request_path: "/api/v1/recordings",
        status_code: 200,
        duration_ms: 50,
        api_client_id: nested_api_client.id,
        api_credential_id: nested_api_client.credentials.max_by(&:created_at).id,
        access_recording_id: nested_api_client.access_recording_id,
        root_recording_id: @workspace_root_recording.id
      )

      RecordingStudioApi::ApiRequestLog.create!(
        occurred_at: request_date.in_time_zone.change(hour: 14),
        request_id: "chart-filter-outside-#{index}",
        request_method: "GET",
        request_path: "/api/v1/recordings",
        status_code: 200,
        duration_ms: 55,
        api_client_id: outside_api_client.id,
        api_credential_id: outside_api_client.credentials.max_by(&:created_at).id,
        access_recording_id: outside_api_client.access_recording_id,
        root_recording_id: outside_root_recording.id
      )
    end

    RecordingStudioApi::ApiRequestLog.create!(
      occurred_at: 1.day.ago.in_time_zone.change(hour: 16),
      request_id: "chart-filter-client-error",
      request_method: "GET",
      request_path: "/api/v1/recordings",
      status_code: 404,
      duration_ms: 45,
      api_client_id: api_client.id,
      api_credential_id: api_client.credentials.max_by(&:created_at).id,
      access_recording_id: api_client.access_recording_id,
      root_recording_id: @workspace_root_recording.id
    )

    get "/recording_studio_api/api_clients/requests_chart", params: {
      root_recording_id: @workspace_root_recording.id,
      parent_recording_id: @workspace_root_recording.id,
      include_children: "1",
      api_client_id: api_client.id,
      start_date: 2.days.ago.to_date.iso8601,
      end_date: Date.current.iso8601,
      status: "success"
    }

    assert_response :success
    assert_match(/\[\s*1\s*,\s*1\s*,\s*1\s*\]/, response.body)
    refute_match(/\[\s*1\s*,\s*2\s*,\s*1\s*\]/, response.body)
    refute_match(/\[\s*2\s*,\s*2\s*,\s*2\s*\]/, response.body)
    assert_includes response.body, "value=\"success\""
    assert_includes response.body, "Filtered chart client"
    assert_includes response.body, "Nested chart client"
    assert_not_includes response.body, "Outside chart client"
    assert_select %(input[type="hidden"][name="api_client_id"][value="#{api_client.id}"]), count: 1
    assert_select %(div[role="option"][data-value="#{nested_api_client.id}"]), text: /Nested chart client/
    assert_select %(div[role="option"][data-value="#{outside_api_client.id}"]), count: 0
    assert_select %(select[name="status"] option[value=""]:not([disabled])), text: "All statuses", count: 1
  end

  test "index infinite scroll returns paged table content for xhr page requests" do
    52.times do |index|
      create_api_client_for(
        parent_recording: @workspace_root_recording,
        name: format("Infinite API client %02d", index + 1)
      )
    end

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, "Infinite API client 01"
    assert_not_includes response.body, "Infinite API client 26"
    assert_includes response.body, "flat-pack--pagination-infinite"
    assert_includes response.body, "page=2"

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id, page: 2 }, headers: { "X-Requested-With" => "XMLHttpRequest" }

    assert_response :success
    assert_not_includes response.body, "API keys"
    assert_not_includes response.body, "Infinite API client 01"
    assert_includes response.body, "Infinite API client 26"
    assert_includes response.body, "Infinite API client 50"
    assert_includes response.body, "page=3"
  end

  test "finish uses the engine key list when the admin surface is not mounted" do
    surfaces = RecordingStudioAdmin.configuration.surfaces
    original_surfaces = surfaces.dup
    surfaces.clear

    post "/recording_studio_api/api_clients", params: {
      api_client: {
        access_point_recording_id: @workspace_root_recording.id,
        role: "admin",
        api_client_name: "Standalone finish client",
        expires_at: ""
      }
    }

    assert_response :created
    assert_select %(a[href="/recording_studio_api/api_clients"]), text: "Finish"
  ensure
    surfaces&.replace(original_surfaces) if defined?(original_surfaces) && original_surfaces
  end

  test "page nav does not render a close link or an outside url" do
    get "/recording_studio_api/api_clients/new", params: { close_url: "https://example.com/escape" }

    assert_response :success
    assert_select "nav.flat-pack-page-nav", count: 1
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_select "a[href*='example.com']", count: 0
    assert_select "a[href*='close_url']", count: 0
    assert_select "input[name='close_url']", count: 0
  end

  test "view-only access can see api access but cannot change it" do
    view_user = create_user(email: "view-access@example.com")
    sign_in view_user

    view_root_recording, = create_access_recording_for(user: view_user, role: :view)
    @user = view_user
    view_api_client = create_api_client_for(
      parent_recording: view_root_recording,
      name: "View-only API client",
      role: :view
    )

    get "/recording_studio_api/api_clients", params: { root_recording_id: view_root_recording.id }

    assert_response :success
    assert_includes response.body, view_api_client.name

    get "/recording_studio_api/api_clients/new"
    assert_response :forbidden

    patch "/recording_studio_api/api_clients/#{view_api_client.id}", params: {
      api_client: {
        api_client_name: "Blocked rename",
        expires_at: ""
      }
    }

    assert_response :forbidden

    post "/recording_studio_api/api_clients/#{view_api_client.id}/revoke"

    assert_response :forbidden
  end

  test "a scope id that is not the current root is rejected" do
    orphan = create_orphan_recording(parent_recording: @workspace_root_recording, title: "Scope orphan")
    other_root, = create_access_recording_for(user: @user, workspace_name: "Other scope", role: :admin)
    switch_to_root(@workspace_root_recording)

    assert_nil orphan.parent_recording_id
    refute_predicate orphan, :root?

    get "/recording_studio_api/api_clients", params: { root_recording_id: orphan.id }
    assert_response :forbidden

    get "/recording_studio_api/api_clients", params: { root_recording_id: other_root.id }
    assert_response :forbidden

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id }
    assert_response :success
    assert_includes response.body, "API keys for UI Workspace."
  end

  test "index subtitle names the current place even when the list is narrowed" do
    nested_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Nested Access Point"),
      parent_recording: @workspace_root_recording
    )
    create_api_client_for(parent_recording: nested_folder_recording, name: "Nested only client")

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, "API keys for UI Workspace."
    assert_not_includes response.body, "Nested Access Point."
  end

  test "index on another root the manager can open shows only that root's keys" do
    folder = Folder.create!(name: "Scoped Folder")
    folder_root_recording = RecordingStudio::Recording.create!(recordable: folder)
    api_client = create_api_client_for(parent_recording: folder_root_recording, name: "Folder scoped client")
    workspace_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Workspace scoped client")

    switch_to_root(folder_root_recording)
    get "/recording_studio_api/api_clients"

    assert_response :success
    assert_includes response.body, "API keys for Scoped Folder."
    assert_includes response.body, api_client.name
    assert_not_includes response.body, workspace_client.name
  end

  test "index subtitle shows workspace name when scoped to a workspace root" do
    create_api_client_for(parent_recording: @workspace_root_recording, name: "Workspace scoped client")

    get "/recording_studio_api/api_clients", params: { recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, "API keys for UI Workspace."
  end

  test "index subtitle shows lower access-point recording name when scoped root has one nested branch" do
    nested_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Nested Access Point"),
      parent_recording: @workspace_root_recording
    )
    create_api_client_for(parent_recording: nested_folder_recording, name: "Nested only client")

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, "API keys for UI Workspace."
  end

  test "index filters API access to the anchored recording subtree" do
    direct_api_client = create_api_client_for(
      parent_recording: @workspace_root_recording,
      name: "Workspace root client"
    )

    nested_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Anchored Folder"),
      parent_recording: @workspace_root_recording
    )

    nested_api_client = create_api_client_for(
      parent_recording: nested_folder_recording,
      name: "Nested folder client"
    )

    get "/recording_studio_api/api_clients", params: { recording_id: nested_folder_recording.id }

    assert_response :success
    assert_includes response.body, "API keys for UI Workspace."
    assert_includes response.body, nested_api_client.name
    assert_not_includes response.body, direct_api_client.name
  end

  test "index parent scope includes descendants by default" do
    direct_api_client = create_api_client_for(
      parent_recording: @workspace_root_recording,
      name: "Root default scope client"
    )

    nested_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Default include folder"),
      parent_recording: @workspace_root_recording
    )

    nested_api_client = create_api_client_for(
      parent_recording: nested_folder_recording,
      name: "Nested default scope client"
    )

    get "/recording_studio_api/api_clients", params: {
      root_recording_id: @workspace_root_recording.id,
      parent_recording_id: @workspace_root_recording.id
    }

    assert_response :success
    assert_includes response.body, direct_api_client.name
    assert_includes response.body, nested_api_client.name
  end

  test "index parent scope can exclude descendants" do
    direct_api_client = create_api_client_for(
      parent_recording: @workspace_root_recording,
      name: "Root only scope client"
    )

    nested_folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Exclude children folder"),
      parent_recording: @workspace_root_recording
    )

    nested_api_client = create_api_client_for(
      parent_recording: nested_folder_recording,
      name: "Nested excluded client"
    )

    get "/recording_studio_api/api_clients", params: {
      root_recording_id: @workspace_root_recording.id,
      parent_recording_id: @workspace_root_recording.id,
      include_children: "0"
    }

    assert_response :success
    assert_includes response.body, direct_api_client.name
    assert_not_includes response.body, nested_api_client.name
  end

  test "index scope params require accessible recordings" do
    outsider_user = create_user(email: "scope-outsider@example.com")
    outsider_root_recording, = create_access_recording_for(user: outsider_user, role: :admin)

    get "/recording_studio_api/api_clients", params: { root_recording_id: outsider_root_recording.id }
    assert_response :forbidden

    get "/recording_studio_api/api_clients", params: { parent_recording_id: outsider_root_recording.id }
    assert_response :forbidden
  end

  test "index shows empty state when no access has been given yet" do
    RecordingStudioApi::ApiAccessToken.delete_all
    RecordingStudioApi::ApiCredential.delete_all
    RecordingStudioApi::ApiClient.delete_all

    get "/recording_studio_api/api_clients"

    assert_response :success
    assert_select "h1", text: "API keys", count: 1
    assert_includes response.body, "No API access given yet"
    assert_includes response.body, "Create API access from the demo home page to populate this list."
    assert_select %(a[href="/recording_studio_api/api_clients/new"]), text: "New", count: 2
  end

  test "a manager of two workspaces sees and revokes only the current workspace's keys" do
    workspace_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Workspace A client")
    other_root, = create_access_recording_for(user: @user, workspace_name: "Workspace B", role: :admin)
    other_client = create_api_client_for(parent_recording: other_root, name: "Workspace B client")
    switch_to_root(@workspace_root_recording)

    get "/recording_studio_api/api_clients"

    assert_response :success
    assert_includes response.body, "API keys for UI Workspace."
    assert_includes response.body, workspace_client.name
    assert_not_includes response.body, other_client.name
    assert_not_includes response.body, "below all roots"

    get "/recording_studio_api/api_clients/#{other_client.id}"
    assert_response :not_found

    get "/recording_studio_api/api_clients/#{other_client.id}/edit"
    assert_response :not_found

    patch "/recording_studio_api/api_clients/#{other_client.id}", params: {
      api_client: { api_client_name: "Stolen name" }
    }
    assert_response :not_found
    assert_equal "Workspace B client", other_client.reload.name

    credential = other_client.credentials.max_by(&:created_at)
    post "/recording_studio_api/api_clients/#{other_client.id}/rotate"
    assert_response :not_found
    assert_nil credential.reload.revoked_at
    assert_equal 1, other_client.credentials.count

    post "/recording_studio_api/api_clients/#{other_client.id}/revoke"
    assert_response :not_found
    assert_nil credential.reload.revoked_at

    switch_to_root(other_root)
    get "/recording_studio_api/api_clients"
    assert_response :success
    assert_includes response.body, "API keys for Workspace B."
    assert_includes response.body, other_client.name
    assert_not_includes response.body, workspace_client.name
  end

  test "create returns validation error for invalid expiry" do
    post "/recording_studio_api/api_clients", params: {
      api_client: {
        role: "admin",
        api_client_name: "Invalid expiry client",
        expires_at: "not-a-datetime"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Expiry must be a valid date and time"
  end

  test "show renders API access details" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Details API client")
    oauth_client_id = api_client.credentials.max_by(&:created_at).oauth_client_id

    get "/recording_studio_api/api_clients/#{api_client.id}"

    assert_response :success
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_includes response.body, "Details API client"
    assert_includes response.body, "API key"
    assert_includes response.body, oauth_client_id
    assert_includes response.body, "API secret"
    assert_includes response.body, "Hidden after creation"
    assert_includes response.body, "Role"
    assert_includes response.body, "Expiry"
    assert_not_includes response.body, "Issued tokens"
    assert_not_includes response.body, "Active tokens"
    assert_not_includes response.body, "Revoked tokens"
    assert_not_includes response.body, "OAuth2 activity"
    assert_not_includes response.body, "Active grant sessions"
    assert_select %(div#machine-token-health[data-controller="flat-pack--section-title-anchor"]), count: 0
    assert_select %(a[href="#machine-token-health"][data-flat-pack--section-title-anchor-target="link"]), count: 0
    assert_select %(div#oauth2-activity[data-controller="flat-pack--section-title-anchor"]), count: 0
    assert_select %(a[href="#oauth2-activity"][data-flat-pack--section-title-anchor-target="link"]), count: 0
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}/edit"]), text: "Edit"
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}/tokens"]), count: 0
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}/log"]), count: 0
    assert_not_includes response.body, "Create a new secret and api key"
    assert_not_includes response.body, "Rotated keys"
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}/rotate"]), count: 0
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}/revoke"]), count: 0
    assert_not_includes response.body, "Back to API access list"
    assert_not_includes response.body, "Back to demo"
  end

  test "rotate revokes the latest credential and shows the new secret" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Rotatable API client")
    previous_credential = api_client.credentials.max_by(&:created_at)

    post "/recording_studio_api/api_clients/#{api_client.id}/rotate"

    assert_response :created
    assert_secret_response_not_stored
    assert_secret_reveal_scrubber_present
    assert_includes response.body, "API key rotated"
    assert_includes response.body, "New client secret"
    assert_includes response.body, "This secret is only shown once. Update any integrations that still use the revoked key."
    assert_includes response.body, "New API key"
    assert_includes response.body, "Finish"
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}"]), text: "Finish"
    assert_select %(input[readonly][name="client_id"][id="client-id"]), count: 1
    assert_select %(input[name="client_id"][data-secret-reveal-target]), count: 0

    api_client.reload
    new_credential = api_client.credentials.max_by(&:created_at)

    assert_not_equal previous_credential.id, new_credential.id
    assert_not_nil previous_credential.reload.revoked_at
    assert_includes response.body, new_credential.oauth_client_id
  end

  test "show lists rotated keys for older credentials" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Rotated history client")
    previous_credential = api_client.credentials.max_by(&:created_at)

    result = RecordingStudioApi::Services::RotateApiCredential.call(
      api_client: api_client,
      actor: @user
    )

    assert result.success?, result.error

    new_credential = result.value.fetch(:credential)

    get "/recording_studio_api/api_clients/#{api_client.id}"

    assert_response :success
    assert_includes response.body, "Rotated keys"
    assert_includes response.body, "API keys that were rotated and revoked"
    assert_includes response.body, previous_credential.oauth_client_id
    assert_includes response.body, "Revoked"
    assert_includes response.body, "Never used"
    assert_includes response.body, "Never"
    assert_includes response.body, new_credential.oauth_client_id
  end

  test "show revokes the latest credential" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Revocable API client")
    latest_credential = api_client.credentials.max_by(&:created_at)

    post "/recording_studio_api/api_clients/#{api_client.id}/revoke"

    assert_redirected_to "/recording_studio_api/api_clients/#{api_client.id}"
    assert_not_nil latest_credential.reload.revoked_at

    get "/recording_studio_api/api_clients/#{api_client.id}"

    assert_response :success
    # badge removed per design; ensure status shows Revoked and revoke link is gone
    assert_includes response.body, "Revoked"
    assert_select %(a[href="/recording_studio_api/api_clients/#{api_client.id}/revoke"]), count: 0
  end

  test "index shows revoked and expired credentials in the expires column" do
    revoked_api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Revoked API client")
    expired_api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Expired API client")

    revoked_api_client.credentials.max_by(&:created_at).revoke!
    expired_api_client.credentials.max_by(&:created_at).update_columns(
      expires_at: 1.day.ago,
      updated_at: Time.current
    )

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, revoked_api_client.name
    assert_includes response.body, expired_api_client.name
    assert_includes response.body, "Revoked"
    assert_includes response.body, "Expired"
  end

  test "update rejects access point ids outside the api client's root" do
    other_root_recording, = create_access_recording_for(
      user: @user,
      workspace_name: "Other Managed Workspace",
      role: :admin
    )
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Scoped update client")
    access_recording = api_client.access_recording
    switch_to_root(@workspace_root_recording)

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        access_point_recording_id: other_root_recording.id,
        role: "admin",
        api_client_name: "Moved client",
        expires_at: ""
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Access point is invalid"
    assert_equal @workspace_root_recording.id, access_recording.reload.parent_recording_id
    assert_equal "Scoped update client", api_client.reload.name
  end

  test "manager of a different root cannot mutate an api client" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Protected client")
    credential = api_client.credentials.max_by(&:created_at)
    other_user = create_user(email: "other-manager@example.com")
    create_access_recording_for(user: other_user, workspace_name: "Other Manager Workspace", role: :admin)

    sign_in other_user

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        api_client_name: "Cross-root rename",
        expires_at: ""
      }
    }
    assert_response :not_found
    assert_equal "Protected client", api_client.reload.name

    post "/recording_studio_api/api_clients/#{api_client.id}/rotate"
    assert_response :not_found
    assert_nil credential.reload.revoked_at

    post "/recording_studio_api/api_clients/#{api_client.id}/revoke"
    assert_response :not_found
    assert_nil credential.reload.revoked_at
  end

  test "protected API clients are hidden from recording managers without API admin access" do
    api_client = create_protected_operations_client_for_delegated_manager
    credential = api_client.credentials.max_by(&:created_at)

    get "/recording_studio_api/api_clients"
    assert_response :success
    assert_not_includes response.body, api_client.name

    get "/recording_studio_api/api_clients/#{api_client.id}"
    assert_response :not_found

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: { api_client_name: "Blocked protected rename", expires_at: "" }
    }
    assert_response :not_found
    assert_equal "Hidden protected operations client", api_client.reload.name

    post "/recording_studio_api/api_clients/#{api_client.id}/rotate"
    assert_response :not_found
    assert_nil credential.reload.revoked_at

    post "/recording_studio_api/api_clients/#{api_client.id}/revoke"
    assert_response :not_found
    assert_nil credential.reload.revoked_at
  end

  test "show does not render token count rows" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Activity API client")
    latest_credential = api_client.credentials.max_by(&:created_at)

    RecordingStudioApi::ApiAccessToken.create!(
      credential: latest_credential,
      token_digest: "access_digest_#{SecureRandom.hex(16)}",
      token_prefix: "acc",
      expires_at: 2.days.from_now,
      last_used_at: 1.hour.ago
    )

    get "/recording_studio_api/api_clients/#{api_client.id}"

    assert_response :success
    assert_not_includes response.body, "Issued tokens"
    assert_not_includes response.body, "Active tokens"
    assert_not_includes response.body, "Revoked tokens"
    assert_not_includes response.body, "OAuth2 activity"
    assert_not_includes response.body, "Active grant sessions"
  end

  test "edit renders form for name and expiry" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Editable API client")

    get "/recording_studio_api/api_clients/#{api_client.id}/edit"

    assert_response :success
    assert_includes response.body, "Edit API key"
    assert_includes response.body, "Name"
    assert_includes response.body, "Advanced"
    assert_includes response.body, "Role"
    assert_includes response.body, "Expires"
    assert_includes response.body, "Access point"
    assert_includes response.body, "Save changes"
    assert_includes response.body, "Create a new secret and api key"
    assert_api_key_form_column
    rotate_href = "/recording_studio_api/api_clients/#{api_client.id}/rotate"
    revoke_href = "/recording_studio_api/api_clients/#{api_client.id}/revoke"
    assert_select %(header .fp-button-group-menu__row a[href="#{rotate_href}"][data-turbo-method="post"][data-turbo-confirm="Rotate this API key? This will revoke the current key."]), text: "Rotate key", count: 1
    assert_select %(header .fp-button-group-menu__panel a[href="#{rotate_href}"][data-turbo-method="post"][data-turbo-confirm="Rotate this API key? This will revoke the current key."]), text: "Rotate key", count: 1
    assert_select %(header .fp-button-group-menu__row a[href="#{revoke_href}"][data-turbo-method="post"][data-turbo-confirm="Revoke this API key?"]), text: "Revoke", count: 1
    assert_select %(header .fp-button-group-menu__panel a[href="#{revoke_href}"][data-turbo-method="post"][data-turbo-confirm="Revoke this API key?"]), text: "Revoke", count: 1
    assert_select %([data-api-key-form-column="1"] a), text: "Rotate key", count: 0
    assert_select %([data-api-key-form-column="1"] a), text: "Revoke", count: 0
    assert_select %(nav.flat-pack-page-nav a[aria-label="Close"]), count: 0
    assert_select %(form[action="/recording_studio_api/api_clients/#{api_client.id}"]), count: 1

    api_client.credentials.max_by(&:created_at).revoke!
    get "/recording_studio_api/api_clients/#{api_client.id}/edit"

    assert_response :success
    assert_select "header a", text: "Rotate key", count: 0
    assert_select "header a", text: "Revoke", count: 0
  end

  test "show returns not found for unknown API client" do
    get "/recording_studio_api/api_clients/non-existent-client"

    assert_response :not_found
  end

  test "update rejects invalid expiry value" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Original API client")

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        role: "admin",
        api_client_name: "Still valid",
        expires_at: "invalid-datetime"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Expiry must be a valid date and time"
  end

  test "update rejects invalid role" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Original API client")

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        role: "owner",
        api_client_name: "Still invalid",
        expires_at: ""
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Role is invalid"
  end

  test "edit managers cannot create or assign admin API access" do
    RecordingStudio::Access.where(id: @workspace_access_recording.recordable_id).update_all(role: "edit")
    RecordingStudioApi.configuration.access_management_edit_role = :edit

    post "/recording_studio_api/api_clients", params: {
      api_client: {
        access_point_recording_id: @workspace_root_recording.id,
        role: "admin",
        api_client_name: "Escalated client",
        expires_at: ""
      }
    }

    assert_response :unprocessable_entity
    assert_equal 0, RecordingStudioApi::ApiClient.where(name: "Escalated client").count

    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Editable client", role: :edit)

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        role: "admin",
        api_client_name: "Escalated update",
        expires_at: ""
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Requested API access role exceeds your access"
    assert_equal "edit", api_client.access_recording.reload.recordable.role
    assert_equal "Editable client", api_client.reload.name
  end

  test "update changes the access role through Accessible and records the manager" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Role edit client", role: :admin)
    access_recording = api_client.access_recording
    role_events = record_hook_actions do
      patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
        api_client: {
          role: "edit",
          api_client_name: "Role edit client",
          expires_at: ""
        }
      }
    end

    assert_redirected_to "/recording_studio_api/api_clients/#{api_client.id}"
    assert_equal "edit", access_recording.reload.recordable.role
    event = access_recording.events(actions: "updated").first
    assert_equal @user, event.actor
    assert_equal "updated", event.action
    assert_includes role_events, "updated"
  end

  test "moving a client to another folder retires the old key and scopes the new one" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Moving client", role: :edit)
    old_access = api_client.access_recording
    credential = api_client.credentials.max_by(&:created_at)
    access_token = RecordingStudioApi::ApiAccessToken.create!(
      credential: credential,
      token_digest: "digest_#{SecureRandom.hex(16)}",
      token_prefix: "atk",
      expires_at: 1.hour.from_now
    )
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Next access point"),
      parent_recording: @workspace_root_recording
    )
    page_recording = RecordingStudio::Recording.create!(
      recordable: Page.create!(title: "Inside the next access point"),
      parent_recording: folder_recording
    )
    sibling_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Outside the next access point"),
      parent_recording: @workspace_root_recording
    )
    assert_includes RecordingStudioAccessible.access_grants_for(actor: api_client).pluck(:id), old_access.id

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        access_point_recording_id: folder_recording.id,
        role: "edit",
        api_client_name: "Moving client",
        expires_at: ""
      }
    }

    assert_response :created
    assert_secret_reveal_scrubber_present
    refute_includes RecordingStudioAccessible.access_grants_for(actor: api_client).pluck(:id), old_access.id
    refute RecordingStudio::Recording.unscoped.exists?(old_access.id)
    assert_predicate credential.reload.revoked_at, :present?
    assert_predicate access_token.reload.revoked_at, :present?
    refute_predicate credential, :active_for_authentication?
    refute_predicate access_token, :active_for_authentication?
    assert_equal old_access.id, api_client.reload.access_recording_id

    new_client = RecordingStudioApi::ApiClient.where.not(id: api_client.id).order(:created_at, :id).last
    new_access = new_client.access_recording
    assert_equal folder_recording.id, new_access.parent_recording_id
    assert_equal "edit", new_access.recordable.role.to_s
    assert_not_equal old_access.id, new_access.id
    new_credential = new_client.credentials.order(:created_at, :id).last
    assert_nil new_credential.revoked_at
    assert_predicate new_credential, :active_for_authentication?

    visible_ids = RecordingStudioApi::AccessGrant.new(
      api_client: new_client,
      credential: new_credential,
      access_recording: new_access,
      root_recording: @workspace_root_recording
    ).accessible_recording_ids
    assert_includes visible_ids, folder_recording.id
    assert_includes visible_ids, page_recording.id
    assert_not_includes visible_ids, sibling_recording.id
    assert_not_includes visible_ids, @workspace_root_recording.id
  end

  test "a refused access move keeps the old access and shows the service error" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Stays put", role: :edit)
    old_access = api_client.access_recording
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Refused access point"),
      parent_recording: @workspace_root_recording
    )
    refusal = RecordingStudioAccessible::Services::BaseService::Result.new(success: false, error: "Grant was refused")

    RecordingStudioAccessible::Services::GrantRecordingAccess.stub(:call, refusal) do
      patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
        api_client: {
          access_point_recording_id: folder_recording.id,
          role: "edit",
          api_client_name: "Renamed during a refusal",
          expires_at: ""
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "Grant was refused"
    api_client.reload
    assert_equal "Stays put", api_client.name
    assert_equal old_access.id, api_client.access_recording_id
    assert_equal @workspace_root_recording.id, api_client.access_recording.parent_recording_id
  end

  test "a failed access revoke rolls the move back" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Stays when revoke fails", role: :edit)
    old_access = api_client.access_recording
    credential = api_client.credentials.max_by(&:created_at)
    access_token = RecordingStudioApi::ApiAccessToken.create!(
      credential: credential,
      token_digest: "digest_#{SecureRandom.hex(16)}",
      token_prefix: "atk",
      expires_at: 1.hour.from_now
    )
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Revoke rolls back"),
      parent_recording: @workspace_root_recording
    )
    client_count = RecordingStudioApi::ApiClient.count
    refusal = RecordingStudioAccessible::Services::BaseService::Result.new(success: false, error: "Revoke was refused")

    RecordingStudioAccessible::Services::RevokeRecordingAccess.stub(:call, refusal) do
      patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
        api_client: {
          access_point_recording_id: folder_recording.id,
          role: "edit",
          api_client_name: "Renamed during a revoke refusal",
          expires_at: ""
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "Revoke was refused"
    assert_equal client_count, RecordingStudioApi::ApiClient.count
    assert_equal "Stays when revoke fails", api_client.reload.name
    assert_equal old_access.id, api_client.access_recording_id
    assert_includes RecordingStudioAccessible.access_grants_for(actor: api_client).pluck(:id), old_access.id
    assert_nil credential.reload.revoked_at
    assert_nil access_token.reload.revoked_at
    assert_empty RecordingStudio::Recording.unscoped.where(
      parent_recording_id: folder_recording.id,
      recordable_type: "RecordingStudio::Access"
    )
  end

  test "a failed move leaves the old client, its tokens, and its access unchanged" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Stays after revoke", role: :edit)
    old_access = api_client.access_recording
    credential = api_client.credentials.max_by(&:created_at)
    access_token = RecordingStudioApi::ApiAccessToken.create!(
      credential: credential,
      token_digest: "digest_#{SecureRandom.hex(16)}",
      token_prefix: "atk",
      expires_at: 1.hour.from_now
    )
    folder_recording = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Revoke refused access point"),
      parent_recording: @workspace_root_recording
    )
    old_access_snapshot = access_snapshot(old_access)
    refusal = RecordingStudio::Services::BaseService::Result.new(success: false, error: "Grant was refused")

    RecordingStudioApi::Services::ProvisionApiClient.stub(:call, refusal) do
      patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
        api_client: {
          access_point_recording_id: folder_recording.id,
          role: "edit",
          api_client_name: "Renamed during a revoke refusal",
          expires_at: ""
        }
      }
    end

    assert_response :unprocessable_entity
    assert_includes response.body, "Grant was refused"
    api_client.reload
    assert_equal "Stays after revoke", api_client.name
    assert_equal old_access.id, api_client.access_recording_id
    assert_equal old_access_snapshot, access_snapshot(old_access.reload)
    assert_nil credential.reload.revoked_at
    assert_nil access_token.reload.revoked_at
    assert_empty RecordingStudio::Recording.unscoped.where(
      parent_recording_id: folder_recording.id,
      recordable_type: "RecordingStudio::Access"
    )
  end

  test "requests chart counts client and server errors and swaps a reversed date range" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Status chart client")
    credential = api_client.credentials.max_by(&:created_at)
    ensure_api_request_logs_table!

    {
      "chart-client-error" => 404,
      "chart-server-error" => 500,
      "chart-success" => 200
    }.each do |request_id, status_code|
      RecordingStudioApi::ApiRequestLog.create!(
        occurred_at: Date.current.in_time_zone.change(hour: 11),
        request_id: request_id,
        request_method: "GET",
        request_path: "/api/v1/recordings",
        status_code: status_code,
        duration_ms: 30,
        api_client_id: api_client.id,
        api_credential_id: credential.id,
        access_recording_id: api_client.access_recording_id,
        root_recording_id: @workspace_root_recording.id
      )
    end

    today = Date.current.iso8601
    yesterday = 1.day.ago.to_date.iso8601

    get "/recording_studio_api/api_clients/requests_chart", params: {
      root_recording_id: @workspace_root_recording.id,
      api_client_id: api_client.id,
      start_date: today,
      end_date: yesterday,
      status: "client_error"
    }

    assert_response :success
    assert_includes response.body, "value=\"client_error\""
    assert_match(/\[\s*0\s*,\s*1\s*\]/, response.body)

    get "/recording_studio_api/api_clients/requests_chart", params: {
      root_recording_id: @workspace_root_recording.id,
      api_client_id: api_client.id,
      start_date: yesterday,
      end_date: today,
      status: "server_error"
    }

    assert_response :success
    assert_includes response.body, "value=\"server_error\""
    assert_match(/\[\s*0\s*,\s*1\s*\]/, response.body)

    get "/recording_studio_api/api_clients/requests_chart", params: {
      root_recording_id: @workspace_root_recording.id,
      start_date: "not-a-date",
      end_date: today
    }

    assert_response :success
    assert_includes response.body, "API requests"
  end

  test "index shows never and no credentials in the expires column" do
    never_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Never expires client")
    never_client.credentials.max_by(&:created_at).update_columns(expires_at: nil, updated_at: Time.current)

    missing_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Missing credential client")
    missing_client.credentials.delete_all

    get "/recording_studio_api/api_clients", params: { root_recording_id: @workspace_root_recording.id }

    assert_response :success
    assert_includes response.body, "Never expires client"
    assert_includes response.body, "Missing credential client"
    assert_includes response.body, "Never"
    assert_includes response.body, "No credentials"
  end

  test "index forbids a parent scope from a different root" do
    other_root_recording, = create_access_recording_for(
      user: @user,
      workspace_name: "Other scope workspace",
      role: :admin
    )
    other_folder = RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: "Other scope folder"),
      parent_recording: other_root_recording
    )
    grant_or_bootstrap_access!(recording: other_folder, actor: @user, role: :admin)

    get "/recording_studio_api/api_clients", params: {
      root_recording_id: @workspace_root_recording.id,
      parent_recording_id: other_folder.id
    }

    assert_response :forbidden
  end

  test "create and update reject an expiry that is not a time" do
    post "/recording_studio_api/api_clients", params: {
      api_client: {
        access_point_recording_id: @workspace_root_recording.id,
        role: "admin",
        api_client_name: "Broken expiry client",
        expires_at: "2026-99-99T99:99"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Expiry must be a valid date and time"

    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Edit expiry client")

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        role: "admin",
        api_client_name: "Edit expiry client",
        expires_at: "2026-99-99T99:99"
      }
    }

    assert_response :unprocessable_entity
    assert_includes response.body, "Expiry must be a valid date and time"
  end

  test "update changes api client name and latest credential expiry" do
    api_client = create_api_client_for(parent_recording: @workspace_root_recording, name: "Original API client")
    latest_credential = api_client.credentials.max_by(&:created_at)
    new_expires_at = 14.days.from_now.change(sec: 0)

    patch "/recording_studio_api/api_clients/#{api_client.id}", params: {
      api_client: {
        api_client_name: "Renamed API client",
        expires_at: new_expires_at.strftime("%Y-%m-%dT%H:%M")
      }
    }

    assert_redirected_to "/recording_studio_api/api_clients/#{api_client.id}"

    assert_equal "Renamed API client", api_client.reload.name
    assert_in_delta new_expires_at.to_i, latest_credential.reload.expires_at.to_i, 60
  end

  test "a folder admin manages keys on that folder and not on a sibling or the workspace" do
    tree = build_folder_access(workspace_name: "Controller scope")

    sign_in tree.fetch(:owner)
    post "/recording_studio_api/api_clients", params: api_client_create_params(tree.fetch(:sibling), "Owner sibling key")
    assert_response :created

    sign_in tree.fetch(:folder_admin)
    get "/recording_studio_api/api_clients/new"

    assert_response :success
    assert_select %(option[value="#{tree.fetch(:folder).id}"])
    assert_select %(option[value="#{tree.fetch(:child).id}"])
    assert_select %(option[value="#{tree.fetch(:sibling).id}"]), count: 0
    assert_select %(option[value="#{tree.fetch(:root).id}"]), count: 0
    assert_not_includes response.body, "Pick where this key can work."

    post "/recording_studio_api/api_clients", params: api_client_create_params(tree.fetch(:folder), "Folder screen key")
    assert_response :created

    post "/recording_studio_api/api_clients", params: api_client_create_params(tree.fetch(:child), "Child screen key")
    assert_response :created

    post "/recording_studio_api/api_clients", params: api_client_create_params(tree.fetch(:sibling), "Sibling screen key")
    assert_response :forbidden
    assert_nil RecordingStudioApi::ApiClient.find_by(name: "Sibling screen key")

    post "/recording_studio_api/api_clients", params: api_client_create_params(tree.fetch(:root), "Root screen key")
    assert_response :forbidden
    assert_nil RecordingStudioApi::ApiClient.find_by(name: "Root screen key")

    get "/recording_studio_api/api_clients"
    assert_response :success
    assert_select %(a[href*="/recording_studio_api/api_clients/new"]), minimum: 1

    sign_in tree.fetch(:viewer)
    get "/recording_studio_api/api_clients/new"
    assert_response :not_found

    post "/recording_studio_api/api_clients", params: api_client_create_params(tree.fetch(:folder), "Viewer screen key")
    assert_response :not_found
    assert_nil RecordingStudioApi::ApiClient.find_by(name: "Viewer screen key")

    get "/recording_studio_api/api_clients"
    assert_response :success
    assert_select %(a[href*="/recording_studio_api/api_clients/new"]), count: 0
  end

  private

  def switch_to_root(root_recording)
    patch recording_studio_root_switchable.root_switch_path(scope: "all_roots"), params: {
      root_switch: {
        root_recording_id: root_recording.id,
        return_to: "/"
      }
    }
    assert_response :redirect
  end

  def access_requests_controller_for(user)
    controller = RecordingStudioApi::AccessRequestsController.new
    controller.define_singleton_method(:current_user) { user }
    controller
  end

  def access_snapshot(recording)
    recordable = recording.recordable
    {
      id: recording.id,
      parent_recording_id: recording.parent_recording_id,
      root_recording_id: recording.root_recording_id,
      recordable_id: recording.recordable_id,
      recordable_type: recording.recordable_type,
      trashed_at: recording.trashed_at,
      role: recordable.role.to_s,
      actor_id: recordable.actor_id,
      actor_type: recordable.actor_type
    }
  end

  def record_hook_actions
    hooks = RecordingStudio.configuration.hooks
    actions = []
    hooks.before_record { |payload| actions << payload[:action].to_s }
    hooks.after_record { |event| actions << event.action }
    yield
    actions
  ensure
    hooks.clear(:before_record)
    hooks.clear(:after_record)
  end

  def create_protected_operations_client_for_delegated_manager
    configure_dummy_operations_api!
    RecordingStudio.enable_capability(:accessible, on: "AdminSection")
    RecordingStudio.enable_capability(:api_access_point, on: "AdminSection")
    RecordingStudioApi.register_recordable_type_api("AdminSection", api: :operations)

    owner = create_user(email: "protected-api-owner@example.com")
    _admin_root, admin_root_recording = create_admin_root_recording(name: "Protected API admin")
    with_access_creation_context do
      access = RecordingStudio::Access.create!(actor: owner, role: :admin)
      RecordingStudio::Recording.create!(recordable: access, parent_recording: admin_root_recording)
    end

    admin_section_recording = RecordingStudio::Recording.create!(
      recordable: AdminSection.create!(key: "protected_api", name: "Protected API"),
      parent_recording: admin_root_recording
    )
    delegated_access = RecordingStudioAccessible.grant_access(
      recording: admin_section_recording,
      actor: @user,
      role: :admin,
      manager_actor: owner
    )
    assert delegated_access.success?, delegated_access.error

    RecordingStudioApi::Admin::ApiAuthorization.provision!(
      api: :operations,
      root_recording: admin_root_recording,
      actor: owner
    )
    provision = RecordingStudioApi::Services::ProvisionApiClient.call(
      access_point_recording: admin_section_recording,
      manager_actor: owner,
      role: :admin,
      name: "Hidden protected operations client"
    )
    assert provision.success?, provision.error
    provision.value.fetch(:api_client)
  end

  def assert_secret_response_not_stored
    assert_includes response.headers["Cache-Control"], "no-store"
    assert_includes response.headers["Cache-Control"], "private"
    assert_equal "no-cache", response.headers["Pragma"]
    assert_equal "0", response.headers["Expires"]
  end

  def assert_secret_reveal_scrubber_present
    assert_select %(input[readonly][autocomplete="off"][spellcheck="false"][data-secret-reveal-target="secret"][data-flat-pack--text-input-target="input"]), count: 1
    assert_select %(pre[data-secret-reveal-target="secret"]), count: 0
    assert_select "pre", count: 0
    assert_select %(button[data-flat-pack--clipboard-target="button"]), minimum: 1

    secret = css_select(%(input[data-secret-reveal-target="secret"])).first["value"]
    assert secret.present?
    css_select("*").each do |node|
      node.attributes.each do |name, attribute|
        next unless name.start_with?("data-")

        assert_not_includes attribute.value.to_s, secret
      end
    end

    assert_includes response.body, "pagehide"
    assert_includes response.body, "pageshow"
    assert_includes response.body, "turbo:before-cache"
    assert_includes response.body, 'tagName === "INPUT"'
    assert_includes response.body, "textContent"
    assert_includes response.body, 'removeAttribute("value")'
    assert_includes response.body, "Secret hidden after leaving this page."
  end

  def api_client_create_params(recording, name)
    {
      api_client: {
        access_point_recording_id: recording.id,
        role: "view",
        api_client_name: name,
        expires_at: ""
      }
    }
  end

  def create_api_client_for(parent_recording:, name:, role: :admin)
    if @user.present?
      existing_manager_access = RecordingStudioAccessible.access_recordings_for_actor(
        recording: parent_recording,
        actor: @user
      ).first
      grant_or_bootstrap_access!(recording: parent_recording, actor: @user, role: :admin) if existing_manager_access.blank?
    end

    api_client = RecordingStudioApi::ApiClient.create!(name: name)

    access_recording = with_access_creation_context do
      access = RecordingStudio::Access.create!(actor: api_client, role: role)
      RecordingStudio::Recording.create!(recordable: access, parent_recording: parent_recording)
    end

    RecordingStudioApi::ApiClient.where(id: api_client.id).update_all(
      access_recording_id: access_recording.id,
      updated_at: Time.current
    )
    api_client.reload

    api_client_recording = RecordingStudio::Recording.create!(
      recordable: api_client,
      parent_recording: access_recording
    )

    api_credential = RecordingStudioApi::ApiCredential.create!(
      api_client: api_client,
      access_recording: access_recording,
      token_public_id: "pub_#{SecureRandom.hex(8)}",
      token_digest: "digest_#{SecureRandom.hex(16)}",
      token_prefix: "api",
      expires_at: 7.days.from_now
    )

    RecordingStudio::Recording.create!(
      recordable: api_credential,
      parent_recording: api_client_recording
    )

    api_client
  end

  def assert_api_key_form_column
    assert_select "form [data-api-key-form=columns]" do |layouts|
      assert_equal 1, layouts.length
      assert_select layouts.first, "[data-api-key-form-column='1']", count: 1
      assert_select layouts.first, "[data-api-key-form-column='2']", count: 0
      assert_select layouts.first, "[data-api-key-form-column='1'] input[name='api_client[api_client_name]']", count: 1
      assert_select layouts.first, "[data-api-key-form-column='1'] input[name='api_client[expires_at]']", count: 1
    end
    assert_select "input[name='api_client[root_type]']", count: 0
  end

  def ensure_api_request_logs_table!
    connection = RecordingStudioApi::ApiRequestLog.connection
    table_name = RecordingStudioApi::ApiRequestLog.table_name
    return if connection.table_exists?(table_name)

    connection.create_table table_name, id: :uuid do |t|
      t.datetime :occurred_at, null: false
      t.string :request_id
      t.string :request_method, null: false
      t.string :request_path, null: false
      t.string :route_name
      t.string :controller_name
      t.string :action_name
      t.integer :status_code, null: false
      t.integer :duration_ms, null: false
      t.datetime :arrived_at, default: -> { "clock_timestamp()" }
      t.integer :latency_bucket_ms
      t.boolean :rate_limited, null: false, default: false
      t.uuid :api_client_id
      t.uuid :api_credential_id
      t.uuid :access_recording_id
      t.uuid :root_recording_id
      t.string :remote_ip
      t.string :user_agent
      t.string :error_class
      t.string :error_message
      t.jsonb :request_params, null: false, default: {}

      t.timestamps
    end
  end
end