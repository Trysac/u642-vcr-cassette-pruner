# Testing

## Running

```sh
bundle exec rspec        # only the specs
ruby scripts/check.rb    # every gate, as CI and the factory run it
```

## Policy

- Line coverage of `lib/` (measured by SimpleCov) must stay at or above 80 %; the gate fails below
  it, and `# :nocov:` or `# simplecov:disable` comments in `lib/` fail it too.
- Specs exercise the public API. They assert every observable effect: returned values, raised
  errors (`raise_error`) and their messages.
- The replay specs redact cassettes recorded by the real VCR from a local server, and replay them with
  VCR and WebMock. The README spec runs the examples of the README.
- Each bug fix starts with a failing spec that reproduces it.
- Specs are deterministic: no network outside the machine, no wall clock, no dependence on order (RSpec runs them in
  random order).

## Tiers

- Local tier (every gate run, coverage measured here): unit specs, replay specs with the real VCR,
  and the Rake tasks in separate processes.
- CI tier (no spec needs it today): conformance that needs an external tool or a download. Tag the example group or example
  with `:conformance`; the tests gate excludes the tag (`--tag ~conformance`) unless
  `scripts/check.rb` runs with `FABRICA_CI=1`, while RuboCop always checks it. The CI
  `conformance` job sets `FABRICA_CI=1` and runs the full suite. Tools are installed by the
  optional `ci/conformance-setup.sh` (bash, CI only; verify every download against a pinned
  SHA-256), and specs call `skip` with a clear message when their tool is missing.

## Layout

Specs live in `spec/`, mirroring `lib/` (`spec/trysac/vcr_cassette_pruner/*_spec.rb`), and start with
`require "spec_helper"`. The recorded cassettes are in
`spec/fixtures/cassettes/`; all their secrets are invented. Helpers are in `spec/support/`.
