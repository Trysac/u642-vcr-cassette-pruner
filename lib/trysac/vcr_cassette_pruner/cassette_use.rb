# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # One place of the sources that uses a cassette.
    #
    # @!attribute [r] name
    #   @return [String] the name, or its fixed start when the name is dynamic
    # @!attribute [r] exact
    #   @return [Boolean] false when only the start of the name is known
    # @!attribute [r] file
    #   @return [String] the Ruby file
    # @!attribute [r] line
    #   @return [Integer] the line in the file
    CassetteUse = Data.define(:name, :exact, :file, :line) do
      # @return [String] the line of a report for a dynamic name
      def to_s
        "dynamic #{name.inspect} #{file}:#{line}"
      end
    end
  end
end
