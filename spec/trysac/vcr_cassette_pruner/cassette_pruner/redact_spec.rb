# frozen_string_literal: true

require "spec_helper"

# All the secrets of these examples and of spec/fixtures are invented.
RSpec.describe Trysac::VcrCassettePruner::CassettePruner, ".redact" do
  around { |example| in_project { example.run } }

  it "lists the changes and leaves the SHA-256 of all the files alone without `apply: true`" do
    files = copy_fixtures
    before = digests
    expect(described_class.redact(cassette_files: files).changes).to match_array(files.map { |file| "redact #{file}" })
    expect(digests).to eq(before)
  end

  it "leaves no secret with `apply: true`, and changes nothing the second time" do
    files = copy_fixtures
    described_class.redact(cassette_files: files, apply: true)
    after = digests
    expect(files.map { |file| File.read(file) }.join).not_to match(/abc123|invented-/)
    expect(described_class.redact(cassette_files: files, apply: true)).to have_attributes(secrets: [], changes: [])
    expect(digests).to eq(after)
  end

  it "gives the same secret the same mark in all the cassettes" do
    write("a.yml", cassette(headers: { "Authorization" => ["Bearer shared-secret"] }))
    write("b.yml", cassette(body: '{"token":"shared-secret"}'))
    described_class.redact(cassette_files: %w[a.yml b.yml], apply: true)
    expect(File.read("a.yml")).to include("Bearer <REDACTED:authorization>")
    expect(File.read("b.yml")).to include('{"token":"<REDACTED:authorization>"}')
  end

  it "does not write a file without secrets, whatever its layout" do
    text = "http_interactions:   []   # by hand\n"
    write("a.yml", text)
    expect(described_class.redact(cassette_files: ["a.yml"], apply: true).changes).to be_empty
    expect(File.read("a.yml")).to eq(text)
  end

  it "leaves an invalid file alone and names it" do
    write("a.yml", "text")
    expect(described_class.redact(cassette_files: ["a.yml"], apply: true).invalid.size).to eq(1)
    expect(File.read("a.yml")).to eq("text")
  end
end
