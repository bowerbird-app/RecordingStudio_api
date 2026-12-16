# frozen_string_literal: true

unless defined?(Dummy::Application)
  ENV["RAILS_ENV"] = "test"
  require_relative "../test_helper"
  require_relative "../dummy/config/environment"
end
require "rails/test_help"
require_relative "recording_studio_authorized_writes"

RecordingStudioAuthorizedWrites.install!

module ApiDummyHelpers # rubocop:disable Metrics/ModuleLength
  TEST_PASSWORD = "ApiAuthPassword!2026"

  def with_access_creation_context(&)
    if defined?(RecordingStudioAccessible::AccessCreationContext)
      RecordingStudioAccessible::AccessCreationContext.allow(&)
    else
      yield
    end
  end

  def reset_recording_studio_api_configuration!
    configuration = RecordingStudioApi::Configuration.new
    # Deterministic tests: disable unauthenticated rate limits and open public management auth.
    configuration.rate_limit_oauth_enabled = false
    configuration.rate_limit_api_pre_auth_enabled = false
    configuration.rate_limit_api_failed_auth_enabled = false
    configuration.rate_limit_api_enabled = false
    configuration.rate_limit_fail_closed = false
    # These fixtures omit field types. A fresh configuration still raises in test.
    configuration.raise_on_untyped_output_fields = false
    configuration.root_type = "Workspace"
    RecordingStudioApi.instance_variable_set(:@configuration, configuration)
    RecordingStudioApi::Concerns::RateLimiting.reset_redis_client!
    RecordingStudioApi::RateLimit::ProcessWindow.reset!
    RecordingStudioApi::IdempotencyStore.reset_fallback_notice!
    RecordingStudioApi::Admin::Queries::AdminApiCredentialsQuery.clear_cache!
    RecordingStudioApi::ApiRequestLogBatch.clear!
    RecordingStudioApi.register_default_capability_actions!
    RecordingStudioApi.register_default_resource_actions!
    register_dummy_capability_actions!
    register_dummy_recordable_type_apis!
  end

  def configure_dummy_operations_api!
    RecordingStudioApi.configuration.api(:operations) do |api|
      api.openapi_title = "Recording Studio Operations API"
      api.openapi_description = "Read-only operational access for trusted administrators and automation."
      api.documentation_enabled = true
      api.documentation_access = lambda do |controller:, actor:, api:|
        root_recording = controller.send(:current_root_recording)
        controller.send(:admin_root_current?) && RecordingStudioApi::Admin::ApiAuthorization.authorized?(
          actor: actor,
          api: api,
          root_recording: root_recording,
          role: RecordingStudioApi.configuration.access_management_view_role
        )
      end
      api.default_access = :read_only
      api.root_type = "AdminRoot"
    end
    return if RecordingStudioApi.recordable_registration_for("AdminRoot", api: :operations)

    RecordingStudioApi.register_recordable_type_api(
      "AdminRoot",
      api: :operations,
      operations: %i[index show],
      serializer: ->(recordable, **) { { name: recordable.name } },
      output_keys: %i[name],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            name: { type: "string" }
          }
        }
      }
    )
  end

  def reset_recording_studio_capabilities!
    configuration = RecordingStudio.configuration
    configuration.instance_variable_set(:@capabilities, {})
    configuration.instance_variable_set(:@capability_options, {})
    RecordingStudio.enable_capability(:accessible, on: "Workspace")
    RecordingStudio.enable_capability(:accessible, on: "Folder")
    RecordingStudio.enable_capability(:accessible, on: "Page")
    RecordingStudio.enable_capability(:accessible, on: "AdminRoot") if defined?(AdminRoot)
    RecordingStudio.enable_capability(:api_access_point, on: "Workspace")
    RecordingStudio.enable_capability(:api_access_point, on: "Folder")
    RecordingStudio.enable_capability(:api_access_point, on: "AdminRoot") if defined?(AdminRoot)
    RecordingStudio.enable_capability(:movable, on: "Folder")
    RecordingStudio.enable_capability(:trashable, on: "Folder")
    RecordingStudioAuthorizedWrites.install!
  end

  def create_user(email: "api-user-#{SecureRandom.hex(4)}@example.com")
    User.find_or_create_by!(email: email) do |user|
      user.password = TEST_PASSWORD
      user.password_confirmation = TEST_PASSWORD
    end
  end

  def create_admin_root_recording(name: "Admin")
    ensure_admin_root_tables!
    admin_root = AdminRoot.find_or_create_by!(name: name)

    [admin_root, RecordingStudio::Recording.find_or_create_by!(recordable: admin_root)]
  end

  def ensure_admin_root_tables!
    connection = ActiveRecord::Base.connection

    unless connection.table_exists?(:admin_roots)
      connection.create_table :admin_roots, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
        t.string :name, null: false

        t.timestamps
      end
    end

    return if connection.table_exists?(:admin_sections)

    connection.create_table :admin_sections, id: :uuid, default: -> { "gen_random_uuid()" } do |t|
      t.string :key, null: false
      t.string :name, null: false

      t.timestamps
    end
    connection.add_index :admin_sections, :key, unique: true
  end

  def create_access_recording_for(user:, workspace_name: "Workspace #{SecureRandom.hex(4)}", role: :admin)
    Current.actor = user
    Current.impersonator = nil if defined?(Current) && Current.respond_to?(:impersonator=)
    workspace = Workspace.create!(name: workspace_name)
    root_recording = RecordingStudio::Recording.create!(recordable: workspace)
    access_recording = grant_or_bootstrap_access!(
      recording: root_recording,
      actor: user,
      role: role
    )

    [root_recording, access_recording]
  end

  def create_page_recording(root_recording:, parent_recording: nil, folder_name: "Folder #{SecureRandom.hex(4)}", page_title: "Page #{SecureRandom.hex(4)}")
    parent_recording ||= root_recording
    folder = Folder.create!(name: folder_name)
    folder_recording = RecordingStudio::Recording.create!(recordable: folder, parent_recording: parent_recording)
    page = Page.create!(title: page_title)

    RecordingStudio::Recording.create!(recordable: page, parent_recording: folder_recording)
  end

  def issue_oauth_access_token_for(access_recording:, name: "OAuth client")
    payload = provision_api_client_for(access_recording: access_recording, name: name)

    token_result = RecordingStudioApi::Services::IssueOauthAccessToken.call(
      grant_type: "client_credentials",
      client_id: payload.fetch(:credential).oauth_client_id,
      client_secret: payload.fetch(:token)
    )

    raise token_result.error.to_s unless token_result.success?

    token_result.value.fetch(:access_token)
  end

  def register_delegated_oauth_access_token(credential:, token:, public_client: true)
    client = credential.api_client
    if public_client
      def client.registered_for_api?(request_api)
        return true if api_key == "public"

        api_key == request_api.to_s
      end
    else
      def client.registered_for_api?(request_api)
        api_key == request_api.to_s
      end
    end

    authenticator = Class.new do
      def initialize(token, credential)
        @token = token
        @credential = credential
      end

      def valid_format?(candidate)
        candidate.to_s.start_with?("rsoauth_at_")
      end

      def call(token:)
        { credential: @credential } if token == @token
      end
    end.new(token, credential)

    RecordingStudioApi.register_token_authenticator(authenticator)
    token
  end

  def delegated_oauth_access_token
    "rsoauth_at_#{SecureRandom.urlsafe_base64(32)}"
  end

  # Named-API credentials belong to the root type that API declares. A workspace
  # access recording cannot mint an operations token; this hangs one on an admin root.
  def bind_access_recording_to_api(api, access_recording)
    api_name = api.to_s
    return access_recording if api_name.blank? || api_name == "public"

    definition = RecordingStudioApi.configuration.api(api_name)
    definition.root_type = "AdminRoot" if definition.root_type.blank?
    register_admin_root_on_api!(api_name)

    parent = access_recording&.parent_recording
    return access_recording if parent&.recordable_type.to_s == definition.root_type.to_s

    actor = access_recording.recordable.actor
    _recordable, recording = create_admin_root_recording(name: "Ops #{SecureRandom.hex(4)}")
    grant_or_bootstrap_access!(recording: recording, actor: actor, role: :admin)
  end

  def register_admin_root_on_api!(api_name)
    return if RecordingStudioApi.recordable_registration_for("AdminRoot", api: api_name)

    RecordingStudioApi.register_recordable_type_api(
      "AdminRoot",
      api: api_name,
      operations: %i[index show],
      serializer: ->(recordable, **) { { name: recordable.name } },
      output_keys: %i[name]
    )
  end

  def issue_api_token_for(access_recording:, api:, name:)
    bound = bind_access_recording_to_api(api, access_recording)
    payload = provision_api_client_for(access_recording: bound, name: name)
    token_result = RecordingStudioApi::Services::IssueOauthAccessToken.call(
      grant_type: "client_credentials",
      client_id: payload.fetch(:credential).oauth_client_id,
      client_secret: payload.fetch(:token),
      api: api
    )
    raise token_result.error.to_s unless token_result.success?

    [token_result.value.fetch(:access_token), bound.parent_recording]
  end

  def create_admin_section_recording(root_recording:, name: "Section #{SecureRandom.hex(4)}")
    ensure_admin_root_tables!
    section = AdminSection.create!(key: "section-#{SecureRandom.hex(4)}", name: name)
    RecordingStudio::Recording.create!(recordable: section, parent_recording: root_recording)
  end

  def provision_api_client_for(access_recording:, name: "OAuth client")
    provision_result = RecordingStudioApi::Services::ProvisionApiClient.call(
      access_point_recording: access_point_recording_for(access_recording),
      manager_actor: access_manager_for(access_recording),
      role: access_recording.recordable.role,
      name: name
    )

    raise provision_result.error unless provision_result.success?

    provision_result.value
  end

  def access_point_recording_for(access_recording)
    access_recording.parent_recording
  end

  def access_manager_for(access_recording)
    access_point_recording = access_point_recording_for(access_recording)
    actor = access_recording.recordable.actor

    return actor if RecordingStudioApi::AccessManagementPolicy.new(actor: actor).can_manage_recording?(access_point_recording)

    manager = create_user(email: "api-access-manager-#{SecureRandom.hex(4)}@example.com")
    grant_or_bootstrap_access!(
      recording: access_point_recording,
      actor: manager,
      role: RecordingStudioApi.configuration.access_management_edit_role
    )
    manager
  end

  def create_access_recording(parent_recording:, user:, role:)
    grant_or_bootstrap_access!(recording: parent_recording, actor: user, role: role)
  end

  def grant_or_bootstrap_access!(recording:, actor:, role:)
    existing = RecordingStudioAccessible.access_recordings_for_actor(
      recording: recording,
      actor: actor
    ).first
    return existing if existing.present? && existing.recordable.role.to_s == role.to_s

    result = RecordingStudioAccessible.grant_access(
      recording: recording,
      actor: actor,
      role: role,
      manager_actor: actor
    )
    return result.value if result.success?

    manager = managing_actor_for_grant(recording)
    if manager && manager != actor
      granted = RecordingStudioAccessible.grant_access(
        recording: recording,
        actor: actor,
        role: role,
        manager_actor: manager
      )
      return granted.value if granted.success?
    end

    if role.to_s == "admin"
      bootstrap = RecordingStudioAccessible.bootstrap_owner_access!(recording: recording, actor: actor)
      return bootstrap.value if bootstrap.success?
    end

    with_access_creation_context do
      access = RecordingStudio::Access.create!(actor: actor, role: role)
      RecordingStudio::Recording.create!(recordable: access, parent_recording: recording)
    end
  end

  # A person cannot grant access to themselves. Use someone who already
  # manages the recording, or its root, so the grant is one authorized? can see.
  def managing_actor_for_grant(recording)
    candidates = [recording, recording.root_recording_or_self].compact.uniq
    candidates.each do |candidate|
      entry = RecordingStudioAccessible.actors_with_access(recording: candidate, minimum_role: :admin).first
      return entry.actor if entry&.actor
    end
    nil
  end

  def register_dummy_recordable_type_apis!
    RecordingStudioApi.register_recordable_type_api(
      "Workspace",
      serializer: ->(recordable, **) { { name: recordable.name } },
      output_keys: %i[name],
      sortable_attributes: %i[name],
      writable_attributes: %i[name],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            name: { type: "string", description: "Workspace attributes." }
          },
          required: ["name"]
        }
      }
    )

    RecordingStudioApi.register_recordable_type_api(
      "Folder",
      serializer: ->(recordable, **) { { name: recordable.name } },
      output_keys: %i[name],
      sortable_attributes: %i[name],
      writable_attributes: %i[name],
      capability_actions: %i[move],
      openapi: {
        details_schema: {
          type: "object",
          properties: {
            name: { type: "string", description: "Folder attributes." }
          },
          required: ["name"]
        }
      }
    )
  end

  def register_dummy_capability_actions!; end

  def build_folder_access(workspace_name: "Scoped workspace #{SecureRandom.hex(2)}")
    owner = create_user
    root_recording, = create_access_recording_for(user: owner, workspace_name: workspace_name, role: :admin)
    folder = nested_folder_recording("Managed folder", root_recording)
    child = nested_folder_recording("Managed child", folder)
    sibling = nested_folder_recording("Sibling folder", root_recording)
    folder_admin = create_user
    viewer = create_user

    grant_or_bootstrap_access!(recording: root_recording, actor: folder_admin, role: :view)
    grant_or_bootstrap_access!(recording: folder, actor: folder_admin, role: :admin)
    grant_or_bootstrap_access!(recording: folder, actor: viewer, role: :view)

    {
      owner: owner,
      root: root_recording,
      folder: folder,
      child: child,
      sibling: sibling,
      folder_admin: folder_admin,
      viewer: viewer
    }
  end

  def api_scope_missing_message(recordable_type, api: :public)
    RecordingStudioApi::ScopedRecording.missing_message(recordable_type, api: api)
  end

  def unauthorized_role_message(role)
    RecordingStudioApi::AuthorizationError.for_required_role(role)
  end

  def api_type_mismatch_message(expected, actual)
    "Expected a #{expected}, but this id is a #{actual}. Pass the id of a #{expected} recording (the id returned when that resource was created or looked up)."
  end

  def nested_folder_recording(name, parent)
    RecordingStudio::Recording.create!(
      recordable: Folder.create!(name: name),
      parent_recording: parent
    )
  end

  # A parentless recording of a non-root type. Core stores root_recording_id = id
  # on every parentless insert, so this row still looks like a root in that column.
  def create_orphan_recording(parent_recording:, title: "Orphan page #{SecureRandom.hex(4)}")
    page = Page.create!(title: title)
    recording = RecordingStudio::Recording.create!(recordable: page, parent_recording: parent_recording)
    recording.update_columns(
      parent_recording_id: nil,
      root_recording_id: recording.id,
      updated_at: Time.current
    )
    recording.reload
  end
end
