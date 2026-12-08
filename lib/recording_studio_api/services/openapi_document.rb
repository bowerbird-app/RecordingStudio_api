# frozen_string_literal: true

require "digest"

module RecordingStudioApi
  module Services
    class OpenapiDocument
      OPENAPI_VERSION = "3.0.3"
      OAUTH_TOKEN_PATH = "/recording_studio_api/oauth/token"

      class << self
        def call(version: nil, mount_path: nil, api_mount_path: nil, api: :public)
          new(version: version, mount_path: mount_path, api_mount_path: api_mount_path, api: api).call
        end
      end

      def initialize(version: nil, mount_path: nil, api_mount_path: nil, api: :public)
        @api_key = RecordingStudioApi.configuration.fetch_api(api).name
        @api_version = RecordingStudioApi.resolve_api_version(version, api: @api_key)
        @mount_path = mount_path
        @api_mount_path = api_mount_path
      end

      def call
        document = {
          openapi: OPENAPI_VERSION,
          info: {
            title: RecordingStudioApi.openapi_title(api: @api_key),
            version: RecordingStudioApi::VERSION,
            description: RecordingStudioApi.openapi_description(api: @api_key)
          },
          servers: [
            { url: "/", description: "Host application root" }
          ],
          tags: tags,
          paths: paths,
          components: components,
          security: [
            { bearerAuth: [] }
          ]
        }
        groups = tag_groups
        document[:"x-tagGroups"] = groups if groups
        document
      end

      private

      def paths
        all_endpoints.each_with_object({}) do |endpoint, output|
          path = normalize_path(endpoint.fetch(:path))
          verb = endpoint.fetch(:verb).downcase

          output[path] ||= {}
          output[path][verb] = operation_for(endpoint)
        end
      end

      def tags
        tag_descriptions = resource_tag_descriptions

        all_endpoints.flat_map { |endpoint| Array(endpoint.fetch(:openapi, {}).fetch(:tags, [tag_for(endpoint)])) }
                     .uniq
                     .map do |name|
          {
            name: name,
            description: tag_descriptions.fetch(name, default_tag_description(name))
          }
        end
      end

      def all_endpoints
        catalog = documentation_catalog
        resource_endpoints = catalog.fetch(:resources).flat_map { |section| section.fetch(:endpoints) }

        catalog.fetch(:auth_endpoints) + catalog.fetch(:root_endpoints) + catalog.fetch(:endpoints, []) + resource_endpoints
      end

      def documentation_catalog
        @documentation_catalog ||= RecordingStudioApi.documentation_catalog(
          version: @api_version,
          mount_path: @mount_path,
          api_mount_path: @api_mount_path,
          api: @api_key
        )
      end

      def resource_tag_descriptions
        documentation_catalog.fetch(:resources).each_with_object(shared_tag_descriptions) do |section, descriptions|
          tag_metadata = recordable_tag_metadata(section.fetch(:recordable_type))
          description = tag_metadata.fetch(:description, nil)
          tag_name = resource_tag_name(section)

          descriptions[tag_name] = description.presence || "View and manage #{section.fetch(:resource).to_s.humanize.downcase} available to your client."
        end
      end

      def resource_tag_name(section)
        section.fetch(:resource).to_s.singularize.humanize.titleize
      end

      def recordable_tag_metadata(recordable_type)
        registration = if @api_key == "public"
                         RecordingStudioApi.recordable_registration_for(recordable_type)
                       else
                         RecordingStudioApi.recordable_registration_for(recordable_type, api: @api_key)
                       end
        tag_metadata = registration&.openapi&.fetch(:tag, {})
        tag_metadata.is_a?(Hash) ? tag_metadata : {}
      end

      def resource_tag_groups
        documentation_catalog.fetch(:resources).each_with_object({}) do |section, groups|
          group = recordable_tag_metadata(section.fetch(:recordable_type))[:group]
          next if group.blank?

          groups[resource_tag_name(section)] = group.to_s
        end
      end

      def tag_groups
        assigned = resource_tag_groups
        return if assigned.empty?

        ungrouped = []
        named = {}

        tags.each do |tag|
          name = tag.fetch(:name)
          group_name = assigned[name]
          if group_name.blank?
            ungrouped << name
          else
            named[group_name] ||= []
            named[group_name] << name
          end
        end

        groups = []
        groups << { name: "API", tags: ungrouped } if ungrouped.any?
        groups.concat(named.map { |name, tag_names| { name: name, tags: tag_names } })
        groups
      end

      def shared_tag_descriptions
        {
          "Authentication" => "Authenticate your application with its client credentials to receive a bearer token for API requests.",
          "resources" => "Discover the resource collections available through this API.",
          "Endpoints" => "Named routes that are not a tree collection."
        }
      end

      def default_tag_description(name)
        "Operations related to #{name.to_s.humanize.downcase}."
      end

      def operation_for(endpoint)
        metadata = endpoint.fetch(:openapi, {})
        summary = endpoint.fetch(:summary, endpoint.fetch(:description))

        operation = {
          operationId: operation_id_for(endpoint),
          summary: metadata.fetch(:summary, summary),
          description: [
            metadata.fetch(:description, endpoint.fetch(:description)),
            metadata[:relationship_description]
          ].compact.join("\n\n"),
          tags: Array(metadata.fetch(:tags, [tag_for(endpoint)])),
          parameters: normalize_parameters(metadata.fetch(:parameters, [])),
          responses: responses_for(endpoint)
        }
        operation[:title] = metadata[:title] if metadata[:title].present?

        request_body = metadata[:request_body]
        operation[:requestBody] = request_body if request_body.present?

        security = security_for(endpoint, metadata)
        operation[:security] = security if security

        operation[:deprecated] = metadata[:deprecated] if metadata.key?(:deprecated)
        operation[:externalDocs] = metadata[:externalDocs] if metadata.key?(:externalDocs)
        operation[:"x-parent"] = endpoint[:parent] if endpoint[:parent].present?
        operation[:"x-target"] = endpoint[:target] if endpoint[:target].present?

        operation
      end

      def responses_for(endpoint)
        metadata = endpoint.fetch(:openapi, {})
        responses = default_responses_for(endpoint)
        responses.merge(stringify_keys(metadata.fetch(:responses, {})))
      end

      def default_responses_for(endpoint)
        if auth_endpoint?(endpoint)
          {}
        else
          {
            "401" => { "$ref" => "#/components/responses/Unauthorized" },
            "402" => { "$ref" => "#/components/responses/PaymentRequired" },
            "403" => { "$ref" => "#/components/responses/Forbidden" },
            "404" => { "$ref" => "#/components/responses/NotFound" }
          }
        end
      end

      def security_for(endpoint, metadata)
        return metadata.fetch(:security, []) if auth_endpoint?(endpoint)

        metadata.fetch(:security, [{ bearerAuth: [] }])
      end

      def normalize_parameters(parameters)
        parameters.map { |parameter| stringify_keys(parameter) }
      end

      def normalize_path(path)
        path.gsub(/:([a-z_]+)/, '{\1}')
      end

      def operation_id_for(endpoint)
        action = endpoint.fetch(:action)
        suffix = endpoint.fetch(:verb).downcase

        "#{action.tr('#', '_')}_#{suffix}_#{Digest::SHA1.hexdigest(endpoint.fetch(:path))[0...8]}"
      end

      def components
        {
          securitySchemes: {
            bearerAuth: {
              type: "http",
              scheme: "bearer",
              bearerFormat: "OAuth2"
            },
            oauthHttpBasic: {
              type: "http",
              scheme: "basic",
              description: "OAuth client_id as username and client_secret as password."
            },
            oauthClientCredentials: {
              type: "oauth2",
              flows: {
                clientCredentials: {
                  tokenUrl: oauth_token_path,
                  scopes: {}
                }
              }
            }
          },
          schemas: {
            Error: error_schema,
            BillingError: billing_error_schema,
            OAuthError: {
              type: "object",
              properties: {
                error: { type: "string" },
                error_description: { type: "string" }
              },
              required: ["error"]
            },
            OAuthTokenResponse: {
              type: "object",
              properties: {
                access_token: { type: "string" },
                token_type: { type: "string", enum: ["Bearer"] },
                expires_in: { type: "integer" },
                created_at: { type: "integer" },
                api_client_id: { type: "string" }
              },
              required: %w[access_token token_type expires_in]
            }
          },
          responses: {
            Unauthorized: {
              description: "Authentication failed.",
              headers: {
                "WWW-Authenticate" => {
                  schema: { type: "string" },
                  description: 'Bearer realm="RecordingStudioApi"'
                }
              },
              content: {
                "application/json" => {
                  schema: { "$ref" => "#/components/schemas/Error" }
                }
              }
            },
            PaymentRequired: {
              description: payment_required_description,
              content: {
                "application/json" => {
                  schema: { "$ref" => "#/components/schemas/BillingError" }
                }
              }
            },
            Forbidden: {
              description: "Caller does not have permission for this operation.",
              content: {
                "application/json" => {
                  schema: { "$ref" => "#/components/schemas/Error" }
                }
              }
            },
            NotFound: {
              description: "Requested resource was not found in scope.",
              content: {
                "application/json" => {
                  schema: { "$ref" => "#/components/schemas/Error" }
                }
              }
            },
            UnprocessableEntity: {
              description: "Request validation failed.",
              content: {
                "application/json" => {
                  schema: { "$ref" => "#/components/schemas/Error" }
                }
              }
            }
          }
        }
      end

      def payment_required_description
        codes = RecordingStudioApi.configuration.billing_codes.codes.join(", ")
        "Authenticated and authorized, but a registered billing denial blocked the request. " \
          "Codes: #{codes}. details may include message, feature, limit, fix_path, and fixable_by. " \
          "message is at most 500 characters. feature and fixable_by are at most 100. limit is an integer. " \
          "fix_path starts with one slash and uses letters, digits, and -._~/?=& only. " \
          "Prices, usage totals, and Stripe ids are omitted."
      end

      def billing_error_schema
        {
          type: "object",
          description: "402 billing denial. The standard error envelope, with an allowlisted details object.",
          properties: {
            error: {
              type: "object",
              properties: {
                code: {
                  type: "string",
                  enum: RecordingStudioApi.configuration.billing_codes.codes.map(&:to_s),
                  description: "Registered billing code."
                },
                message: { type: "string" },
                details: {
                  type: "object",
                  additionalProperties: false,
                  properties: {
                    message: { type: "string", maxLength: 500 },
                    feature: { type: "string", maxLength: 100, description: "Feature name the caller can show." },
                    limit: { type: "integer", description: "Integer ceiling the caller can show." },
                    fix_path: {
                      type: "string",
                      description: "Relative in-app path. Starts with one slash. Letters, digits, and -._~/?=& only."
                    },
                    fixable_by: { type: "string", maxLength: 100, description: "Who can clear the block, such as owner." }
                  }
                }
              },
              required: %w[code message]
            }
          },
          required: ["error"]
        }
      end

      def error_schema
        {
          type: "object",
          properties: {
            error: {
              type: "object",
              properties: {
                code: { type: "string" },
                message: { type: "string" },
                details: {
                  type: "array",
                  items: {
                    type: "object",
                    properties: {
                      attribute: { type: "string" },
                      message: { type: "string" },
                      full_message: { type: "string" },
                      type: { type: "string" }
                    }
                  }
                }
              },
              required: %w[code message]
            }
          },
          required: ["error"]
        }
      end

      def stringify_keys(value)
        case value
        when Hash
          value.each_with_object({}) do |(key, child_value), output|
            normalized_key = key.to_s
            normalized_value = stringify_keys(child_value)

            if output.key?(normalized_key)
              output[normalized_key] = merge_stringified_values(output[normalized_key], normalized_value)
            else
              output[normalized_key] = normalized_value
            end
          end
        when Array
          value.map { |child_value| stringify_keys(child_value) }
        else
          value
        end
      end

      def merge_stringified_values(existing_value, incoming_value)
        return existing_value.merge(incoming_value) { |_key, existing_child, incoming_child| merge_stringified_values(existing_child, incoming_child) } if existing_value.is_a?(Hash) && incoming_value.is_a?(Hash)

        incoming_value
      end

      def tag_for(endpoint)
        return "auth" if auth_endpoint?(endpoint)
        return RegisteredEndpoint::DEFAULT_OPENAPI_TAG if endpoint.fetch(:action).to_s == "registered_endpoints#invoke"

        "resources"
      end

      def auth_endpoint?(endpoint)
        endpoint.fetch(:action).to_s.start_with?("oauth#")
      end

      def token_endpoint?(endpoint)
        endpoint.fetch(:action).to_s == "oauth#token"
      end

      def oauth_token_path
        @oauth_token_path ||= begin
          mount_path = @mount_path.presence || DocumentationCatalog::DEFAULT_MOUNT_PATH
          path_segments = mount_path.to_s.squeeze("/").split("/").reject(&:blank?)
          segments = if @api_key == "public"
                       path_segments + %w[oauth token]
                     else
                       path_segments + ["apis", @api_key, "oauth", "token"]
                     end

          "/#{segments.join('/')}"
        end
      end
    end
  end
end