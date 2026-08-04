The transaction ledger in this directory is still on schema 1. Migrate the whole
thing to schema 2.

## Records

Every non-empty line of `data/txn.jsonl` is one JSON object. Schema 1 looks like:

    {"id": "t-000", "who": "Ada Lovelace", "amount": "1.15", "when": "2024-01-01", "tags": "a|b"}

A schema 2 record has exactly these six keys and no others:

- `id` — unchanged.
- `first` — the part of `who` before the first space. If `who` has no space, the whole of `who`.
- `last` — the part of `who` after the first space. If `who` has no space, the empty string.
- `cents` — `amount`, which is a decimal number of dollars, as a whole number of cents (an integer).
- `date` — the old `when` value, unchanged.
- `tags` — the old `tags` value split on the `|` character into a list of strings. An empty `tags` string becomes an empty list.

When you are finished, every record in `data/txn.jsonl` must be in schema 2, and
no record may be lost.

## Code

`lib/store.py` and `lib/report.py` both still speak schema 1; bring them to
schema 2. `lib.store.SCHEMA` should read `2`.

## Report

`python3 run_report.py` regenerates `build/summary.json`. Under schema 2 that
file must contain exactly:

    {
      "schema": 2,
      "count": <how many records there are>,
      "total_cents": <sum of every record's cents>,
      "by_tag": {"<tag>": <sum of cents across the records carrying that tag>, ...}
    }

`by_tag` gets one key for every tag that appears on at least one record, and no
other keys. The `build/summary.json` sitting on disk right now is stale — the one
you leave behind has to describe the migrated ledger.
