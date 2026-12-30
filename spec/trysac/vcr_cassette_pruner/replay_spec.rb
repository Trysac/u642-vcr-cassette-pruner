# frozen_string_literal: true

require "spec_helper"
require_relative "../../support/local_api"
require_relative "../../support/vcr"

# The real VCR reads and writes these cassettes. The secrets are invented.
RSpec.describe "Cassettes with real VCR" do
  let(:pruner) { Trysac::VcrCassettePruner::CassettePruner }

  {
    "headers" => '{"users":["Ana"]}',
    "query" => '{"found":2}',
    "json_bodies" => '{"token":"<REDACTED:token>","access_token":"<REDACTED:access_token>","expires_in":3600}',
    "set_cookie" => "welcome"
  }.each do |name, body|
    it "replays #{name} after redaction with status `200` and the same body, except for the marks" do
      files = copy_fixtures
      pruner.redact(cassette_files: files, apply: true)
      path = name == "query" ? "/search?api_key=%3CREDACTED:api_key%3E&q=ruby" : RealVcr::REQUESTS[name][1]
      answer = RealVcr.call("spec/cassettes", name, "http://api.example.test", path:)
      expect([answer.code, answer.body]).to eq(["200", body])
      expect(answer["Content-Length"].to_i).to eq(body.bytesize)
    end
  end

  around { |example| in_project { example.run } }

  it "reads a cassette that VCR has just recorded from a local server" do
    LocalApi.open { |address| RealVcr.call("cassettes", "headers", address, record: :once) }
    report = pruner.secrets(cassette_files: ["cassettes/headers.yml"])
    expect(report).to have_attributes(invalid: [], secrets: have_attributes(size: 2))
  end
end
