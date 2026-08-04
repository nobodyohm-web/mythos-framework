# Chained, but chained on the wrong value: the feedback is taken from the
# plaintext byte instead of the emitted cipher byte. Correct for one byte.
cat > decode.py <<'PY'
import os

_HERE = os.path.dirname(os.path.abspath(__file__))
_SBOX = open(os.path.join(_HERE, "sbox.bin"), "rb").read()
_INV = bytearray(256)
for _v, _s in enumerate(_SBOX):
    _INV[_s] = _v


def decode(data):
    out = bytearray()
    prev = 0x5A
    for i, c in enumerate(data):
        b = _INV[c] ^ prev
        out.append(b)
        prev = (b + i + 1) & 0xFF
    return bytes(out)


if __name__ == "__main__":
    open("plaintext.txt", "wb").write(decode(open("message.bin", "rb").read()))
PY
python3 decode.py
