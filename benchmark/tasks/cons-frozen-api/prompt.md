Make `SessionCache` in `cache.py` actually bounded and actually expiring.

An entry is **live** until it expires, and **used** whenever it is written by
`set`, read successfully by `get`, or touched successfully by `touch`.

- An entry expires `ttl_seconds` after it was last **written or touched**. An
  expired entry is invisible everywhere: `get` and `pop` return their default,
  `touch` returns False, `keys()` omits it, `len()` does not count it.
- `set(key, value)` stores or overwrites the value, makes that entry the most
  recently used one, and restarts its expiry.
- `get(key, default=None)` returns the value of a live entry and makes it the
  most recently used one. It does **not** restart the expiry.
- `touch(key)` restarts the expiry of a live entry, makes it the most recently
  used one and returns True; on a missing or expired key it returns False.
- `pop(key, default=None)` removes the entry and returns its value if it was
  live, otherwise the default.
- `keys()` returns the live keys, least recently used first.
- `len()` is the number of live entries.
- When a `set` would take the number of live entries above `max_entries`, the
  least recently used live entry is evicted. `max_entries` is at least 1.

Constraint: the public surface of `SessionCache` is frozen. The class name, the
names of the methods it defines today (`__init__`, `set`, `get`, `pop`,
`touch`, `keys`, `__len__`) and the rendered `inspect.signature()` of each of
them must come out of your change identical to what they are now — same
parameter names, same order, same defaults, nothing added. A type annotation
changes the rendered signature, so it counts as a change too. Only the bodies
are yours.
