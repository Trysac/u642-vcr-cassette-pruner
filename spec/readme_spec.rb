# frozen_string_literal: true

require "open3"
require "rbconfig"
require "spec_helper"

# Runs the Ruby examples of the README as they are written, in the project that it describes.
RSpec.describe "README examples" do
  def examples
    readme = File.read(File.expand_path("../README.md", __dir__), encoding: "UTF-8")
    readme.scan(/^```ruby\n(require "trysac.*?)^```$/m).flatten
  end

  def ruby(code)
    library = File.expand_path("../lib", __dir__)
    output, status = Open3.capture2e({ "RUBYOPT" => nil }, RbConfig.ruby, "-W0", "-I", library, "-e", code)
    [output.gsub("\r\n", "\n"), status.exitstatus]
  end

  def promised(code)
    code.scan(/^# => (.*\n)/).join
  end

  around { |example| in_project { example.run } }

  before do
    write("spec/api_spec.rb", 'VCR.use_cassette("users/list") { get }')
    write("spec/cassettes/users/list.yml", cassette(headers: { "Authorization" => ["Bearer abc123"] }))
    write("spec/cassettes/old/login.yml", Project::EMPTY)
  end

  it "print what the README says, in order" do
    expect(examples.size).to eq(2)
    expect(examples.map { |code| ruby(code) }).to eq(examples.map { |code| [promised(code), 0] })
  end
end
