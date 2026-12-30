# frozen_string_literal: true

require "json"
require "uri"

module Trysac
  module VcrCassettePruner
    # Finds secrets in the texts of a message.
    #
    # Each method yields the word of the mark and the decoded secret, and puts what the block returns in its place,
    # written as that text needs it. A block that returns nil leaves the secret. The rest of the text never changes.
    class SecretText
      # A value that is already a mark, such as `<REDACTED:token>` or the `<TOKEN>` of `filter_sensitive_data`.
      PLACEHOLDER = /\A<[^<>]+>\z/n
      # A string of JSON.
      JSON_STRING = /"(?:[^"\\]|\\.)*"/mn
      # A string of JSON, with its value when it is the key of a string or a number.
      JSON_PAIR = /(?<key>#{JSON_STRING})(?:(?<colon>\s*:\s*)(?<value>#{JSON_STRING}|-?\d[\d.eE+-]*))?/mn
      # A parameter of an address, in its query or its fragment.
      PARAMETER = /(?<start>[?&#])(?<name>[^=&#?]+)=(?<value>[^&#]*)/n
      # What a mark needs in an address. WebMock leaves the other characters as they are, and VCR compares its address.
      ESCAPED = { "<" => "%3C", ">" => "%3E" }.freeze
      private_constant :ESCAPED, :PLACEHOLDER, :JSON_STRING, :JSON_PAIR, :PARAMETER

      # @param names [SensitiveNames] the names whose value is a secret
      def initialize(names)
        @names = names
      end

      # @param text [String] a value that is a secret from its start to its end
      # @param mark [String] the word of its mark
      # @return [String]
      def whole(text, mark, &)
        put(text, mark, &)
      end

      # @param text [String] the value of an `Authorization` header; its scheme is kept
      # @return [String]
      def authorization(text, &)
        scheme = text[/\A[A-Za-z][\w-]*\s+(?=\S)/].to_s
        scheme + put(text.delete_prefix(scheme), "authorization", &)
      end

      # @param text [String] the value of a `Cookie` header
      # @return [String]
      def cookies(text, &)
        text.gsub(/(?<=\A|;)(\s*[^=;]+=)([^;]+)/) { ::Regexp.last_match(1) + put(::Regexp.last_match(2), "cookie", &) }
      end

      # @param text [String] the value of a `Set-Cookie` header; its attributes are kept
      # @return [String]
      def set_cookie(text, &)
        pair, attributes = text.split(/(?=;)/, 2)
        "#{cookies(pair.to_s, &)}#{attributes}"
      end

      # @param text [String] an address
      # @return [String]
      def address(text, &)
        bytes(text) do |raw|
          raw.gsub(PARAMETER) do
            match = ::Regexp.last_match
            "#{match[:start]}#{match[:name]}=#{parameter(match[:name], match[:value], &)}"
          end
        end
      end

      # @param text [String] a body of the type `application/x-www-form-urlencoded`
      # @return [String]
      def form(text, &)
        address("&#{text}", &).delete_prefix("&")
      end

      # @param text [String] a body; only an object or a list of JSON is read
      # @return [String]
      def json(text, &)
        bytes(text) do |raw|
          next raw unless raw.match?(/\A\s*[{\[]/n)

          raw.gsub(JSON_PAIR) { pair(::Regexp.last_match, &) }
        end
      end

      private

      # The bytes that are not text cannot stop the search.
      def bytes(text)
        yield(text.b).force_encoding(text.encoding)
      end

      def put(value, mark)
        return value if value.empty? || value.b.match?(PLACEHOLDER)

        yield(mark, value) || value
      end

      def parameter(name, value, &)
        mark = @names.mark(decode(name))
        plain = decode(value)
        return value unless mark

        changed = put(plain, mark, &)
        changed.equal?(plain) ? value : changed.gsub(/[<>]/, ESCAPED)
      end

      def pair(match, &)
        mark = match[:value] && @names.mark(unquote(match[:key]))
        return match[0] unless mark

        plain = unquote(match[:value])
        changed = put(plain, mark, &)
        changed.equal?(plain) ? match[0] : "#{match[:key]}#{match[:colon]}#{JSON.generate(changed)}".b
      end

      def decode(text)
        URI.decode_www_form_component(text)
      rescue ArgumentError
        text
      end

      def unquote(text)
        JSON.parse(text).to_s
      rescue JSON::ParserError
        text.delete_prefix('"').delete_suffix('"')
      end
    end
  end
end
