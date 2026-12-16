# frozen_string_literal: true

require_relative "recordable_registration"
require_relative "errors"

module RecordingStudioApi
  class RecordableRegistry
    def initialize
      @registrations = {}
      @seen_since_reload = {}
      @reload_pending = false
      @mutex = Mutex.new
    end

    def register(recordable_type, serializer: nil, output_keys: nil, fields: nil, openapi: nil,
                 sortable_attributes: nil, writable_attributes: nil, immutable_fields: nil,
                 relationships: nil, immutable_relationships: nil, operations: nil, capability_actions: nil,
                 auto_capability_actions: nil, metrics: nil, public_name: nil, default_order: nil, sensitive: nil,
                 create_parent: nil, parent_resolver: nil)
      incoming = RecordableRegistration.new(
        recordable_type: recordable_type, serializer: serializer, output_keys: output_keys, fields: fields,
        openapi: openapi, sortable_attributes: sortable_attributes, writable_attributes: writable_attributes,
        immutable_fields: immutable_fields, relationships: relationships,
        immutable_relationships: immutable_relationships, operations: operations,
        capability_actions: capability_actions, auto_capability_actions: auto_capability_actions, metrics: metrics,
        public_name: public_name, default_order: default_order, sensitive: sensitive,
        create_parent: create_parent, parent_resolver: parent_resolver
      )
      key = incoming.recordable_type
      @mutex.synchronize do
        replace_metrics = @reload_pending && !@seen_since_reload[key]
        @registrations[key] = merge_registrations(@registrations[key], incoming, replace_metrics: replace_metrics)
        @seen_since_reload[key] = true
      end
    end

    # The next registration of each type may replace its metric allowlist.
    # Development reload runs host registration again against the same registry.
    def prepare_for_reload!
      @mutex.synchronize do
        @reload_pending = true
        @seen_since_reload = {}
      end
    end

    def fetch(recordable_type)
      @mutex.synchronize { @registrations.fetch(recordable_type.to_s) }
    end

    def [](recordable_type)
      @mutex.synchronize { @registrations[recordable_type.to_s] }
    end

    def all
      @mutex.synchronize { @registrations.values.dup }
    end

    def to_h
      @mutex.synchronize { @registrations.transform_values(&:as_json) }
    end

    def validate!
      registrations = @mutex.synchronize { @registrations.values }
      registrations.each(&:validate!)
      assert_unique_public_names!(registrations)
    end

    def type_for_public_name(name)
      query = name.to_s.strip
      return if query.empty?

      registrations = @mutex.synchronize { @registrations.values }
      by_name = registrations.find { |registration| registration.public_name == query }
      return by_name.recordable_type if by_name

      by_type = registrations.find { |registration| registration.recordable_type == query }
      return if by_type.nil?

      by_type.recordable_type
    end

    private

    def merge_registrations(existing, incoming, replace_metrics: false)
      return incoming unless existing

      @replace_metrics = replace_metrics
      RecordableRegistration.new(
        recordable_type: incoming.recordable_type,
        serializer: merge_value("serializer", existing.serializer, incoming.serializer),
        output_keys: existing.output_keys | incoming.output_keys,
        output_schemas: merge_output_schemas(existing, incoming),
        fields: merge_definitions("field", existing.fields, incoming.fields),
        openapi: deep_merge_hashes(existing.openapi, incoming.openapi),
        sortable_attributes: existing.sortable_attributes | incoming.sortable_attributes,
        writable_attributes: existing.writable_attributes | incoming.writable_attributes,
        immutable_fields: existing.immutable_fields | incoming.immutable_fields,
        relationships: merge_definitions("relationship", existing.relationships, incoming.relationships),
        immutable_relationships: existing.immutable_relationships | incoming.immutable_relationships,
        public_name: merged_public_name(existing, incoming),
        public_name_supplied: existing.public_name_supplied? || incoming.public_name_supplied?,
        **merged_default_order(existing, incoming, replace: replace_metrics),
        **merged_explicit_sets(existing, incoming),
        sensitive: merge_explicit_set(
          "sensitive operations", existing.sensitive_operations, incoming.sensitive_operations,
          existing.sensitive_supplied?, incoming.sensitive_supplied?
        ),
        sensitive_supplied: existing.sensitive_supplied? || incoming.sensitive_supplied?,
        **merged_create_parent(existing, incoming, replace: @replace_metrics)
      )
    end

    def merged_default_order(existing, incoming, replace:)
      return { default_order: existing.default_order, default_order_supplied: existing.default_order_supplied? } unless incoming.default_order_supplied?

      clash = existing.default_order_supplied? && existing.default_order != incoming.default_order && !replace
      raise ConfigurationError, "Default order cannot be redefined incompatibly for #{incoming.recordable_type}" if clash

      { default_order: incoming.default_order, default_order_supplied: true }
    end

    def merged_create_parent(existing, incoming, replace:)
      create_parent = merge_explicit_set(
        "create parent", existing.create_parent, incoming.create_parent,
        existing.create_parent_supplied?, incoming.create_parent_supplied?,
        replace: replace
      )
      parent_resolver = merged_parent_resolver(existing, incoming, replace: replace)
      parent_resolver = nil unless CreateParent.server?(create_parent)

      {
        create_parent: create_parent,
        create_parent_supplied: existing.create_parent_supplied? || incoming.create_parent_supplied?,
        parent_resolver: parent_resolver
      }
    end

    def merged_parent_resolver(existing, incoming, replace:)
      return existing.parent_resolver unless incoming.parent_resolver
      return incoming.parent_resolver unless existing.parent_resolver
      return existing.parent_resolver if existing.parent_resolver == incoming.parent_resolver
      return incoming.parent_resolver if replace

      raise ConfigurationError, "Parent resolver cannot be redefined incompatibly for #{incoming.recordable_type}"
    end

    def merged_public_name(existing, incoming)
      clash = existing.public_name_supplied? && incoming.public_name_supplied? && existing.public_name != incoming.public_name
      raise ConfigurationError, "Public name cannot be redefined incompatibly for #{incoming.recordable_type}" if clash

      incoming.public_name_supplied? ? incoming.public_name : existing.public_name
    end

    def assert_unique_public_names!(registrations)
      registrations.group_by(&:public_name).each do |public_name, group|
        next if group.size < 2

        classes = group.map(&:recordable_type).sort
        raise ConfigurationError, "Public name #{public_name} clashes for #{classes.join(', ')}"
      end
    end

    def merge_operation_uis(existing, incoming)
      existing.operation_uis.merge(incoming.operation_uis) do |operation, established, replacement|
        next established if established == replacement

        raise ConfigurationError,
              "Operation ui cannot be redefined incompatibly for #{incoming.recordable_type} #{operation}"
      end
    end

    def merged_explicit_sets(existing, incoming)
      {
        operations: merge_explicit_set("operations", existing.operations, incoming.operations,
                                       existing.operations_supplied?, incoming.operations_supplied?),
        operation_uis: merge_operation_uis(existing, incoming),
        capability_actions: merge_explicit_set("capability actions", existing.capability_actions, incoming.capability_actions,
                                               existing.capability_actions_supplied?, incoming.capability_actions_supplied?),
        auto_capability_actions: merge_explicit_set(
          "auto capability actions", existing.auto_capability_actions, incoming.auto_capability_actions,
          existing.auto_capability_actions_supplied?, incoming.auto_capability_actions_supplied?
        ),
        metrics: merge_explicit_set("metrics", existing.metric_names, incoming.metric_names,
                                    existing.metrics_supplied?, incoming.metrics_supplied?, replace: @replace_metrics),
        operations_supplied: existing.operations_supplied? || incoming.operations_supplied?,
        capability_actions_supplied: existing.capability_actions_supplied? || incoming.capability_actions_supplied?,
        auto_capability_actions_supplied: existing.auto_capability_actions_supplied? || incoming.auto_capability_actions_supplied?,
        metrics_supplied: existing.metrics_supplied? || incoming.metrics_supplied?
      }
    end

    def merge_output_schemas(existing, incoming)
      (existing.output_keys | incoming.output_keys).each_with_object({}) do |name, schemas|
        established = existing.output_schema_for(name)
        replacement = incoming.output_schema_for(name)
        schema = if established.nil?
                   replacement
                 elsif replacement.nil? || established == replacement
                   established
                 else
                   raise ConfigurationError,
                         "Output type for #{name} cannot be redefined incompatibly for #{incoming.recordable_type}"
                 end
        schemas[name] = schema if schema
      end
    end

    def merge_definitions(kind, existing, incoming)
      existing.merge(incoming) do |name, established, replacement|
        raise ConfigurationError, "#{kind.capitalize} #{name} cannot be redefined incompatibly" unless established == replacement

        established
      end
    end

    def merge_value(name, established, replacement)
      return replacement unless established
      return established unless replacement
      return established if established == replacement

      raise ConfigurationError, "#{name.capitalize} cannot be redefined incompatibly"
    end

    def merge_explicit_set(name, established, replacement, established_supplied, replacement_supplied, replace: false)
      return replacement if replacement_supplied && !established_supplied
      return established if established_supplied && !replacement_supplied
      return established unless established_supplied || replacement_supplied
      return established if established == replacement
      return replacement if replace && replacement_supplied

      raise ConfigurationError, "#{name.capitalize} cannot be redefined incompatibly"
    end

    def deep_merge_hashes(base, overlay)
      base.merge(overlay) do |_key, base_value, overlay_value|
        base_value.is_a?(Hash) && overlay_value.is_a?(Hash) ? deep_merge_hashes(base_value, overlay_value) : overlay_value
      end
    end
  end
end
