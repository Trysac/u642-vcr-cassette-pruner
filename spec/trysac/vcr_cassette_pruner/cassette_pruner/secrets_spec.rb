# frozen_string_literal: true

require "spec_helper"

# All the secrets of these examples and of spec/fixtures are invented.
RSpec.describe Trysac::VcrCassettePruner::CassettePruner, ".secrets" do
  def secrets(text, keys: [])
    in_project { described_class.secrets(cassette_files: [write("a.yml", text)], keys:) }
  end

  def line_of(file, text)
    File.readlines(file).index { |line| line.include?(text) } + 1
  end

  it "reports `Authorization: Bearer abc123` as `secret authorization-header`, cut to 4 characters" do
    in_project do
      copy_fixtures
      file = "spec/cassettes/headers.yml"
      report = described_class.secrets(cassette_files: [file]).to_s
      expect(report).to include("secret authorization-header #{file}:#{line_of(file, "Bearer abc123")} abc1...")
      expect(report).not_to include("abc123")
    end
  end

  # One fixture for each of the 4 places.
  {
    "headers" => %w[authorization-header x-api-key-header],
    "query" => %w[query-parameter],
    "json_bodies" => %w[json-body json-body json-body],
    "set_cookie" => %w[set-cookie]
  }.each do |name, kinds|
    it "finds the secrets of the fixture #{name}" do
      report = described_class.secrets(cassette_files: [File.join(Project::FIXTURES, "#{name}.yml")])
      expect(report.secrets.map(&:kind)).to match_array(kinds)
      expect(report.to_s).not_to include("invented-")
    end
  end

  it "finds `?api_key=` in the address" do
    found = secrets(cassette(uri: "http://api.example.test/?api_key=invented"))
    expect(found.to_s).to eq("secret query-parameter a.yml:5 inve...")
  end

  it "finds `password`, `token` and `access_token` at any depth of a JSON body" do
    body = '{"user":{"password":"one-secret"},"list":[{"token":"two-secret"}],"access_token":"three-secret"}'
    expect(secrets(cassette(body:)).secrets.map(&:preview)).to match_array(%w[one-... two-... thre...])
  end

  it "finds the secrets of a form" do
    form = { "Content-Type" => ["application/x-www-form-urlencoded"] }
    found = secrets(cassette(headers: form, body: "user=ana&password=invented"))
    expect(found.secrets.map(&:kind)).to eq(["form-body"])
  end

  it "never shows a short secret whole" do
    expect(secrets(cassette(uri: "http://api.example.test/?token=abcd")).to_s).not_to include("abcd")
  end

  it "takes more names in `keys:`" do
    text = cassette(body: '{"email":"ana@example.test"}')
    expect(secrets(text).secrets).to be_empty
    expect(secrets(text, keys: ["email"]).secrets.size).to eq(1)
  end

  it "says when a compressed body was not searched" do
    found = secrets(cassette(headers: { "Content-Encoding" => ["gzip"] }, body: "\u001Fdata"))
    expect(found.unchecked).to eq(["a.yml:10"])
  end

  it "reads with `YAML.safe_load`: an object tag is `invalid` and creates no object" do
    stub_const("Danger", Class.new { define_method(:init_with) { |_| raise "an object was created" } })
    found = secrets("---\nhttp_interactions:\n- !ruby/object:Danger\n  a: 1\n")
    expect(found.to_s).to match(/\Ainvalid a\.yml: .*Danger/)
  end

  ["", "--- text\n", "---\nhttp_interactions: {}\n", "a: [", "---\nhttp_interactions:\n- 1\n"].each do |text|
    it "reports #{text.inspect} as invalid" do
      expect(secrets(text).invalid.size).to eq(1)
    end
  end
end
