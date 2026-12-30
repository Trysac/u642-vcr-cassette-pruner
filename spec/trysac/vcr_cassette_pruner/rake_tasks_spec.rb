# frozen_string_literal: true

require "open3"
require "rbconfig"
require "spec_helper"

RSpec.describe "the Rake tasks" do
  # Starts rake as a separate process in the project.
  def rake(task)
    write("Rakefile", 'require "vcr_cassette_pruner/tasks"')
    library = File.expand_path("../../../lib", __dir__)
    command = [RbConfig.ruby, "-W0", "-I", library, "-S", "rake", task]
    output, status = Open3.capture2e({ "RUBYOPT" => nil }, *command)
    [output.gsub("\r\n", "\n"), status.exitstatus]
  end

  around { |example| in_project { example.run } }

  before { write("spec/api_spec.rb", "VCR.use_cassette('users') { get }") }

  it "ends `cassettes:unused` with code `1` when there are findings" do
    write("spec/cassettes/old.yml", Project::EMPTY)
    expect(rake("cassettes:unused")).to eq(["unused old.yml\n", 1])
  end

  it "ends `cassettes:unused` with code 0 when each cassette has a use" do
    write("spec/cassettes/users.yml", Project::EMPTY)
    expect(rake("cassettes:unused")).to eq(["\n", 0])
  end

  it "ends `cassettes:secrets` with code `1` when there are findings" do
    copy_fixtures
    output, code = rake("cassettes:secrets")
    expect(output).to match(%r{^secret authorization-header spec/cassettes/headers\.yml:\d+ abc1\.\.\.$})
    expect(code).to eq(1)
  end

  it "ends `cassettes:secrets` with code 0 without findings and 1 with an invalid file" do
    write("other/a.yml", Project::EMPTY)
    expect(rake("cassettes:secrets[other]")).to eq(["\n", 0])
    write("other/b.yml", "text")
    expect(rake("cassettes:secrets[other]").last).to eq(1)
  end
end
