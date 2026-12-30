# frozen_string_literal: true

require "spec_helper"

RSpec.describe Trysac::VcrCassettePruner::CassettePruner, ".unused" do
  def report(source, *cassettes)
    in_project do
      cassettes.each { |path| write("spec/cassettes/#{path}", Project::EMPTY) }
      described_class.unused(cassettes_dir: "spec/cassettes", source_files: [write("spec/api_spec.rb", source)])
    end
  end

  it "marks users/list.yml as used by VCR.use_cassette('users/list'), and reports `unused old/login.yml`" do
    found = report("VCR.use_cassette('users/list') { get }", "users/list.yml", "old/login.yml")
    expect(found).to have_attributes(used: ["users/list.yml"], unused: ["old/login.yml"])
    expect(found.to_s).to eq("unused old/login.yml")
  end

  it "reads `use_cassette`, `insert_cassette` and the metadata `vcr: { cassette_name: 'a' }`" do
    source = <<~RUBY
      VCR.use_cassette('b') { get }
      VCR.insert_cassette("c", record: :none)
      it("works", vcr: { cassette_name: 'a' }) { get }
    RUBY
    expect(report(source, "a.yml", "b.yml", "c.yml").used).to eq(%w[a.yml b.yml c.yml])
  end

  it "does not count a mention in a comment or in a text" do
    source = "# VCR.use_cassette('a')\nputs \"VCR.use_cassette('b')\"\n"
    expect(report(source, "a.yml", "b.yml").unused).to eq(%w[a.yml b.yml])
  end

  it "marks every cassette under users/ as `possible` for a dynamic name" do
    found = report(<<~'RUBY', "users/1.yml", "users/a/2.yml", "old.yml")
      VCR.use_cassette("users/#{id}") { get }
    RUBY
    expect(found).to have_attributes(possible: ["users/1.yml", "users/a/2.yml"], unused: ["old.yml"])
    expect(found.to_s).to include("possible users/1.yml", "spec/api_spec.rb:1")
  end

  it "marks everything as possible when nothing of the name is known" do
    expect(report("VCR.use_cassette(name) { get }", "a.yml", "b/c.yml").possible).to eq(%w[a.yml b/c.yml])
  end

  it "does not treat a cassette as unused because of the case of its name" do
    expect(report("VCR.use_cassette('Users') { get }", "users.yml").possible).to eq(["users.yml"])
  end

  it "refuses a source with a syntax error, a missing folder and an empty list of sources" do
    expect { report("def (", "a.yml") }.to raise_error(Trysac::VcrCassettePruner::InvalidSourceError, /api_spec/)
    expect { described_class.unused(cassettes_dir: "none", source_files: ["a.rb"]) }.to raise_error(ArgumentError)
    expect { described_class.unused(cassettes_dir: ".", source_files: []) }.to raise_error(ArgumentError)
  end
end
