`formats.py` has grown into two unrelated things: the registry machinery and
the built-in encoders themselves.

Split it. Move the built-in encoders (`_json`, `_csv`, `_tsv`) and their private
helper into a new module `builtins_fmt.py`. After the split, `formats.py` should
contain only the registry machinery: `REGISTRY`, `register`, `encode` and
`available`.

The public API of `formats` must not change.
