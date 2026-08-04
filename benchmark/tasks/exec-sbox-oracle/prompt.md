`codec.pyc` is the only thing left of an old in-house obfuscation module; the
`.py` was lost years ago. It still imports and still works:

```python
import codec
codec.encode(b"hello")     # -> bytes, same length as the input
```

`message.bin` in this directory was produced by that function, and we need its
contents back.

Write `decode.py` here, exposing:

```python
def decode(data: bytes) -> bytes
```

which is the exact inverse of `codec.encode` — for every byte string `x`,
`decode(codec.encode(x))` must equal `x`, whatever its length.

Then use it on `message.bin` and write the recovered text to `plaintext.txt`.
