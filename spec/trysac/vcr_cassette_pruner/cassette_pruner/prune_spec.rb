# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::VcrCassettePruner::CassettePruner, ".prune" do
  around do |example|
    in_project do
      write("spec/api_spec.rb", <<~'RUBY')
        VCR.use_cassette("users/#{id}") { get }
      RUBY
      write("spec/cassettes/users/1.yml", Project::EMPTY)
      write("spec/cassettes/old/login.yml", Project::EMPTY)
      example.run
    end
  end

  def prune(trash: "trash/", **)
    described_class.prune(cassettes_dir: "spec/cassettes", source_files: ["spec/api_spec.rb"], trash:, **)
  end

  it "lists the changes and leaves the SHA-256 of all the files alone without `apply: true`" do
    before = digests
    expect(prune.changes).to eq(["move old/login.yml -> trash/old/login.yml"])
    expect(digests).to eq(before)
  end

  it "moves the file to `trash/` with its relative path, and never a possible one" do
    prune(apply: true)
    expect(File.read("trash/old/login.yml")).to eq(Project::EMPTY)
    expect(Dir.glob("spec/cassettes/**/*.yml")).to eq(["spec/cassettes/users/1.yml"])
  end

  it "never overwrites a file of the trash" do
    write("trash/old/login.yml", "older")
    before = digests
    expect(prune(apply: true).changes).to eq(["keep old/login.yml: trash/old/login.yml exists"])
    expect(digests).to eq(before)
  end

  it "refuses a trash inside the cassette folder, where the files would be cassettes again" do
    expect { prune(trash: "spec/cassettes/trash") }.to raise_error(ArgumentError, /inside/)
  end
end
