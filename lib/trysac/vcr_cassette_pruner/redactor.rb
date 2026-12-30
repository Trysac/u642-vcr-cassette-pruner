# frozen_string_literal: true

require "yaml"

module Trysac
  module VcrCassettePruner
    # Puts a mark such as `<REDACTED:authorization>` in the place of each secret.
    #
    # The same secret gets the same mark in all the cassettes that {#learn} saw, whatever the place where it is. In an
    # address and in a form only its `<` and `>` are percent-encoded: VCR refuses an address with `<`, and WebMock
    # leaves the `:` as it is.
    class Redactor
      # The marks that win when one secret is in places of several sorts; the others follow in alphabetical order.
      FIRST = %w[authorization cookie].freeze

      # @param text [String] the YAML of a cassette
      # @param keys [Array<String>] more names whose value is a secret, for example `["email"]`
      # @return [String] the YAML with marks; the same text when there is no secret
      # @raise [InvalidCassetteError] when the text is not a cassette
      def self.redact(text, keys: [])
        cassette = Cassette.parse(text)
        new(keys:).learn(cassette).redact(cassette)
      end

      # @param keys [Array<String>] more names whose value is a secret
      def initialize(keys: [])
        @walker = SecretWalker.new(SensitiveNames.new(keys))
        @marks = {}
      end

      # @param cassette [Cassette] a cassette that will be redacted
      # @return [Redactor] itself
      def learn(cassette)
        @walker.map(cassette.data) do |place|
          marks = [@marks[place.value.b], place.mark].compact
          @marks[place.value.b] = marks.min_by { |mark| [FIRST.index(mark) || FIRST.size, mark] }
          nil
        end
        self
      end

      # @param cassette [Cassette] a cassette given to {#learn} before
      # @return [String] its YAML with marks; its own text when nothing changes
      def redact(cassette)
        changed = @walker.map(cassette.data) { |place| "<REDACTED:#{@marks.fetch(place.value.b)}>" }
        changed == cassette.data ? cassette.text : YAML.dump(changed)
      end
    end
  end
end
