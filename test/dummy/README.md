# Dummy App

This Rails app exists to validate the RecordingStudio API integration surface and docs handoff in a real host application.

## What It Covers

- Devise authentication with a seeded admin user
- `Current.actor` wiring for Recording Studio events
- `RecordingStudio` `config.authorize_write` that checks actor and action. The dummy does not set `allow_unauthorized_writes`
- A dedicated admin root rendered through the host app root page
- `RecordingStudioRootSwitchable` mounted root chooser for switching between admin and standard roots
- RecordingStudio 4.2 hierarchy declarations for root-capable `Workspace`/`Folder`, child-only `Page`, API-owned recordables, and accessible parent grants (Accessible `0.11`)
- `RecordingStudio::UsesDefaultLayout` from the Recording Studio gem (rounded theme on `html` / `body`; no vendored layout copy)
- Root workspace plus seeded folder and page recordables
- FlatPack layout integration and Tailwind source scanning
- Mounted `RecordingStudio::Engine` route behavior inside a host app
- Mounted `RecordingStudioAccessible` and `RecordingStudioRootSwitchable` engines
- Companion docs pages with in-page documentation links (install, config, Scalar, auth) for the renamed RecordingStudio API install and configuration flow
- API credential authentication that resolves a `RecordingStudioApi::AccessGrant`
- Capability-owned authorization examples that use the access grant with Recording Studio Accessible
- `register_endpoint` proof hook at `GET /recording_studio_api/api/v1/ping` (not a recordable collection). Dispatch matches path and HTTP verb; a wrong verb on a registered path returns 405.

## Quick Start

```bash
cd test/dummy
bundle install
bin/rails db:setup
bin/dev
```

Run the commands above from the dummy app directory, not the repository root.

Then open the app and sign in with:

- Email: `admin@admin.com`
- Password: `Password`

Dummy credentials (`config/credentials.yml.enc`) use the shared RecordingStudio_* development master key. Set `RAILS_MASTER_KEY` or write that key to `config/master.key` (gitignored). Do not generate a per-repo dummy key.

Cloud Agent Builds start those same dummy terminals from
`.cursor/environment.json` after `.cursor/install.sh` fetches skills. See
[Cursor skills in Cloud Agents](../../docs/cursor-skills.md).

## Useful Routes

- `/` - dummy app home page and RecordingStudio API design guidance
- `/recording_studio` - redirects to `/` while the mounted Recording Studio engine stays available under that prefix for non-root routes
- `/recording_studio_accessible` - mounted shared access-management engine used by the admin experience
- `/recording_studio_root_switchable/v1/root_switch?scope=all_roots` - root switcher used by the top-nav root switch button
- `/recording_studio_api` - mounted RecordingStudio API engine prefix; JSON API endpoints (including `/oauth/token`) live under this mount, and no browser root page is shipped
- `/users/sign_in` - Devise sign-in page
- `/notifications` - admin inbox for API server error alerts when Notifications is loaded
- `/admin/api/sections/admin_api` - site administration API section
- `/docs/install`, `/docs/config`, `/docs/api_routes`, `/docs/scalar`, `/docs/auth`, `/docs/add_capability`, `/docs/methods`, `/docs/api_hierarchy`, `/docs/recordable_types`, `/docs/recordings_tree`, `/docs/gem_views` - documentation pages that capture the completed architecture handoff
- `/up` - Rails health check

## Relationship Expansion Demo

The seeded `Studio Workspace` has direct Folder and Page children. After obtaining a bearer token, use its recording ID to compare these API responses:

- `GET /recording_studio_api/api/v1/workspaces/:id` includes `folders` automatically
- `GET /recording_studio_api/api/v1/workspaces/:id?include=pages` adds the request-selected `pages`
- `GET /recording_studio_api/api/v1/workspaces/:id?include=featured_folder` adds the request-selected custom `featured_folder`
- `GET /recording_studio_api/api/v1/workspaces/:id?include=pages,featured_folder` adds both request-selected relationships
- `GET /recording_studio_api/api/v1/workspaces/:id/folders` lists the direct Folder children
- `GET /recording_studio_api/api/v1/workspaces/:id/pages` lists the direct Page children

The custom `featured_folder` relationship is embed-only; it intentionally has no nested relationship route.

## Why This App Exists

Use this app to verify the renamed engine integration, the admin-root flow, and the API-key OAuth2 client credentials flow in a host app. If a layout, route, asset source, token exchange, access-grant dispatch, root switch, or Recording Studio initializer change breaks here, the RecordingStudio API scaffold needs adjustment before deeper feature work.

Authenticated pages include `RecordingStudio::UsesDefaultLayout` and render the gem's `recording_studio/default_layout` (theme `rounded` on `body`; dummy also stamps `data-theme="rounded"` on `html`). API-key screens do not render the root-switch dropdown. The home page in `app/views/home/standard_root.html.erb` stays intentionally small and links into this gem's API key screens. Use the dedicated docs pages for deeper install, config, auth, and API route notes.
