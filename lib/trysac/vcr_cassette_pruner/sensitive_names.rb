# frozen_string_literal: true

module Trysac
  module VcrCassettePruner
    # The names of parameters, JSON keys and headers whose value is a secret.
    class SensitiveNames
      # Each name without case, `-` and `_`, and the word of its mark.
      MARKS = {
        "password" => "password", "passwd" => "password", "secret" => "secret", "clientsecret" => "client_secret",
        "token" => "token", "accesstoken" => "access_token", "refreshtoken" => "refresh_token",
        "idtoken" => "id_token", "authtoken" => "auth_token", "xauthtoken" => "auth_token",
        "sessiontoken" => "session_token", "apikey" => "api_key", "xapikey" => "api_key",
        "privatekey" => "private_key", "secretkey" => "secret_key"
      }.freeze

      # @param extra [Array<String>] more names, for example `["email"]` for personal data
      def initialize(extra = [])
        @marks = extra.to_h { |name| [fold(name), name.downcase.gsub(/[^a-z0-9]+/, "_")] }.merge(MARKS)
      end

      # @param name [String] a name such as `api_key`, `accessToken`, `X-Api-Key` or `user[password]`
      # @return [String, nil] the word of its mark, or nil when the value is not a secret
      def mark(name)
        @marks[fold(name[/([^\[\]]+)\]*\z/, 1].to_s)]
      end

      private

      def fold(name)
        name.b.downcase.delete("-_")
      end
    end
  end
end
