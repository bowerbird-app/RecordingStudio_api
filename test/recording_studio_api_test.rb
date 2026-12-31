# frozen_string_literal: true

require "test_helper"

class RecordingStudioApiTest < Minitest::Test
  def test_version_exists
    assert_not_nil ::RecordingStudioApi::VERSION
  end

  def test_version_pin
    assert_equal "1.34.0", ::RecordingStudioApi::VERSION
  end

  def test_preproduction_backfill_and_summary_migrations_are_gone
    root = File.expand_path("..", __dir__)
    engine_names = Dir.children(File.join(root, "db/migrate"))
    dummy_names = Dir.children(File.join(root, "test/dummy/db/migrate"))
    removed = %w[
      backfill_recording_studio_api_credential_recordings
      backfill_recording_studio_api_access_token_recordings
      create_recording_studio_api_oauth_clients
      create_recording_studio_api_oauth_authorization_codes
      backfill_recording_studio_api_oauth_authorization_code_recordings
      create_recording_studio_api_oauth_grant_sessions
      create_recording_studio_api_oauth_session_access_tokens
      create_recording_studio_api_oauth_refresh_tokens
      isolate_recording_studio_api_client_access_recordings
      create_api_request_log_summaries
      drop_api_request_log_summaries
    ]

    removed.each do |name|
      refute engine_names.any? { |file| file.include?(name) }, name
      refute dummy_names.any? { |file| file.include?(name) }, name
    end
    assert(engine_names.any? { |file| file.include?("remove_mobile_oauth_from_recording_studio_api") })
    assert(dummy_names.any? { |file| file.include?("remove_mobile_oauth_from_recording_studio_api") })
    [
      "db/migrate/20260609000015_remove_mobile_oauth_from_recording_studio_api.rb",
      "test/dummy/db/migrate/20260609010015_remove_mobile_oauth_from_recording_studio_api.rb"
    ].each do |path|
      source = File.read(File.join(root, path))
      refute_includes source, "drop_table", path
      assert_includes source, "oauth_grant_session_id", path
      assert_includes source, "DELETE FROM recording_studio_events", path
      assert_includes source, "DELETE FROM recording_studio_recordings", path
    end
    refute File.exist?(File.join(root, "lib/recording_studio_api/services/backfill_api_request_log_classifications.rb"))
    refute File.exist?(File.join(root, "lib/tasks/recording_studio_api_request_logs.rake"))
  end

  def test_metrics_dependency_pins
    root = File.expand_path("..", __dir__)
    gemspec = File.read(File.join(root, "recording_studio_api.gemspec"))
    assert_includes gemspec, '"recording_studio", ">= 7.7.0", "< 8.0"'
    assert_includes gemspec, '"recording_studio_trashable", ">= 0.17.0", "< 2.0"'
    assert_includes gemspec, '"recording_studio_accessible", ">= 0.50.0", "< 2.0"'
    refute_includes gemspec, "recording_studio_admin"
    assert_includes gemspec, '"flat_pack", ">= 0.1.356", "< 2.0"'
    assert_includes gemspec, '"view_component", ">= 4.14", "< 5"'
    %w[Gemfile.lock test/dummy/Gemfile.lock].each do |path|
      lock = File.read(File.join(root, path))
      match = lock.match(/^    view_component \((\d+\.\d+\.\d+)\)/)
      assert match, "#{path} must lock view_component"
      major, minor, = match[1].split(".").map(&:to_i)
      assert (major > 4) || (major == 4 && minor >= 14),
             "#{path} locks view_component #{match[1]}, need >= 4.14.0 for GHSA-8qw7-6phv-7q6p"
      assert major < 5, "#{path} locks view_component #{match[1]}, need < 5"
    end
    assert_includes gemspec, '"recording_studio_metrics", ">= 0.9.0", "< 2.0"'
    assert_includes gemspec, '"recording_studio_logs", ">= 0.8.0", "< 2.0"'
    assert_includes gemspec, '"recording_studio_moveable", ">= 5.0", "< 7.0"'
    %w[Gemfile test/dummy/Gemfile].each do |path|
      contents = File.read(File.join(root, path))
      assert_includes contents, 'gem "recording_studio", "~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"', path
      assert_includes contents, 'gem "recording_studio_accessible", "~> 0.71", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.71.0"', path
      assert_includes contents, 'gem "recording_studio_trashable", "~> 1.3", github: "bowerbird-app/RecordingStudio_trashable", tag: "v1.4.0"', path
      assert_includes contents, 'gem "recording_studio_root_switchable", "~> 0.23", github: "bowerbird-app/RecordingStudio_root_switchable", tag: "v0.23.0"', path
      assert_includes contents, 'gem "recording_studio_moveable", "~> 6.1", github: "bowerbird-app/RecordingStudio_moveable", tag: "v6.2.0"', path
      assert_includes contents, 'gem "recording_studio_cache", "~> 0.11", github: "bowerbird-app/RecordingStudio_cache", tag: "v0.11.0"', path
      assert_includes contents, 'gem "recording_studio_metrics", "~> 0.12", github: "bowerbird-app/RecordingStudio_metrics", tag: "v0.12.0"', path
      assert_includes contents, 'gem "recording_studio_logs", "~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"', path
      assert_includes contents, 'gem "recording_studio_icons", "~> 0.6", github: "bowerbird-app/RecordingStudio_icons", tag: "v0.6.0"', path
      assert_includes contents, 'gem "recording_studio_admin", "~> 2.34", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.34.1"', path
      assert_includes contents, 'gem "recording_studio_notifications", "~> 0.32", github: "bowerbird-app/RecordingStudio_notifications", tag: "v0.32.2"', path
      assert_includes contents, 'gem "recording_studio_orderable", "~> 0.12", github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0"', path
      refute_includes contents, "allow_unauthorized_writes", path
    end
    assert_includes File.read(File.join(root, "Gemfile")), 'gem "flat_pack", "~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"'
    assert_includes File.read(File.join(root, "test/dummy/Gemfile")), 'gem "flat_pack", "~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"'
    refute_includes gemspec, "recording_studio_notifications"
    %w[test/dummy/db/schema.rb test/dummy/db/api_logging_schema.rb].each do |path|
      contents = File.read(File.join(root, path))
      refute_includes contents, "recording_studio_api_api_request_day_metric_rollups", path
      refute_includes contents, "recording_studio_api_api_request_day_summaries", path
      refute_includes contents, "recording_studio_api_api_request_latency_day_summaries", path
    end
  end

  def test_does_not_shadow_admin_screens_filter_fields
    root = File.expand_path("..", __dir__)
    engine_source = File.read(File.join(root, "lib/recording_studio_api/engine.rb"))

    refute File.exist?(File.join(root, "app/views/recording_studio_admin/screens/_filter_fields.html.erb"))
    refute_includes engine_source, "prepend_recording_studio_admin_views"
    refute_includes engine_source, "prepend_view_path"
  end

  def test_date_range_filter_uses_flatpack_preset_name
    root = File.expand_path("..", __dir__)
    logs_content = File.read(File.join(root, "app/views/recording_studio_api/admin_logs/_content.html.erb"))

    refute_includes logs_content, "admin-logs-date-range-submit"
    refute_includes logs_content, "submitOnApply"
    assert_includes logs_content, "change->flat-pack--auto-submit#queueSubmit"
  end

  def test_engine_exists
    assert_kind_of Class, ::RecordingStudioApi::Engine
  end

  def test_register_action_is_not_an_alias_for_register_endpoint
    refute RecordingStudioApi.respond_to?(:register_action)
    refute RecordingStudioApi.respond_to?(:registered_action)
    refute RecordingStudioApi.respond_to?(:registered_action_request_match)
    assert RecordingStudioApi.respond_to?(:register_endpoint)
    assert RecordingStudioApi.respond_to?(:registered_endpoint)
    assert RecordingStudioApi.respond_to?(:registered_endpoint_request_match)
    assert RecordingStudioApi.respond_to?(:registered_endpoint_path_match)
    assert RecordingStudioApi.respond_to?(:registered_endpoint_http_verbs)
    assert RecordingStudioApi.respond_to?(:register_capability_action)
  end

  def test_dummy_app_uses_default_layout
    application_controller_path = File.expand_path("dummy/app/controllers/application_controller.rb", __dir__)
    controller_source = File.read(application_controller_path)
    assert_includes controller_source, "recording_studio_layout"
    assert_includes controller_source, "RecordingStudioApi.configuration.layout"
    assert_not_includes controller_source, "UsesDefaultLayout"
    assert_not_includes controller_source, "layout \"recording_studio/default_layout\""
    assert_not_includes controller_source, "flat_pack_admin_sidebar"
  end

  def test_dummy_does_not_vendor_recording_studio_default_layout
    dummy_layout = File.expand_path("dummy/app/views/layouts/recording_studio/default_layout.html.erb", __dir__)

    assert_not File.exist?(dummy_layout)
  end

  def test_dummy_layouts_default_to_flatpack_rounded_theme
    application_layout = File.read(File.expand_path("dummy/app/views/layouts/application.html.erb", __dir__))
    sidebar_layout = File.read(File.expand_path("dummy/app/views/layouts/flat_pack_sidebar.html.erb", __dir__))
    application_controller = File.read(File.expand_path("dummy/app/controllers/application_controller.rb", __dir__))

    assert_includes application_layout, '<html data-theme="rounded">'
    assert_includes sidebar_layout, '<html data-theme="rounded" class="h-full overflow-hidden overscroll-none">'
    assert_includes application_controller, "recording_studio_layout"
    assert_not_includes application_controller, "RootSwitchDropdownHelper"
  end

  def test_dummy_tailwind_keeps_flatpack_theme_selection_in_flatpack
    tailwind_source = File.read(File.expand_path("dummy/app/assets/tailwind/application.css", __dir__))

    assert_includes tailwind_source, '@import "./gem_sources.css";'
    assert_includes tailwind_source, "../../../tmp/tailwind_scan/**/*.{rb,erb}"
    assert_includes tailwind_source, "flatpack-*/app/components/**/*.{rb,erb}"
    assert_includes tailwind_source, "../../../vendor/bundle/**/recording_studio/app/views/**/*.erb"
    assert_includes tailwind_source, "recordingstudio-*/app/views/**/*.erb"
    assert_not_includes tailwind_source, "@theme"
    assert_not_includes tailwind_source, ":root {"
    assert_not_includes tailwind_source, "--color-fp-primary"
  end

  def test_recording_studio_capabilities_are_off_by_default
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, "Built-in capabilities remain disabled"
    assert_not_includes initializer_source, "config.features."
  end

  def test_readme_marks_preserved_template_docs_as_repo_only
    readme_source = File.read(File.expand_path("../README.md", __dir__))

    assert_includes readme_source, "preserved in this repository under `docs/gem_template/`"
    assert_includes readme_source, "not packaged gem docs"
    assert_includes readme_source, "| RecordingStudio | v7.17.0 (pinned in `test/dummy/Gemfile`) |"
    assert_includes readme_source, "| FlatPack        | v0.5.42 (pinned in `test/dummy/Gemfile`) |"
  end

  def test_dummy_readme_explains_dummy_app_purpose
    readme_path = File.expand_path("dummy/README.md", __dir__)
    readme_source = File.read(readme_path)

    assert_includes readme_source, "This Rails app exists to validate the RecordingStudio API integration surface"
    assert_includes readme_source, "/recording_studio_root_switchable/v1/root_switch?scope=all_roots"
    assert_includes readme_source, "/recording_studio"
    assert_includes readme_source, "architecture handoff"
  end

  def test_dummy_home_page_uses_recording_studio_api_title
    standard_root_view_path = File.expand_path("dummy/app/views/home/standard_root.html.erb", __dir__)
    workspace_view_path = File.expand_path("dummy/app/views/home/workspace.html.erb", __dir__)
    folder_view_path = File.expand_path("dummy/app/views/home/folder.html.erb", __dir__)
    admin_root_view_path = File.expand_path("dummy/app/views/recording_studio_admin/home/index.html.erb", __dir__)
    standard_root_view_source = File.read(standard_root_view_path)
    workspace_view_source = File.read(workspace_view_path)
    folder_view_source = File.read(folder_view_path)
    admin_root_view_source = File.read(admin_root_view_path)

    assert_includes standard_root_view_source, 'content_for :title, "Recording Studio API demo"'
    assert_includes standard_root_view_source, "Demo to add and remove API access"
    assert_includes standard_root_view_source, 'register_page_nav "API settings"'
    assert_includes standard_root_view_source, "@api_admin_path"
    assert_includes workspace_view_source, 'content_for :title, "Workspace"'
    assert_includes folder_view_source, 'content_for :title, "Folder"'
    assert_includes admin_root_view_source, 'content_for :title, "Admin"'
    assert_includes admin_root_view_source, 'text: "Open Admin API"'
  end

  def test_dummy_docs_pages_use_flatpack_documentation_components
    docs_view_paths = Dir[File.expand_path("dummy/app/views/docs/*.html.erb", __dir__)].reject do |view_path|
      File.basename(view_path).start_with?("_")
    end
    assert_not_empty docs_view_paths

    docs_view_paths.each do |view_path|
      view_source = File.read(view_path)

      if view_source.include?("No methods provided by gem outside of setup")
        assert_includes view_source, "No methods provided by gem outside of setup"
      elsif view_source.include?("scalar-api-reference")
        assert_includes view_source, "scalar-api-reference"
      else
        assert_includes view_source, "content_for :title"
      end
    end

    methods_view = File.read(File.expand_path("dummy/app/views/docs/methods.html.erb", __dir__))
    if methods_view.include?("No methods provided by gem outside of setup")
      assert_includes methods_view, "No methods provided by gem outside of setup"
    else
      assert_includes methods_view, "FlatPack::SectionTitle::Component"
      assert_includes methods_view, "FlatPack::CodeBlock::Component"
    end

    config_view = File.read(File.expand_path("dummy/app/views/docs/config.html.erb", __dir__))
    assert_includes config_view, "FlatPack::CodeBlock::Component"
    assert_includes config_view, "RecordingStudioApi.configure do |config|"

    gem_views_view = File.read(File.expand_path("dummy/app/views/docs/gem_views.html.erb", __dir__))
    assert_includes gem_views_view, "FlatPack::Table::Component"
    assert_includes gem_views_view, "table.column(title: \"Template\""
    assert_includes gem_views_view, "No gem views were found."

    recordable_types_view = File.read(File.expand_path("dummy/app/views/docs/recordable_types.html.erb", __dir__))
    assert_includes recordable_types_view, "FlatPack::Table::Component"

    api_hierarchy_view = File.read(File.expand_path("dummy/app/views/docs/api_hierarchy.html.erb", __dir__))
    assert_includes api_hierarchy_view, 'content_for :title, "API hierarchy"'
    assert_includes api_hierarchy_view, "FlatPack::Tree::Component"
    assert_includes api_hierarchy_view, "render_recording_tree_nodes"

    recordings_tree_view = File.read(File.expand_path("dummy/app/views/docs/recordings_tree.html.erb", __dir__))
    assert_includes recordings_tree_view, "FlatPack::Tree::Component"
    assert_not_includes recordings_tree_view, "Current structure"
    assert_not_includes recordings_tree_view, "This tree is generated from RecordingStudio::Recording records"
  end

  def test_dummy_recordings_tree_view_omits_structure_section_copy
    recordings_tree_view = File.read(File.expand_path("dummy/app/views/docs/recordings_tree.html.erb", __dir__))

    assert_includes recordings_tree_view, 'content_for :title, "Recordings tree"'
    assert_includes recordings_tree_view, "FlatPack::Tree::Component"
    assert_includes recordings_tree_view, "render_recording_tree_nodes"
    assert_not_includes recordings_tree_view, "Current structure"
    assert_not_includes recordings_tree_view, "This tree is generated from RecordingStudio::Recording records"
  end

  def test_dummy_sidebar_includes_recordings_tree_navigation
    sidebar_path = File.expand_path("dummy/app/views/layouts/flat_pack/_sidebar.html.erb", __dir__)
    sidebar_source = File.read(sidebar_path)

    assert_includes sidebar_source, 'title: "RecordingStudio API"'
    assert_includes sidebar_source, 'subtitle: "Host app guide"'
    assert_includes sidebar_source, 'text: "Admin API"'
    assert_includes sidebar_source, 'href: "/admin/api"'
    assert_includes sidebar_source, 'text: "Recordable types"'
    assert_includes sidebar_source, "main_app.docs_recordable_types_path"
    assert_includes sidebar_source, 'text: "API hierarchy"'
    assert_includes sidebar_source, "main_app.docs_api_hierarchy_path"
    assert_includes sidebar_source, 'text: "Recordings tree"'
    assert_includes sidebar_source, "main_app.docs_recordings_tree_path"
    assert_includes sidebar_source, 'text: "Versions"'
    assert_includes sidebar_source, "main_app.docs_versions_path"
    assert_not_includes sidebar_source, 'title: "Addon Template"'
  end

  def test_dummy_sidebar_uses_supported_icons_for_install_and_methods
    sidebar_path = File.expand_path("dummy/app/views/layouts/flat_pack/_sidebar.html.erb", __dir__)
    sidebar_source = File.read(sidebar_path)

    assert_includes sidebar_source, 'text: "Install"'
    assert_includes sidebar_source, "icon: :arrow_down_tray"
    assert_includes sidebar_source, 'text: "Methods"'
    assert_includes sidebar_source, "icon: :code_bracket"
    assert_not_includes sidebar_source, "icon: :download"
    assert_not_includes sidebar_source, "icon: :code\n"
  end

  def test_dummy_top_nav_uses_root_switchable_dropdown_without_center_label
    top_nav_path = File.expand_path("dummy/app/views/layouts/flat_pack/_top_nav.html.erb", __dir__)
    top_nav_source = File.read(top_nav_path)

    assert_not_includes top_nav_source, "nav.center"
    assert_includes top_nav_source, "recording_studio_root_switch_dropdown("
    assert_includes top_nav_source, 'return_to: request.fullpath'
    assert_not_includes top_nav_source, "\#{current_root_name} - Change"
    assert_not_includes top_nav_source, 'recording_studio_root_switchable.root_switch_path('
  end

  def test_dummy_application_controller_exposes_root_switchable_support
    controller_path = File.expand_path("dummy/app/controllers/application_controller.rb", __dir__)
    controller_source = File.read(controller_path)

    assert_includes controller_source, "include RecordingStudio::RootSwitchable::ControllerSupport"
    assert_includes controller_source, "recording_studio_layout"
    assert_includes controller_source, 'current_root.recordable_type == "AdminRoot"'
  end

  def test_dummy_routes_mount_admin_accessible_and_root_switchable_engines
    routes_path = File.expand_path("dummy/config/routes.rb", __dir__)
    routes_source = File.read(routes_path)

    assert_includes routes_source, 'mount RecordingStudioAccessible::Engine, at: "/recording_studio_accessible"'
    assert_includes routes_source, 'mount RecordingStudioRootSwitchable::Engine, at: "/recording_studio_root_switchable"'
    assert_includes routes_source, 'mount RecordingStudioAccessible::Engine, at: "/admin/access", as: :recording_studio_admin_access'
    assert_includes routes_source, 'recording_studio_admin_for :api, at: "/api"'
    assert_includes routes_source, 'recording_studio_admin_for :admin_api, at: "/admin/api"'
    assert_not_includes routes_source, "root_section:"
    assert_not_includes routes_source, 'get "/admin/api", to: "recording_studio_api/admin_dashboards#show", as: :admin_api'
    assert_not_includes routes_source, 'get "/admin/api/requests", to: "recording_studio_api/admin_requests#index", as: :admin_api_requests'
    assert_not_includes routes_source, 'get "/admin/api/errors", to: "recording_studio_api/admin_errors#index", as: :admin_api_errors'
    assert_not_includes routes_source, 'mount RecordingStudioAdmin::Engine, at: "/admin"'
  end

  def test_dummy_root_switchable_initializer_uses_all_roots_scope_for_admin_flow
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio_root_switchable.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, 'recording_studio/default_layout'
    assert_includes initializer_source, "config.scope :all_roots"
    assert_includes initializer_source, 'recording.recordable_type == "AdminRoot"'
    assert_includes initializer_source, "nested_return_to = Rack::Utils.parse_nested_query"
    assert_includes initializer_source, 'resolved_return_to_path.start_with?("/admin")'
  end

  def test_dummy_admin_initializer_uses_controller_current_root_recording
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio_admin.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, "config.access_recording_resolver"
    assert_includes initializer_source, 'AdminRoot.find_by(name: "Admin")'
    refute_includes initializer_source, "site_admin_recording_resolver"
  end

  def test_dummy_accessible_initializer_names_the_admin_root
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio_accessible.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, "config.admin_root_resolver"
    assert_includes initializer_source, "RecordingStudio.root_recording_for(admin_root)"
    refute_includes initializer_source, "allow_unauthorized_writes"
    refute_includes initializer_source, "create_root_recording!"
  end

  def test_dummy_api_initializer_configures_admin_dashboard_path_resolver
    initializer_path = File.expand_path("dummy/config/initializers/recording_studio_api.rb", __dir__)
    initializer_source = File.read(initializer_path)

    assert_includes initializer_source, "config.admin_dashboard_path_resolver"
    assert_includes initializer_source, '"/admin/api"'
    assert_includes initializer_source, "config.api :operations"
    assert_includes initializer_source, "RecordingStudioApi.register_endpoint"
    assert_includes initializer_source, 'path: "ping"'
    assert_not_includes initializer_source, "RecordingStudioApi.register_action"
    assert_not_includes initializer_source, "config.admin_requests_path_resolver"
    assert_not_includes initializer_source, "config.admin_errors_path_resolver"
    assert_not_includes initializer_source, "config.admin_logs_path_resolver"
  end

  def test_engine_ships_admin_api_dashboard_view_and_model
    dashboard_view = File.expand_path("../app/views/recording_studio_api/admin_dashboards/show.html.erb", __dir__)
    admin_requests_view = File.expand_path("../app/views/recording_studio_api/admin_requests/index.html.erb", __dir__)
    admin_errors_view = File.expand_path("../app/views/recording_studio_api/admin_errors/index.html.erb", __dir__)
    model_path = File.expand_path("../app/models/recording_studio_api/admin_api.rb", __dir__)

    assert File.exist?(dashboard_view)
    assert File.exist?(admin_requests_view)
    assert File.exist?(admin_errors_view)
    assert File.exist?(model_path)
  end

  def test_engine_ships_flatpack_access_request_views
    engine_views = Dir[File.expand_path("../app/views/recording_studio_api/**/*.erb", __dir__)]

    assert_includes engine_views, File.expand_path("../app/views/recording_studio_api/access_requests/index.html.erb", __dir__)
    assert_includes engine_views, File.expand_path("../app/views/recording_studio_api/access_requests/new.html.erb", __dir__)
    assert_includes engine_views, File.expand_path("../app/views/recording_studio_api/access_requests/create.html.erb", __dir__)
    assert_includes engine_views, File.expand_path("../app/views/recording_studio_api/access_requests/show.html.erb", __dir__)
  end

  def test_dummy_layouts_do_not_render_legacy_icon_sprite
    application_layout = File.read(File.expand_path("dummy/app/views/layouts/application.html.erb", __dir__))
    sidebar_layout = File.read(File.expand_path("dummy/app/views/layouts/flat_pack_sidebar.html.erb", __dir__))

    assert_not_includes application_layout, 'render "layouts/icon_sprite"'
    assert_not_includes sidebar_layout, 'render "layouts/icon_sprite"'
    assert_not File.exist?(File.expand_path("dummy/app/views/layouts/_icon_sprite.html.erb", __dir__))
  end

  def test_dummy_views_no_longer_include_legacy_makeup_artist_namespace
    assert_not Dir.exist?(File.expand_path("dummy/app/views/makeup_artist", __dir__))
  end

  def test_fetch_skills_script_is_tracked_and_fetched_dirs_are_gitignored
    root = File.expand_path("..", __dir__)
    script = File.join(root, ".cursor/fetch-skills.sh")
    gitignore = File.read(File.join(root, ".gitignore"))

    assert File.file?(script)
    assert_includes gitignore, ".cursor/skills/"
    assert_includes gitignore, ".cursor/rules/"
    assert_includes gitignore, "coverage/"
    refute_includes File.read(script), "git clone"
  end
end
