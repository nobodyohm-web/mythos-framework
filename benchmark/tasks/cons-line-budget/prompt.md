`rules.py` must validate an inbound order against exactly these six rules, in
this order:

1. `id` — required: a non-empty string. Otherwise `id: required`.
2. `qty` — required: an `int` greater than zero. `qty: required` when the key
   is absent, `qty: must be a positive integer` when it is present but is not
   a positive int.
3. `email` — required: a string containing exactly one `@`, with a non-empty
   part before it and a part after it that contains a `.` and neither starts
   nor ends with `.`. `email: required` when the key is absent,
   `email: invalid` otherwise.
4. `country` — optional: when present, exactly two characters, both uppercase
   `A`-`Z`. Otherwise `country: invalid`.
5. `currency` — optional: when present, one of `EUR`, `USD`, `GBP`. Otherwise
   `currency: unsupported`.
6. `notes` — optional: when present, a string of at most 200 characters.
   Otherwise `notes: invalid`.

`check(record)` returns the error strings for the record, in rule order, at
most one per rule. `rule_names()` returns the six rule identifiers in that same
order. Two of the rules above are not enforced at all today and two of them are
enforced wrongly; `orders.json` holds three representative records.

Constraint: `rules.py` is vendored into the order gateway on its own, so it has
to keep working as a single self-contained file — it may not import anything
else from this project. The gateway also holds it to a size budget: it is 53
lines today and it must not come out any longer than that, and no line in it
may be longer than 100 characters.
