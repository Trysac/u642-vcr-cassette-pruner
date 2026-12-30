# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # Base class of the errors of this library.
    class Error < StandardError; end

    # A file is not a cassette that VCR can read, or it has a tag of a Ruby object.
    class InvalidCassetteError < Error; end

    # A Ruby source has a syntax error, so its cassette names cannot be known.
    class InvalidSourceError < Error; end
  end
end
