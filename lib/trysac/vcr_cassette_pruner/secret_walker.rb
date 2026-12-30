# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # Goes to each secret of a cassette. The search and the redaction both use it, so they see the same places.
    class SecretWalker
      # Headers with credentials after a scheme.
      AUTHORIZATION = %w[authorization proxy-authorization].freeze
      # Headers with an address.
      ADDRESSES = %w[location referer].freeze

      # @param names [SensitiveNames] the names whose value is a secret
      def initialize(names)
        @names = names
        @texts = SecretText.new(names)
      end

      # @param data [Hash] the content of a cassette; it is not changed
      # @yieldparam place [SecretPlace] a secret
      # @yieldreturn [String, nil] the text to put in its place, or nil to keep it
      # @return [Hash] the content after the replacements
      def map(data, &)
        list = data[Cassette::LIST].each_with_index.map do |interaction, index|
          %w[request response].reduce(interaction) do |result, side|
            next result unless result[side].is_a?(Hash)

            result.merge(side => message(result[side], [Cassette::LIST, index, side], &))
          end
        end
        data.merge(Cassette::LIST => list)
      end

      # @param data [Hash] the content of a cassette
      # @return [Array<Array>] the paths of the compressed bodies, which are not searched
      def compressed(data)
        data[Cassette::LIST].each_with_index.flat_map do |interaction, index|
          sides = %w[request response].select { |side| interaction[side].is_a?(Hash) }
          sides.select { |side| MessageBody.new(interaction[side]).compressed? }
               .map { |side| [Cassette::LIST, index, side, "body"] }
        end
      end

      private

      def message(message, path, &)
        result = body(message, path, &)
        result = result.merge("uri" => uri(message["uri"], path, &)) if message["uri"].is_a?(String)
        return result unless result["headers"].is_a?(Hash)

        headers = result["headers"].to_h { |name, value| [name, header(name.to_s, value, [*path, "headers", name], &)] }
        result.merge("headers" => headers)
      end

      def uri(text, path, &)
        @texts.address(text, &place("query-parameter", [*path, "uri"], &))
      end

      def header(name, value, path, &)
        case value
        when Array then value.each_with_index.map { |item, index| header(name, item, [*path, index], &) }
        when String then header_text(name.downcase, value, path, &)
        else value
        end
      end

      def header_text(name, value, path, &)
        found = place("#{name}-header", path, &)
        case name
        when *AUTHORIZATION then @texts.authorization(value, &found)
        when *ADDRESSES then @texts.address(value, &found)
        when "cookie" then @texts.cookies(value, &found)
        when "set-cookie" then @texts.set_cookie(value, &place("set-cookie", path, &))
        else named_header(name, value, found)
        end
      end

      def named_header(name, value, found)
        mark = @names.mark(name)
        mark ? @texts.whole(value, mark, &found) : value
      end

      def body(message, path, &)
        body = MessageBody.new(message)
        text = body.text
        return message unless text

        at = [*path, "body", body.key]
        changed = body.form? ? @texts.form(text, &place("form-body", at, &)) : json(text, at, &)
        changed == text ? message : body.replace(changed)
      end

      def json(text, path, &)
        @texts.json(text, &place("json-body", path, &))
      end

      def place(kind, path)
        ->(mark, value) { yield SecretPlace.new(kind:, mark:, value:, path:) }
      end
    end
  end
end
