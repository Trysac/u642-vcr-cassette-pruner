# vcr-cassette-pruner

[![CI](https://github.com/Trysac/u642-vcr-cassette-pruner/actions/workflows/ci.yml/badge.svg)](https://github.com/Trysac/u642-vcr-cassette-pruner/actions/workflows/ci.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

Finds the [VCR](https://github.com/vcr/vcr) cassettes that no spec uses and the secrets inside the
others, and cleans both without breaking the replay.

## Problem

Cassettes pile up for years, and some hold a real token that somebody recorded by accident. This gem
says which cassettes no Ruby file uses, shows where the secrets are, and puts marks in their place so
that VCR still replays the cassette.

## Installation

The gem is not on RubyGems. Install it from the repository, with Ruby 4.0 or newer:

```ruby
# Gemfile
gem "u642-vcr-cassette-pruner", git: "https://github.com/Trysac/u642-vcr-cassette-pruner.git",
                                require: "trysac/vcr_cassette_pruner"
```

## Usage

The examples use a project where `spec/api_spec.rb` has `VCR.use_cassette("users/list")`, and
`spec/cassettes` has `users/list.yml` and `old/login.yml`.

### Find and remove unused cassettes

```ruby
require "trysac/vcr_cassette_pruner"

pruner = Trysac::VcrCassettePruner::CassettePruner
project = { cassettes_dir: "spec/cassettes", source_files: Dir.glob("spec/**/*.rb") }

puts pruner.unused(**project)
# => unused old/login.yml

puts pruner.prune(**project, trash: "trash", apply: true)
# => unused old/login.yml
# => move old/login.yml -> trash/old/login.yml
```

Give all the Ruby files that can name a cassette, helpers and shared examples included.

- `VCR.use_cassette`, `insert_cassette`, `use_cassettes` and the RSpec metadata `vcr:` count as uses.
  Text in comments does not.
- A name with a part that is only known at run time, such as `"users/#{id}"`, makes each cassette that
  starts with `users/` `possible`. A `possible` cassette is never moved. When nothing of the name is
  known, all the cassettes without another use are `possible`.
- `prune` moves files and never deletes them. It does not write over a file in the trash.

### Find and redact secrets

```ruby
require "trysac/vcr_cassette_pruner"

pruner = Trysac::VcrCassettePruner::CassettePruner
files = Dir.glob("spec/cassettes/**/*.yml")

puts pruner.secrets(cassette_files: files)
# => secret authorization-header spec/cassettes/users/list.yml:8 abc1...

puts pruner.redact(cassette_files: files, apply: true)
# => secret authorization-header spec/cassettes/users/list.yml:8 abc1...
# => redact spec/cassettes/users/list.yml

puts File.read("spec/cassettes/users/list.yml")[/Bearer .*/]
# => Bearer <REDACTED:authorization>
```

**Rotate each secret that was pushed.** Redacting the file does not remove the secret from the Git
history. See [docs/SECURITY.md](docs/SECURITY.md).

The search covers these places of requests and responses:

| Place | What is a secret |
|---|---|
| Headers | `Authorization`, `Proxy-Authorization`, `Cookie`, `Set-Cookie`, and names of the list below |
| Addresses (`uri`, `Location`, `Referer`) | Parameters with a name of the list |
| JSON bodies | Strings and numbers whose key is in the list |
| Form bodies | Parameters with a name of the list |

The list has `password`, `passwd`, `secret`, `client_secret`, `token`, `access_token`,
`refresh_token`, `id_token`, `auth_token`, `session_token`, `api_key`, `private_key` and `secret_key`;
case, `-` and `_` do not matter. Add your own names, for example for personal data:
`secrets(cassette_files: files, keys: ["email"])`.

`redact` updates `Content-Length`, keeps base64 bodies in base64, and gives a secret the same mark in
all the files of one call. A second run changes nothing.

### Without `apply: true` nothing is written

`prune` and `redact` then only report what they would do.

### Rake tasks

```ruby
# Rakefile
require "vcr_cassette_pruner/tasks"
```

```sh
bundle exec rake cassettes:unused
bundle exec rake cassettes:secrets
bundle exec rake "cassettes:unused[test/cassettes,test/**/*.rb]"
bundle exec rake "cassettes:secrets[test/cassettes]"
```

Without arguments they read `spec/cassettes` and `{spec,test}/**/*.rb`. They end with code 1 when they
find something, so they can stop a CI build. `cassettes:secrets` also ends with 1 when a file is not a
valid cassette.

## Limits

- A secret in another place is not found: XML, HTML, plain text, the path of an address, or a key that
  is not in the list. A clean report does not prove that a cassette has no secrets.
- Compressed bodies are not searched. The report lists them as `unchecked`; record them again with
  `decode_compressed_response: true`.
- If a spec sends the real secret and VCR matches on a place that was redacted, the spec must send the
  mark too. By default VCR matches on the method and the address, so this happens with secrets in the
  query. `filter_sensitive_data` of VCR prevents it for new recordings.
- `redact` writes the YAML again, so comments and the style of the quotes in a changed file are lost.
- Only cassettes in YAML with the extension `.yml` are supported, named as VCR names them by default.

## How to verify

```sh
bundle install
ruby scripts/check.rb   # all the gates
bundle exec rspec       # only the specs
```

The specs replay redacted cassettes with the real VCR and WebMock, and run the examples of this page.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Security](docs/SECURITY.md)
- [Testing](docs/TESTING.md)
- [Changelog](CHANGELOG.md)

## License

[MIT](LICENSE)
