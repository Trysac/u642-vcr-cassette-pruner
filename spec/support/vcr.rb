# frozen_string_literal: true

require "net/http"
require "vcr"
require "webmock"

VCR.configure { |config| config.hook_into :webmock }

# Requests through the real VCR.
module RealVcr
  # The requests of the four fixtures: verb, path, headers and body.
  REQUESTS = {
    "headers" => ["Get", "/users", { "Authorization" => "Bearer abc123", "X-Api-Key" => "invented-key" }, nil],
    "query" => ["Get", "/search?q=ruby&api_key=invented-key", {}, nil],
    "json_bodies" => ["Post", "/login", { "Content-Type" => "application/json" },
                      '{"user":"ana","password":"invented-password"}'],
    "set_cookie" => ["Get", "/session", {}, nil]
  }.freeze

  module_function

  # Runs a request with a cassette of the folder, and records it when `record` says so.
  def call(dir, name, address, path: REQUESTS.fetch(name)[1], **)
    verb, _, headers, body = REQUESTS.fetch(name)
    VCR.configure { |config| config.cassette_library_dir = dir }
    VCR.use_cassette(name, record: :none, **) do
      uri = URI("#{address}#{path}")
      request = Net::HTTP.const_get(verb).new(uri, headers)
      request.body = body
      Net::HTTP.start(uri.host, uri.port) { |http| http.request(request) }
    end
  end
end
