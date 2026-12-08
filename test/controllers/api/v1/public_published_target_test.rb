# frozen_string_literal: true

require_relative "../../../support/api_dummy_helpers"

class ApiV1PublicPublishedTargetTest < ActionDispatch::IntegrationTest
  include ApiDummyHelpers

  setup do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    @user = create_user
    @root_recording, @access_recording = create_access_recording_for(user: @user, role: :edit)
    @page_recording = create_page_recording(root_recording: @root_recording, page_title: "Own page")
    @access_token = issue_oauth_access_token_for(access_recording: @access_recording, name: "Public target token")
    @foreign_root, = create_access_recording_for(user: create_user, workspace_name: "Press center #{SecureRandom.hex(4)}")
    @published = create_page_recording(root_recording: @foreign_root, page_title: "Published kit")
    @draft = create_page_recording(root_recording: @foreign_root, page_title: "Draft kit")
    @foreign_folder = @published.parent_recording
  end

  teardown do
    reset_recording_studio_api_configuration!
    reset_recording_studio_capabilities!
    Current.actor = nil if defined?(Current)
  end

  test "a cross-root published target succeeds and the handler creates the caller's record" do
    register_published_check!
    register_surfaces!

    [contact_path(@published.id), press_path(@published.id)].each do |path|
      assert_difference -> { Page.where(title: "Caller note").count }, 1 do
        post path, headers: authorization_headers
      end

      assert_response :success
      body = JSON.parse(response.body)
      assert_equal @published.id, body.fetch("target_id")
      assert_equal true, body.fetch("public_target")
      assert_equal true, body.fetch("readonly")
      assert_equal @root_recording.id, body.fetch("root_id")
      assert_equal @root_recording.id, body.fetch("created_parent_id")
      assert_equal @root_recording.id, body.fetch("created_root_id")
      created = RecordingStudio::Recording.find(body.fetch("created_id"))
      assert_equal @root_recording.id, created.parent_recording_id
      assert_equal @root_recording.id, created.root_recording_id
    end

    assert_equal "Published kit", @published.reload.recordable.title
    assert_equal 0, RecordingStudio::Recording.where(parent_recording_id: @published.id).count
  end

  test "an in-scope target with the flag keeps the scoped recording" do
    register_published_check!
    register_surfaces!(handler: probe_handler)

    [contact_path(@page_recording.id), press_path(@page_recording.id)].each do |path|
      post path, headers: authorization_headers

      assert_response :success
      body = JSON.parse(response.body)
      assert_equal @page_recording.id, body.fetch("target_id")
      assert_equal false, body.fetch("public_target")
      assert_equal false, body.fetch("readonly")
      assert_equal @root_recording.id, body.fetch("root_id")
    end

    register_surfaces!(name: :rename_own, handler: rename_handler, path_name: :rename_press)
    stamped = Time.current - 2.days
    post "/recording_studio_api/api/v1/pages/#{@page_recording.id}/actions/rename_own", headers: authorization_headers
    assert_response :success
    assert_in_delta stamped.to_i, @page_recording.reload.updated_at.to_i, 1
    assert_equal "Own page", @page_recording.recordable.title

    post contact_path(@page_recording.parent_recording.id), headers: authorization_headers
    assert_response :not_found
    assert_equal api_type_mismatch_message("Page", "Folder"), error_message

    trash!(@page_recording)
    post contact_path(@page_recording.id), headers: authorization_headers
    assert_response :not_found
    assert_equal api_scope_missing_message("Page"), error_message
  end

  test "an unpublished target, a false check, a missing check, trash, the wrong type, and a flag that is off are 404" do
    register_published_check!
    register_surfaces!(handler: boom_handler)
    post contact_path(@draft.id), headers: authorization_headers
    assert_generic_miss
    post press_path(@draft.id), headers: authorization_headers
    assert_generic_miss

    reset_recording_studio_api_configuration!
    RecordingStudioApi.register_public_target_check("Page", check: ->(*) { false })
    register_surfaces!(handler: boom_handler)
    post contact_path(@published.id), headers: authorization_headers
    assert_generic_miss
    post press_path(@published.id), headers: authorization_headers
    assert_generic_miss

    reset_recording_studio_api_configuration!
    register_surfaces!(handler: boom_handler)
    post contact_path(@published.id), headers: authorization_headers
    assert_generic_miss
    post press_path(@published.id), headers: authorization_headers
    assert_generic_miss

    reset_recording_studio_api_configuration!
    register_published_check!
    trashed = create_page_recording(root_recording: @foreign_root, page_title: "Published trashed")
    trash!(trashed)
    register_surfaces!(handler: boom_handler)
    post contact_path(trashed.id), headers: authorization_headers
    assert_generic_miss
    post press_path(trashed.id), headers: authorization_headers
    assert_generic_miss

    post contact_path(@foreign_folder.id), headers: authorization_headers
    assert_generic_miss
    post press_path(@foreign_folder.id), headers: authorization_headers
    assert_generic_miss

    reset_recording_studio_api_configuration!
    register_published_check!
    register_surfaces!(target: nil, handler: boom_handler)
    post contact_path(@published.id), headers: authorization_headers
    assert_response :not_found
    assert_equal api_scope_missing_message("Page"), error_message
    post press_path(@published.id), headers: authorization_headers
    assert_response :not_found
    assert_equal api_scope_missing_message("Page"), error_message
  end

  test "a grant without the role on the caller's workspace is forbidden" do
    register_published_check!
    register_surfaces!(handler: boom_handler)
    _view_root, view_access = create_access_recording_for(user: create_user, role: :view)
    view_token = issue_oauth_access_token_for(access_recording: view_access, name: "View public target")

    [contact_path(@published.id), press_path(@published.id)].each do |path|
      post path, headers: { "Authorization" => "Bearer #{view_token}" }

      assert_response :forbidden
      assert_equal unauthorized_role_message(:edit), error_message
    end
  end

  test "an invalid bearer is unauthorized" do
    register_published_check!
    register_surfaces!(handler: boom_handler)

    [contact_path(@published.id), press_path(@published.id)].each do |path|
      post path, headers: { "Authorization" => "Bearer nope" }

      assert_response :unauthorized
    end
  end

  test "a named API token is rejected on another API" do
    register_published_check!
    register_surfaces!(handler: boom_handler)
    operations_token, = issue_api_token_for(
      access_recording: @access_recording,
      api: :operations,
      name: "Operations public target"
    )

    [contact_path(@published.id), press_path(@published.id)].each do |path|
      post path, headers: { "Authorization" => "Bearer #{operations_token}" }

      assert_response :unauthorized
    end
  end

  test "updating or destroying the cross-root target raises and nothing is saved" do
    register_published_check!
    title = @published.recordable.title
    updated_at = @published.updated_at

    register_surfaces!(name: :touch_target, path_name: :touch_press, handler: lambda { |context|
      context.recording.update!(updated_at: 1.hour.ago)
    })
    [touch_path(@published.id), "/recording_studio_api/api/v1/press-touch/#{@published.id}"].each do |path|
      assert_raises(ActiveRecord::ReadOnlyRecord) do
        post path, headers: authorization_headers
      end
      assert_equal title, @published.reload.recordable.title
      assert_equal updated_at.to_i, @published.updated_at.to_i
      assert RecordingStudio::Recording.exists?(@published.id)
    end

    register_surfaces!(name: :drop_target, path_name: :drop_press, handler: lambda { |context|
      context.recording.destroy!
    })
    ["/recording_studio_api/api/v1/pages/#{@published.id}/actions/drop_target", "/recording_studio_api/api/v1/press-drop/#{@published.id}"].each do |path|
      assert_raises(ActiveRecord::ReadOnlyRecord) do
        post path, headers: authorization_headers
      end
      assert_equal title, @published.reload.recordable.title
      assert RecordingStudio::Recording.exists?(@published.id)
    end
  end

  test "a check is registered per API and a missing check stays a 404" do
    RecordingStudioApi.configuration.api(:operations) { |api| api.root_type = "AdminRoot" }
    register_published_check!
    grant = RecordingStudioApi::AccessGrant.new(
      api_client: nil,
      credential: nil,
      access_recording: @access_recording,
      root_recording: @root_recording
    )

    result = RecordingStudioApi::HandlerGuard.resolve_target!(
      access_grant: grant,
      id: @published.id,
      recordable_type: "Page",
      target: :public_published,
      api: :public
    )
    assert_equal true, result.public_target?
    assert_equal true, result.recording.readonly?
    assert_equal @published.id, result.recording.id

    reset_recording_studio_api_configuration!
    RecordingStudioApi.configuration.api(:operations) { |api| api.root_type = "AdminRoot" }
    RecordingStudioApi.register_public_target_check("Page", api: :operations, check: ->(*) { true })
    error = assert_raises(RecordingStudioApi::NotFoundError) do
      RecordingStudioApi::HandlerGuard.resolve_target!(
        access_grant: grant,
        id: @published.id,
        recordable_type: "Page",
        target: :public_published,
        api: :public
      )
    end
    assert_equal RecordingStudioApi::HandlerGuard::MISSING, error.message
  end

  test "a grant on one API cannot use another API's check" do
    RecordingStudioApi.configuration.api(:operations) { |api| api.root_type = "AdminRoot" }
    public_used = false
    operations_used = false
    RecordingStudioApi.register_public_target_check("Page", api: :public, check: lambda { |*|
      public_used = true
      true
    })
    RecordingStudioApi.register_public_target_check("Page", api: :operations, check: lambda { |*|
      operations_used = true
      false
    })
    client = Struct.new(:api_key).new("operations")
    grant = RecordingStudioApi::AccessGrant.new(
      api_client: client,
      credential: nil,
      access_recording: @access_recording,
      root_recording: @root_recording
    )

    error = assert_raises(ArgumentError) do
      RecordingStudioApi::HandlerGuard.resolve_target!(
        access_grant: grant,
        id: @published.id,
        recordable_type: "Page",
        target: :public_published,
        api: :public
      )
    end
    assert_includes error.message, "does not match the access grant"
    refute public_used
    refute operations_used

    missed = assert_raises(RecordingStudioApi::NotFoundError) do
      RecordingStudioApi::HandlerGuard.resolve_target!(
        access_grant: grant,
        id: @published.id,
        recordable_type: "Page",
        target: :public_published
      )
    end
    assert_equal RecordingStudioApi::HandlerGuard::MISSING, missed.message
    assert operations_used
    refute public_used

    register_contact!(name: :contact, target: :public_published, handler: boom_handler)
    action = RecordingStudioApi.capability_action(:contact)
    assert_raises(ArgumentError) do
      RecordingStudioApi::HandlerGuard.capability!(
        access_grant: grant,
        api_client: client,
        recordable_type: "Page",
        action: action,
        id: @published.id,
        registration: nil,
        api: :public
      )
    end
    endpoint = register_press!(target: :public_published, handler: boom_handler)
    assert_raises(ArgumentError) do
      RecordingStudioApi::HandlerGuard.endpoint!(
        access_grant: grant,
        endpoint: endpoint,
        id: @published.id,
        api: :public
      )
    end
    refute public_used
  end

  test "a check that raises is a 404 and the log names the error class" do
    marker = "leak-#{@published.id}-#{@published.recordable.title}"
    RecordingStudioApi.register_public_target_check("Page", check: ->(*) { raise marker })
    register_surfaces!(handler: boom_handler)
    io = StringIO.new

    Rails.stub(:logger, Logger.new(io)) do
      post contact_path(@published.id), headers: authorization_headers
      assert_generic_miss
      post press_path(@published.id), headers: authorization_headers
      assert_generic_miss
    end

    warnings = io.string.lines.grep(/public target check failed/)
    assert_equal 2, warnings.length
    warnings.each do |line|
      assert_includes line, "RuntimeError"
      refute_includes line, marker
      refute_includes line, @published.id
    end
  end

  test "an endpoint allows a published cross-root target and creates the caller's record" do
    register_published_check!
    register_press!(target: :public_published, handler: contact_handler)

    assert_difference -> { Page.where(title: "Caller note").count }, 1 do
      post press_path(@published.id), headers: authorization_headers
    end

    assert_response :success
    body = JSON.parse(response.body)
    assert_equal @published.id, body.fetch("target_id")
    assert_equal true, body.fetch("public_target")
    assert_equal true, body.fetch("readonly")
    assert_equal @root_recording.id, body.fetch("created_parent_id")
    assert_equal @root_recording.id, body.fetch("created_root_id")
    assert_equal "Published kit", @published.reload.recordable.title
  end

  test "an endpoint misses an unpublished cross-root target" do
    register_published_check!
    register_press!(target: :public_published, handler: boom_handler)

    post press_path(@draft.id), headers: authorization_headers

    assert_generic_miss
  end

  test "an endpoint without the flag misses a cross-root target" do
    register_published_check!
    register_press!(target: nil, handler: boom_handler)

    post press_path(@published.id), headers: authorization_headers

    assert_response :not_found
    assert_equal api_scope_missing_message("Page"), error_message
  end

  test "an endpoint forbids a caller without the role on their workspace" do
    register_published_check!
    register_press!(target: :public_published, handler: boom_handler)
    _view_root, view_access = create_access_recording_for(user: create_user, role: :view)
    view_token = issue_oauth_access_token_for(access_recording: view_access, name: "View endpoint target")

    post press_path(@published.id), headers: { "Authorization" => "Bearer #{view_token}" }

    assert_response :forbidden
    assert_equal unauthorized_role_message(:edit), error_message
  end

  test "an in-scope trashed target with the flag is not found" do
    register_published_check!
    register_surfaces!(handler: boom_handler)
    trash!(@page_recording)

    [contact_path(@page_recording.id), press_path(@page_recording.id)].each do |path|
      post path, headers: authorization_headers

      assert_response :not_found
      assert_equal api_scope_missing_message("Page"), error_message
    end
  end

  test "catalog and OpenAPI publish target public_published" do
    register_published_check!
    register_surfaces!

    catalog = RecordingStudioApi::Services::DocumentationCatalog.call
    action = catalog.fetch(:resources)
                    .find { |resource| resource.fetch(:resource) == "pages" }
                    .fetch(:endpoints)
                    .find { |endpoint| endpoint[:path].to_s.end_with?("/actions/contact") }
    assert_equal "public_published", action.fetch(:target)

    endpoint = catalog.fetch(:endpoints).find { |entry| entry[:action_name] == "press_center" }
    assert_equal "public_published", endpoint.fetch(:target)

    document = RecordingStudioApi::Services::OpenapiDocument.call
    action_operation = document.dig(:paths, "/recording_studio_api/api/v1/pages/{id}/actions/contact", "post")
    assert_equal "public_published", action_operation[:"x-target"]
    press_operation = document.dig(:paths, "/recording_studio_api/api/v1/press-centers/{id}", "post")
    assert_equal "public_published", press_operation[:"x-target"]

    plain = catalog.fetch(:resources)
                   .find { |resource| resource.fetch(:resource) == "pages" }
                   .fetch(:endpoints)
                   .find { |entry| entry[:action] == "resources#show" }
    refute plain.key?(:target)
  end

  test "target rejects a bad value, owns_scoping, include_trashed, and an endpoint that does not scope a recording" do
    assert_config_error "target must be :public_published for contact" do
      register_contact!(name: :contact, target: :published, handler: boom_handler)
    end
    assert_config_error "target must be :public_published for press_center" do
      register_press!(target: :published, handler: boom_handler)
    end

    assert_config_error "cannot be combined with owns_scoping for read_kit" do
      RecordingStudio.enable_capability(:echoable, on: "Page")
      RecordingStudioApi.register_capability_action(
        :read_kit,
        capability: :echoable,
        http_verb: :get,
        required_role: :view,
        owns_scoping: true,
        target: :public_published,
        handler: boom_handler
      )
    end
    assert_config_error "cannot be combined with owns_scoping for read_press" do
      RecordingStudioApi.register_endpoint(
        :read_press,
        http_verb: :get,
        path: "read-press/:id",
        recordable_type: "Page",
        owns_scoping: true,
        target: :public_published,
        handler: boom_handler
      )
    end

    assert_config_error "cannot be combined with include_trashed for read_trashed" do
      RecordingStudioApi.register_capability_action(
        :read_trashed,
        capability: :echoable,
        http_verb: :get,
        required_role: :view,
        include_trashed: true,
        target: :public_published,
        handler: boom_handler
      )
    end
    assert_config_error "cannot be combined with include_trashed for trashed_press" do
      RecordingStudioApi.register_endpoint(
        :trashed_press,
        http_verb: :get,
        path: "trashed-press/:id",
        recordable_type: "Page",
        include_trashed: true,
        target: :public_published,
        handler: boom_handler
      )
    end

    assert_config_error "only allowed when ping scopes a recording" do
      RecordingStudioApi.register_endpoint(
        :ping,
        http_verb: :get,
        path: "ping",
        target: :public_published,
        handler: boom_handler
      )
    end

    RecordingStudioApi.register_capability_action(
      :contact,
      capability: :echoable,
      target: "public_published",
      handler: boom_handler
    )
    assert_equal true, RecordingStudioApi.capability_action(:contact).public_published_target?

    error = assert_raises(RecordingStudioApi::ConfigurationError) do
      RecordingStudioApi.register_public_target_check("Page", check: ->(*) { true })
      RecordingStudioApi.register_public_target_check("Page", check: ->(*) { true })
    end
    assert_includes error.message, "already registered on public"
  end

  private

  def authorization_headers
    { "Authorization" => "Bearer #{@access_token}" }
  end

  def contact_path(id)
    "/recording_studio_api/api/v1/pages/#{id}/actions/contact"
  end

  def press_path(id)
    "/recording_studio_api/api/v1/press-centers/#{id}"
  end

  def touch_path(id)
    "/recording_studio_api/api/v1/pages/#{id}/actions/touch_target"
  end

  def error_message
    JSON.parse(response.body).dig("error", "message")
  end

  def assert_generic_miss
    assert_response :not_found
    assert_equal RecordingStudioApi::HandlerGuard::MISSING, error_message
  end

  def assert_config_error(fragment, &)
    error = assert_raises(RecordingStudioApi::ConfigurationError, &)
    assert_includes error.message, fragment
  end

  def register_published_check!(api: :public)
    RecordingStudioApi.register_public_target_check(
      "Page",
      api: api,
      check: ->(recording) { recording.recordable.title.to_s.start_with?("Published") }
    )
  end

  def register_surfaces!(handler: nil, target: :public_published, name: :contact, path_name: :press_center)
    register_contact!(name: name, target: target, handler: handler || contact_handler)
    path = case path_name
           when :touch_press then "press-touch/:id"
           when :drop_press then "press-drop/:id"
           when :rename_press then "press-rename/:id"
           else "press-centers/:id"
           end
    register_press!(name: path_name, path: path, target: target, handler: handler || contact_handler)
  end

  def register_contact!(name:, target:, handler:)
    RecordingStudio.enable_capability(:echoable, on: "Page")
    RecordingStudioApi.register_capability_action(
      name,
      capability: :echoable,
      http_verb: :post,
      required_role: :edit,
      target: target,
      handler: handler,
      serializer: ->(result) { result }
    )
    RecordingStudioApi.register_recordable_type_api("Page")
  end

  def register_press!(target:, handler:, name: :press_center, path: "press-centers/:id")
    RecordingStudioApi.register_endpoint(
      name,
      http_verb: :post,
      path: path,
      recordable_type: "Page",
      required_role: :edit,
      target: target,
      handler: handler,
      serializer: ->(result) { result }
    )
  end

  def contact_handler
    lambda do |context|
      created = context.root_recording.record(
        Page,
        actor: context.access_grant.actor,
        parent_recording: context.root_recording
      ) { |page| page.title = "Caller note" }
      {
        target_id: context.recording.id,
        public_target: context.public_target?,
        readonly: context.recording.readonly?,
        root_id: context.root_recording.id,
        created_id: created.id,
        created_parent_id: created.parent_recording_id,
        created_root_id: created.root_recording_id
      }
    end
  end

  def probe_handler
    lambda do |context|
      {
        target_id: context.recording&.id,
        public_target: context.public_target?,
        readonly: context.recording&.readonly?,
        root_id: context.root_recording.id
      }
    end
  end

  def rename_handler
    lambda do |context|
      context.recording.update!(updated_at: Time.current - 2.days)
      { target_id: context.recording.id }
    end
  end

  def boom_handler
    ->(*) { raise "handler ran" }
  end

  def trash!(recording)
    recording.update_column(:trashed_at, Time.current)
    recording.reload
  end
end
