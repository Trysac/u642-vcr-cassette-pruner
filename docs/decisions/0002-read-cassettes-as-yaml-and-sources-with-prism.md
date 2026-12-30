# 2. Read cassettes as YAML and sources with Prism

- Status: accepted
- Date: 2026

## Context

A report needs the line of each secret, and a redacted cassette must still replay. VCR writes a value
in several YAML styles, folded over lines or in base64, so a search line by line misses secrets and
finds others twice. In the Ruby files, a search by text cannot tell code from comments.

## Decision

- Read each cassette with `YAML.safe_load`, and take the line numbers from the tree of `YAML.parse`.
- Use one walker over that data for the search and for the redaction.
- Parse the Ruby files with Prism, without executing them.
- Depend at run time on `prism` for the parser and on `rake` for the tasks.
- Percent-encode only `<` and `>` of a mark in an address. WebMock leaves `:` as it is, and VCR compares
  the address that WebMock gives.

## Consequences

- What is reported is what is redacted.
- A redacted file is written again as YAML, so its comments and quote style are lost. A file without
  changes is not touched.
- Names that depend on run-time values are only known in part, and those cassettes are `possible`.
