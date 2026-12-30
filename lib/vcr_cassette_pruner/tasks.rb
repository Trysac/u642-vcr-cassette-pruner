# frozen_string_literal: true

require "rake"
require "trysac/vcr_cassette_pruner"

namespace :cassettes do
  desc "List the cassettes that no Ruby file uses; end with 1 when there are any"
  task :unused, [:cassettes_dir, :sources] do |_task, args|
    args.with_defaults(cassettes_dir: "spec/cassettes", sources: "{spec,test}/**/*.rb")
    report = Trysac::VcrCassettePruner::CassettePruner.unused(
      cassettes_dir: args[:cassettes_dir], source_files: Dir.glob(args[:sources])
    )
    puts report
    exit 1 if report.unused.any?
  end

  desc "List the secrets inside the cassettes; end with 1 when there are any, or a file is not a cassette"
  task :secrets, [:cassettes_dir] do |_task, args|
    args.with_defaults(cassettes_dir: "spec/cassettes")
    files = Dir.glob("**/*.yml", base: args[:cassettes_dir]).map { |path| File.join(args[:cassettes_dir], path) }
    report = Trysac::VcrCassettePruner::CassettePruner.secrets(cassette_files: files)
    puts report
    exit 1 if report.secrets.any? || report.invalid.any?
  end
end
