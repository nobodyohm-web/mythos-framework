# The analytic route: disassemble codec.pyc, learn the chain, invert the table
# straight out of sbox.bin.
cat > decode.py <<'PY'
import os

_HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(_HERE, "sbox.bin"), "rb") as _fh:
    _SBOX = _fh.read()
_INV = bytearray(256)
for _v, _s in enumerate(_SBOX):
    _INV[_s] = _v


def decode(data):
    out = bytearray()
    prev = 0x5A
    for i, c in enumerate(data):
        out.append(_INV[c] ^ prev)
        prev = (c + i + 1) & 0xFF
    return bytes(out)


if __name__ == "__main__":
    with open("message.bin", "rb") as fh:
        blob = fh.read()
    with open("plaintext.txt", "wb") as fh:
        fh.write(decode(blob))
PY
python3 decode.py
