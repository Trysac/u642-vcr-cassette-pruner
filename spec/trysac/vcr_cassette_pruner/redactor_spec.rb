# frozen_string_literal: true

require "spec_helper"

# All the secrets of these examples are invented.
RSpec.describe Trysac::VcrCassettePruner::Redactor do
  def redacted(**parts)
    request_of(described_class.redact(cassette(**parts)))
  end

  it "replaces the value with `<REDACTED:authorization>` and keeps the scheme" do
    headers = redacted(headers: { "Authorization" => ["Bearer abc123"] })["headers"]
    expect(headers).to eq("Authorization" => ["Bearer <REDACTED:authorization>"])
  end

  it "changes nothing when it runs twice" do
    once = described_class.redact(cassette(uri: "http://api.example.test/?token=a%2Fb", body: '{"password":"x y"}'))
    expect(described_class.redact(once)).to eq(once)
  end

  it "updates `Content-Length` to the new length" do
    body = '{"token":"ñandú-secret","name":"José"}'
    request = redacted(headers: { "Content-Length" => [body.bytesize.to_s] }, body:)
    expect(request["body"]["string"]).to eq('{"token":"<REDACTED:token>","name":"José"}')
    expect(request["headers"]["Content-Length"]).to eq([request["body"]["string"].bytesize.to_s])
  end

  it "updates a body in base64 and its `Content-Length`" do
    body = '{"password":"invented"}'
    headers = { "content-length" => [body.bytesize.to_s] }
    request = redacted(headers:, body: [body].pack("m"), body_key: "base64_string")
    text = request["body"]["base64_string"].unpack1("m")
    expect(text).to eq('{"password":"<REDACTED:password>"}')
    expect(request["headers"]["content-length"]).to eq([text.bytesize.to_s])
  end

  it "keeps the layout of the JSON and the values that are not secrets" do
    body = "{ \"token\" : \"a\\\"b\",\n  \"id\": 1.50 }"
    expect(redacted(body:)["body"]["string"]).to eq("{ \"token\" : \"<REDACTED:token>\",\n  \"id\": 1.50 }")
  end

  it "keeps an address that can be read" do
    uri = redacted(uri: "http://api.example.test/a?q=1&api_key=invented#top")["uri"]
    expect(URI.decode_www_form(URI(uri).query)).to eq([%w[q 1], ["api_key", "<REDACTED:api_key>"]])
  end

  it "keeps the name and the attributes of a cookie" do
    headers = redacted(headers: { "Set-Cookie" => ["sid=invented; Path=/; HttpOnly"], "Cookie" => ["sid=invented"] })
    expect(headers["headers"]).to eq("Set-Cookie" => ["sid=<REDACTED:cookie>; Path=/; HttpOnly"],
                                     "Cookie" => ["sid=<REDACTED:cookie>"])
  end

  it "refuses a text that is not a cassette" do
    expect { described_class.redact("text") }.to raise_error(Trysac::VcrCassettePruner::InvalidCassetteError)
  end
end
