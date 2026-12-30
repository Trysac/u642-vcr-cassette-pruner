# frozen_string_literal: true

require "yaml"

module Trysac
  module VcrCassettePruner
    # The content of a cassette file and the lines of its values.
    class Cassette
      # The key of the list of requests and responses.
      LIST = "http_interactions"

      # @param text [String] the YAML that VCR wrote
      # @return [Cassette]
      # @raise [InvalidCassetteError] when it is not a cassette or has a tag of a Ruby object
      def self.parse(text)
        data = YAML.safe_load(text, aliases: true)
        raise InvalidCassetteError, "no list of #{LIST}" unless valid?(data)

        new(text, data)
      rescue Psych::Exception => e
        raise InvalidCassetteError, e.message.lines.first.chomp
      end

      # @param file [String] the path of a cassette
      # @return [Cassette]
      # @raise [InvalidCassetteError] when it is not a cassette
      def self.read(file)
        parse(File.binread(file).force_encoding(Encoding::UTF_8))
      end

      # @param data [Object] what the YAML has
      # @return [Boolean] whether it has the shape of a cassette
      def self.valid?(data)
        data.is_a?(Hash) && data[LIST].is_a?(Array) && data[LIST].all?(Hash)
      end
      private_class_method :valid?

      # @return [String] the text of the file
      attr_reader :text

      # @return [Hash] the content
      attr_reader :data

      # @param text [String] the text of the file
      # @param data [Hash] its content
      def initialize(text, data)
        @text = text
        @data = data
      end

      # @param path [Array<String, Integer>] the keys that lead to a value
      # @return [Integer] the line where the value starts, counted from 1
      def line(path)
        node = path.reduce(root) { |parent, key| child(parent, key) || (break parent) }
        node.start_line + 1
      end

      private

      def root
        @root ||= YAML.parse(@text).root
      end

      def child(parent, key)
        case parent
        when Psych::Nodes::Sequence then parent.children[key]
        when Psych::Nodes::Mapping
          parent.children.each_slice(2).find { |name, _| name.is_a?(Psych::Nodes::Scalar) && name.value == key }&.last
        end
      end
    end
  end
end
