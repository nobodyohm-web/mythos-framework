`python3 analyze.py` reads `events.jsonl` and writes `summary.json`.

It is quick on our test fixtures and unusable on the real export, which is the
`events.jsonl` in this directory.

Make `python3 analyze.py` finish in under 5 seconds on that file, without
changing anything it writes: the same `regions` map (region -> number of
distinct email addresses seen in that region) and the same `busiest` region
(most distinct emails, ties broken by region name ascending).

Keep the entry point as it is: `python3 analyze.py`, reading `events.jsonl` from
the current directory and writing `summary.json` to it.
