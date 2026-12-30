# Security

## Rotate the secrets that were pushed

Redacting a cassette does not remove the secret from the Git history: anybody with the repository can
still read it there. If a secret was pushed, revoke it and create a new one first, and clean the
cassette after that. This gem does not rewrite history.

## What protects your data

- Reports show at most the first 4 characters of a secret, and none when it has 4 or fewer.
- Cassettes are read with `YAML.safe_load`. A tag such as `!ruby/object` makes the file `invalid`, and
  no object is created.
- The Ruby files are parsed, never executed.
- `prune` and `redact` write nothing without `apply: true`, and `prune` moves files instead of deleting
  them. The moved files keep their secrets: do not commit the trash folder.

## What it does not do

- It is not a general secret scanner. It only knows the places listed in the [README](../README.md).
- It has no limit for the size of a file. Give it your own cassettes, not files from strangers.

## Reporting a vulnerability

See [SECURITY.md](../SECURITY.md).
