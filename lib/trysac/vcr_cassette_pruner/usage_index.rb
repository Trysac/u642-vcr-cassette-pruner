# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # Answers whether the file of a cassette is used.
    class UsageIndex
      # @param uses [Array<CassetteUse>] the uses found in the sources
      def initialize(uses)
        exact, dynamic = uses.partition(&:exact)
        @files = exact.to_set { |use| CassetteName.file_for(use.name) }
        @folded = @files.to_set(&:downcase)
        @prefixes = dynamic.map { |use| CassetteName.prefix_for(use.name).downcase }.uniq
      end

      # A file that differs from a used name only in its case is `:possible`: some systems do not tell them apart, and
      # VCR has an option to write the names in lower case.
      #
      # @param path [String] a path inside the cassette folder
      # @return [Symbol] `:used`, `:possible` or `:unused`
      def status(path)
        return :used if @files.include?(path)

        folded = path.downcase
        return :possible if @folded.include?(folded) || folded.start_with?(*@prefixes)

        :unused
      end
    end
  end
end
