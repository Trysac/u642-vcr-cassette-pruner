# frozen_string_literal: true

# The namespace of the Trysac libraries.
module Trysac
  # Finds unused VCR cassettes and the secrets inside cassettes, and redacts them.
  module VcrCassettePruner
  end
end

require_relative "vcr_cassette_pruner/version"
require_relative "vcr_cassette_pruner/errors"
require_relative "vcr_cassette_pruner/cassette_name"
require_relative "vcr_cassette_pruner/cassette_use"
require_relative "vcr_cassette_pruner/name_reader"
require_relative "vcr_cassette_pruner/source_visitor"
require_relative "vcr_cassette_pruner/usage_index"
require_relative "vcr_cassette_pruner/cassette"
require_relative "vcr_cassette_pruner/sensitive_names"
require_relative "vcr_cassette_pruner/secret_place"
require_relative "vcr_cassette_pruner/secret_text"
require_relative "vcr_cassette_pruner/message_body"
require_relative "vcr_cassette_pruner/secret_walker"
require_relative "vcr_cassette_pruner/redactor"
require_relative "vcr_cassette_pruner/report"
require_relative "vcr_cassette_pruner/trash"
require_relative "vcr_cassette_pruner/cassette_pruner"
