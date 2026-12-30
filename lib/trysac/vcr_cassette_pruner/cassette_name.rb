# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # The rule VCR uses to turn the name of a cassette into a file name.
    module CassetteName
      # The characters that VCR joins into one `_` (`VCR::Cassette::Persisters::FileSystem`).
      REPLACED = %r{[^[:word:]\-/]+}

      # @param name [String] a name as written in `use_cassette`
      # @return [String] the path of its file inside the cassette folder
      def self.file_for(name)
        "#{prefix_for(name)}.yml"
      end

      # @param text [String] the start of a name
      # @return [String] the start of the path of its file
      def self.prefix_for(text)
        text.gsub(REPLACED, "_").squeeze("/").delete_prefix("/")
      end
    end
  end
end
