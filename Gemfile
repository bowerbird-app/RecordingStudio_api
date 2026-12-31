# frozen_string_literal: true

source "https://rubygems.org"

# Specify your gem's dependencies in recording_studio_api.gemspec
gem "devise"
gemspec

gem "recording_studio", "~> 7.17", github: "bowerbird-app/RecordingStudio", tag: "v7.17.0"
gem "recording_studio_accessible", "~> 0.71", github: "bowerbird-app/RecordingStudio_accessible", tag: "v0.71.0"
gem "recording_studio_admin", "~> 2.34", github: "bowerbird-app/RecordingStudio_admin", tag: "v2.34.1"
gem "recording_studio_notifications", "~> 0.32", github: "bowerbird-app/RecordingStudio_notifications", tag: "v0.32.2"
gem "recording_studio_logs", "~> 0.10", github: "bowerbird-app/RecordingStudio_logs", tag: "v0.10.0"
gem "recording_studio_metrics", "~> 0.12", github: "bowerbird-app/RecordingStudio_metrics", tag: "v0.12.0"
gem "recording_studio_orderable", "~> 0.12", github: "bowerbird-app/RecordingStudio_orderable", tag: "v0.13.0"
gem "recording_studio_trashable", "~> 1.3", github: "bowerbird-app/RecordingStudio_trashable", tag: "v1.4.0", require: false
gem "recording_studio_icons", "~> 0.6", github: "bowerbird-app/RecordingStudio_icons", tag: "v0.6.0"
gem "recording_studio_moveable", "~> 6.1", github: "bowerbird-app/RecordingStudio_moveable", tag: "v6.2.0"
gem "recording_studio_root_switchable", "~> 0.23", github: "bowerbird-app/RecordingStudio_root_switchable", tag: "v0.23.0"
gem "flat_pack", "~> 0.5", github: "bowerbird-app/flatpack", tag: "v0.5.42"
gem "pg", "~> 1.1"

gem "puma"
gem "sprockets-rails"
gem "importmap-rails"
gem "turbo-rails"

group :development, :test do
  gem "recording_studio_cache", "~> 0.11", github: "bowerbird-app/RecordingStudio_cache", tag: "v0.11.0"
  gem "debug"
  gem "simplecov", require: false
end

group :development do
  gem "rubocop", require: false
  gem "rubocop-rails", require: false
end
