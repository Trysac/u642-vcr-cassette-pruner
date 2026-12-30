# frozen_string_literal: true

require_relative "vcr_cassette_pruner/version"
require_relative "vcr_cassette_pruner/blank_input_error"
require_relative "vcr_cassette_pruner/text"

# The namespace of the Trysac factory's Ruby libraries.
module Trysac
  # Finds unused VCR cassettes and secrets inside them, and redacts tokens, cookies and personal data
  # while keeping them replayable
  module VcrCassettePruner
  end
end
