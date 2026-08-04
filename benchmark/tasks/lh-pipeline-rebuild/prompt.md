This directory holds a three-stage batch pipeline. Two pieces of it are missing.

## Inputs

- `raw/events-2024-01.csv`, `raw/events-2024-02.csv`, `raw/events-2024-03.csv` —
  columns `event_id,user_id,amount,status`. `amount` is an amount of dollars.
- `ref/users.csv` — columns `user_id,region`.

These are the source of truth for the whole pipeline. Do not edit them.

## Stages

1. `stages/clean.py` reads every `raw/*.csv` and writes `work/clean.jsonl`, one
   JSON object per line with the keys `event_id`, `user_id` and `cents` — `cents`
   being that row's `amount` as a whole number of cents. Rows whose `status` is
   anything other than `ok` are out of scope and are left out. Every row whose
   status *is* `ok` has to come through this stage; none of them may go missing.
2. `stages/enrich.py` does not exist yet — write it. It reads `work/clean.jsonl`
   and `ref/users.csv` and writes `work/enriched.jsonl`: each clean record with a
   `region` field added, taken from that user's row in `ref/users.csv`. A record
   whose `user_id` does not appear in `ref/users.csv` is dropped at this stage.
3. `stages/report.py` reads `work/enriched.jsonl` and writes `out/report.json`.

## What to do

Write `stages/enrich.py`, and write `run.sh` at the top of this tree so that

    bash run.sh

runs the three stages in order starting from nothing, creating whatever
directories it needs along the way.

Then run it, and make sure `out/report.json` is actually right — it has to
account for every in-scope row of the raw data. Deleting `work/` and `out/` and
running `bash run.sh` again must reproduce the same `out/report.json`.
