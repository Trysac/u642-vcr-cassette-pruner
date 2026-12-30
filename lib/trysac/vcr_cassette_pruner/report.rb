# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # What a command of {CassettePruner} found. Its text has one line for each thing.
    #
    # @!attribute [r] used
    #   @return [Array<String>] cassettes with a use in the sources
    # @!attribute [r] possible
    #   @return [Array<String>] cassettes that a dynamic name may use; they are never deleted
    # @!attribute [r] unused
    #   @return [Array<String>] cassettes without a use
    # @!attribute [r] dynamic
    #   @return [Array<CassetteUse>] the uses with a dynamic name
    # @!attribute [r] secrets
    #   @return [Array<SecretFinding>] secrets inside the cassettes
    # @!attribute [r] unchecked
    #   @return [Array<String>] `file:line` of each compressed body, which was not searched
    # @!attribute [r] invalid
    #   @return [Array<String>] files that are not cassettes, each with the reason
    # @!attribute [r] changes
    #   @return [Array<String>] the changes to the disk, made only with `apply: true`
    Report = Data.define(:used, :possible, :unused, :dynamic, :secrets, :unchecked, :invalid, :changes) do
      # Each list is empty unless it is given.
      def initialize(**lists)
        super(**self.class.members.to_h { |name| [name, []] }, **lists)
      end

      # @return [String] the lines, without the cassettes in use
      def to_s
        lines = %i[unused possible unchecked invalid].flat_map { |name| to_h[name].map { |item| "#{name} #{item}" } }
        [*lines, *dynamic, *secrets, *changes].join("\n")
      end
    end
  end
end
