# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # A secret and where it is. It never leaves the library: reports get a {SecretFinding}.
    #
    # @!attribute [r] kind
    #   @return [String] the sort of place, for example `authorization-header`
    # @!attribute [r] mark
    #   @return [String] the word for its mark
    # @!attribute [r] value
    #   @return [String] the secret, decoded
    # @!attribute [r] path
    #   @return [Array<String, Integer>] the keys that lead to it in the cassette
    SecretPlace = Data.define(:kind, :mark, :value, :path)

    # A secret as a report shows it, without its value.
    #
    # @!attribute [r] kind
    #   @return [String] the sort of place, for example `authorization-header`
    # @!attribute [r] file
    #   @return [String] the cassette
    # @!attribute [r] line
    #   @return [Integer] the line in the cassette
    # @!attribute [r] preview
    #   @return [String] at most the first 4 characters and `...`
    SecretFinding = Data.define(:kind, :file, :line, :preview) do
      # @param value [String] a secret
      # @return [String] its first 4 characters and `...`; only `...` when it has no more than 4
      def self.preview(value)
        text = value.dup.force_encoding(Encoding::UTF_8).scrub("?")
        start = text.length > 4 ? text[0, 4].gsub(/[^[:graph:]]/, "?") : ""
        "#{start}..."
      end

      # @return [String] the line of a report
      def to_s
        "secret #{kind} #{file}:#{line} #{preview}"
      end
    end
  end
end
