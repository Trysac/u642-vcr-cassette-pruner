# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # The body of a request or a response as VCR writes it: `string`, or `base64_string` for exact bytes.
    class MessageBody
      # @param message [Hash] a request or a response of a cassette
      def initialize(message)
        @message = message
        @body = message["body"]
      end

      # @return [String, nil] the body without base64
      def text
        return @body if @body.is_a?(String)
        return unless @body.is_a?(Hash)

        coded = @body["base64_string"]
        coded.is_a?(String) ? coded.unpack1("m") : @body["string"].then { |plain| plain if plain.is_a?(String) }
      end

      # @return [String] the key that holds the body
      def key
        @body.is_a?(Hash) && @body.key?("base64_string") ? "base64_string" : "string"
      end

      # @return [Boolean] whether the body is a form
      def form?
        header("content-type").start_with?("application/x-www-form-urlencoded")
      end

      # @return [Boolean] whether the body is compressed, so its secrets cannot be seen
      def compressed?
        !text.to_s.empty? && !["", "identity"].include?(header("content-encoding")) && !text.b.match?(/\A\s*[{\[]/n)
      end

      # @param text [String] the new body
      # @return [Hash] the message with it and, when it has one, the new `Content-Length`
      def replace(text)
        headers = @message["headers"]
        changed = @message.merge("body" => pack(text))
        headers.is_a?(Hash) ? changed.merge("headers" => resize(headers, size(text).to_s)) : changed
      end

      private

      def header(name)
        headers = @message["headers"]
        return "" unless headers.is_a?(Hash)

        Array(headers.find { |key, _| key.to_s.casecmp?(name) }&.last).first.to_s.downcase
      end

      def pack(text)
        return text unless @body.is_a?(Hash)

        @body.merge(key => key == "string" ? text : [text].pack("m"))
      end

      def resize(headers, size)
        headers.to_h do |name, value|
          next [name, value] unless name.to_s.casecmp?("content-length")

          [name, value.is_a?(Array) ? [size] : size]
        end
      end

      # The bytes that were on the network: the file is UTF-8, the body may be in another encoding.
      def size(text)
        encoding = @body["encoding"] if @body.is_a?(Hash) && key == "string"
        (encoding ? text.encode(encoding) : text).bytesize
      rescue EncodingError, ArgumentError
        text.bytesize
      end
    end
  end
end
