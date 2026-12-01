# frozen_string_literal: true

require_relative "../../../support/api_dummy_helpers"

class ApiV1TokenOwnerAccessTest < ActionDispatch::IntegrationTest
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "a revoked owner hides the token's records" do
    owner = create_user
    root, owner_access = create_access_recording_for(user: owner, role: :admin)
    page = create_page_recording(root_recording: root)
    other = create_user
    grant_or_bootstrap_access!(recording: root, actor: other, role: :admin)
    token, client = issue_owner_token(access_point: root, manager: owner, role: :admin, name: "Owner key")

    assert_equal owner, client.owner
    get "/recording_studio_api/api/v1/pages/#{page.id}", headers: bearer(token)
    assert_response :success

    revoked = RecordingStudioAccessible::Services::RevokeRecordingAccess.call(
      recording: root,
      access_recording: owner_access,
      manager_actor: other,
      allow_last_admin_removal: true
    )
    assert revoked.success?

    get "/recording_studio_api/api/v1/pages", headers: bearer(token)
    assert_response :unauthorized

    get "/recording_studio_api/api/v1/pages/#{page.id}", headers: bearer(token)
    assert_response :unauthorized

    grant = grant_for(client)
    assert_not_includes grant.accessible_recordings.pluck(:id), page.id
  end

  test "an operations token stops working when its owner loses the admin root" do
    configure_dummy_operations_api!
    RecordingStudioApi.register_default_resource_actions!(api: :operations)
    owner = create_user
    _admin_root, admin_root = create_admin_root_recording(name: "Ops access")
    owner_access = grant_or_bootstrap_access!(recording: admin_root, actor: owner, role: :admin)
    other = create_user
    grant_or_bootstrap_access!(recording: admin_root, actor: other, role: :admin)
    token, client = issue_owner_token(access_point: admin_root, manager: owner, role: :admin, name: "Ops key")

    assert_equal "operations", client.api_key
    get "/recording_studio_api/apis/operations/v1/admin_roots/#{admin_root.id}", headers: bearer(token)
    assert_response :success

    revoked = RecordingStudioAccessible::Services::RevokeRecordingAccess.call(
      recording: admin_root,
      access_recording: owner_access,
      manager_actor: other,
      allow_last_admin_removal: true
    )
    assert revoked.success?

    get "/recording_studio_api/apis/operations/v1/admin_roots/#{admin_root.id}", headers: bearer(token)
    assert_response :unauthorized
  end

  test "a delegated token stops when the authorizing user loses the root" do
    keeper = create_user(email: "delegated-keeper@example.com")
    root, = create_access_recording_for(user: keeper, role: :admin)
    authorizer = create_user(email: "delegated-authorizer@example.com")
    authorizer_access = grant_or_bootstrap_access!(recording: root, actor: authorizer, role: :admin)
    page = create_page_recording(root_recording: root)
    provisioned = RecordingStudioApi::Services::ProvisionApiClient.call(
      access_point_recording: root,
      manager_actor: keeper,
      role: :admin,
      name: "Delegated key"
    )
    assert provisioned.success?, provisioned.error

    authorization = Struct.new(:manager_actor).new(authorizer)
    credential = DelegatedOwnerCredential.new(
      api_client: provisioned.value.fetch(:api_client),
      access_recording: provisioned.value.fetch(:api_client).access_recording,
      authorization: authorization
    )
    token = register_delegated_oauth_access_token(
      credential: credential,
      token: delegated_oauth_access_token
    )

    get "/recording_studio_api/api/v1/pages/#{page.id}", headers: bearer(token)
    assert_response :success

    revoked = RecordingStudioAccessible::Services::RevokeRecordingAccess.call(
      recording: root,
      access_recording: authorizer_access,
      manager_actor: keeper,
      allow_last_admin_removal: true
    )
    assert revoked.success?

    get "/recording_studio_api/api/v1/pages/#{page.id}", headers: bearer(token)
    assert_response :unauthorized
  end

  test "a token anchored on a folder sees only that subtree" do
    owner = create_user
    root, = create_access_recording_for(user: owner, role: :admin)
    granted = folder("Granted", root)
    child = folder("Child", granted)
    sibling = folder("Sibling", root)
    child_page = create_page_recording(root_recording: root, parent_recording: child, page_title: "Inside")
    sibling_page = create_page_recording(root_recording: root, parent_recording: sibling, page_title: "Outside")
    token, = issue_owner_token(access_point: granted, manager: owner, role: :edit, name: "Folder key")

    queries = capture_sql do
      get "/recording_studio_api/api/v1/folders", params: { limit: 50 }, headers: bearer(token)
    end
    assert_response :success
    ids = JSON.parse(response.body).fetch("records").map { |row| row.fetch("id") }

    assert_includes ids, granted.id
    assert_includes ids, child.id
    assert_not_includes ids, sibling.id
    assert_not_includes ids, root.id
    assert(queries.any? { |sql| sql.include?("LIMIT") })
    queries.each { |sql| refute_includes sql, "covered" }

    page_calls = count_authorized_recordings do
      get "/recording_studio_api/api/v1/pages", params: { limit: 50 }, headers: bearer(token)
    end
    assert_equal 1, page_calls.fetch(:typed)
    assert_equal 1, page_calls.fetch(:plain)
    assert_response :success
    page_ids = JSON.parse(response.body).fetch("records").map { |row| row.fetch("id") }
    assert_includes page_ids, child_page.id
    assert_not_includes page_ids, sibling_page.id

    get "/recording_studio_api/api/v1/workspaces", headers: bearer(token)
    assert_response :success
    workspace_ids = JSON.parse(response.body).fetch("records").map { |row| row.fetch("id") }
    assert_not_includes workspace_ids, root.id

    get "/recording_studio_api/api/v1/folders/#{sibling.id}", headers: bearer(token)
    assert_response :not_found
  end

  test "a narrower grant role is enforced when the owner is an admin" do
    owner = create_user
    root, = create_access_recording_for(user: owner, role: :admin)
    page = create_page_recording(root_recording: root)
    token, = issue_owner_token(access_point: root, manager: owner, role: :view, name: "View key")

    get "/recording_studio_api/api/v1/pages", params: { limit: 50 }, headers: bearer(token)
    assert_response :success
    assert_includes JSON.parse(response.body).fetch("records").map { |row| row.fetch("id") }, page.id

    get "/recording_studio_api/api/v1/pages/#{page.id}", headers: bearer(token)
    assert_response :success

    patch "/recording_studio_api/api/v1/pages/#{page.id}",
          params: { title: "Blocked" },
          headers: bearer(token)
    assert_response :forbidden
    assert_equal unauthorized_role_message(:edit), JSON.parse(response.body).dig("error", "message")
    refute_equal "Blocked", page.recordable.reload.title
  end

  test "a narrower owner role is enforced when the grant is admin" do
    owner = create_user
    root, = create_access_recording_for(user: owner, role: :admin)
    page = create_page_recording(root_recording: root)
    other = create_user
    grant_or_bootstrap_access!(recording: root, actor: other, role: :admin)
    token, = issue_owner_token(access_point: root, manager: owner, role: :admin, name: "Admin key")

    downgraded = RecordingStudioAccessible.grant_access(
      recording: root,
      actor: owner,
      role: :view,
      manager_actor: other
    )
    assert downgraded.success?

    get "/recording_studio_api/api/v1/pages/#{page.id}", headers: bearer(token)
    assert_response :success

    patch "/recording_studio_api/api/v1/pages/#{page.id}",
          params: { title: "Blocked by owner" },
          headers: bearer(token)
    assert_response :forbidden
    refute_equal "Blocked by owner", page.recordable.reload.title
  end

  test "a root grant lists without a recursive walk" do
    owner = create_user
    root, = create_access_recording_for(user: owner, role: :admin)
    page = create_page_recording(root_recording: root)
    token, = issue_owner_token(access_point: root, manager: owner, role: :admin, name: "Root key")
    queries = capture_sql do
      get "/recording_studio_api/api/v1/pages?limit=50", headers: bearer(token)
    end

    assert_response :success
    ids = JSON.parse(response.body).fetch("records").map { |row| row.fetch("id") }
    assert_includes ids, page.id

    get "/recording_studio_api/api/v1/workspaces", headers: bearer(token)
    assert_response :success
    workspace_ids = JSON.parse(response.body).fetch("records").map { |row| row.fetch("id") }
    assert_includes workspace_ids, root.id

    sql = queries.join("\n")
    refute_includes sql, "WITH RECURSIVE"
    refute_includes sql, "scope_tree"
    assert_includes sql, "root_recording_id"
  end

  private

  def folder(name, parent)
    RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: name),
      parent_recording: parent
    )
  end

  def issue_owner_token(access_point:, manager:, role:, name:)
    provisioned = RecordingStudioApi::Services::ProvisionApiClient.call(
      access_point_recording: access_point,
      manager_actor: manager,
      role: role,
      name: name
    )
    raise provisioned.error.to_s unless provisioned.success?

    issued = RecordingStudioApi::Services::IssueOauthAccessToken.call(
      api: provisioned.value.fetch(:api_client).api_key,
      grant_type: "client_credentials",
      client_id: provisioned.value.fetch(:credential).oauth_client_id,
      client_secret: provisioned.value.fetch(:token)
    )
    raise issued.error.to_s unless issued.success?

    [issued.value.fetch(:access_token), provisioned.value.fetch(:api_client)]
  end

  def grant_for(client)
    access_recording = client.access_recording
    RecordingStudioApi::AccessGrant.new(
      api_client: client,
      credential: nil,
      access_recording: access_recording,
      root_recording: access_recording.root_recording
    )
  end

  class DelegatedOwnerCredential
    def initialize(api_client:, access_recording:, authorization:)
      @api_client = api_client
      @access_recording = access_recording
      @authorization = authorization
    end

    attr_reader :api_client, :authorization

    def oauth_authorization
      authorization
    end

    def effective_access_recording
      @access_recording
    end

    def effective_access_recording_id
      @access_recording.id
    end

    def active_for_authentication?
      true
    end

    def last_used_at
      nil
    end

    def update_column(*)
      nil
    end

    def revoke_tokens_on_expiry!(*); end
  end

  def bearer(token)
    { "Authorization" => "Bearer #{token}" }
  end

  # :typed is the page list. :plain is authorize! on the anchor.
  # A second plain call would be the unused untyped scope.
  def count_authorized_recordings
    calls = { typed: 0, plain: 0 }
    singleton = class << RecordingStudioAccessible; self; end
    singleton.alias_method(:authorized_recordings_without_count, :authorized_recordings)
    singleton.define_method(:authorized_recordings) do |*args, **kwargs, &block|
      typed = kwargs[:scope].respond_to?(:to_sql) && kwargs[:scope].to_sql.include?("recordable_type")
      calls[typed ? :typed : :plain] += 1
      authorized_recordings_without_count(*args, **kwargs, &block)
    end
    yield
    calls
  ensure
    singleton.alias_method(:authorized_recordings, :authorized_recordings_without_count)
    singleton.remove_method(:authorized_recordings_without_count)
  end

  def capture_sql(&)
    queries = []
    subscriber = lambda do |_name, _start, _finish, _id, payload|
      sql = payload[:sql].to_s
      next if payload[:name] == "SCHEMA"
      next if sql.match?(/\A(?:BEGIN|COMMIT|ROLLBACK|SAVEPOINT|RELEASE)/i)

      queries << sql.squish
    end
    ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record", &)
    queries
  end
end
