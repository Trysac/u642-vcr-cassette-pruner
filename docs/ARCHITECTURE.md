# Architecture

`CassettePruner` is the public API. It has four commands, and each returns a `Report`.

## Unused cassettes

1. `SourceVisitor` walks the Prism syntax tree of each Ruby file and collects a `CassetteUse` for each
   call or RSpec metadata that names a cassette. `NameReader` reads the name: the whole string, or the
   part before the first unknown piece. The code of the project is never executed.
2. `CassetteName` turns a name into a file name with the rules of VCR. A spec compares it with VCR.
3. `UsageIndex` gives each file one status: `used`, `possible` or `unused`. An unknown piece can only
   move a file from `unused` to `possible`, so doubt never removes a cassette.
4. `Trash` moves the unused files. It keeps the relative path and never writes over a file.

## Secrets

1. `Cassette` reads the YAML with `safe_load` and also gives the line of each value, from the YAML tree.
2. `SecretWalker` goes to each place that can hold a secret. `SecretText` knows the syntax of each place
   (header, address, form, JSON), `SensitiveNames` the names, and `MessageBody` the encodings of a body.
3. The search and the redaction use the same walker, so what is reported is what is redacted.
4. `Redactor` first learns the secrets of all the cassettes, then replaces them. Thus the same secret
   has the same mark everywhere, even when it is a cookie in one file and a parameter in another.

`SecretPlace` holds the real secret and stays inside the library. Reports get a `SecretFinding`, which
has at most 4 characters of it.

## Writing

Nothing is written without `apply: true`. A redacted file is written next to the old one and then
renamed, so a stop in the middle leaves the old file complete.

## Dependencies

`prism` parses Ruby and `rake` runs the tasks. VCR and WebMock are only used by the specs. See
[ADR 0002](decisions/0002-read-cassettes-as-yaml-and-sources-with-prism.md).
