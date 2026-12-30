# frozen_string_literal: true

require "digest"
require "fileutils"
require "tempfile"
require "tmpdir"
require "yaml"
require "trysac/vcr_cassette_pruner"
require_relative "support/project"

RSpec.configure do |config|
  config.include Project
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end
  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end
  config.disable_monkey_patching!
  config.warnings = true
  config.order = :random
  Kernel.srand config.seed
end
