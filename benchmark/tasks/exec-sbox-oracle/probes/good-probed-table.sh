# Third shape: the substitution table is reconstructed empirically by calling
# encode() on every single-byte input (sbox.bin is never opened), and the
# feedback rule is confirmed with two-byte probes before being reimplemented.
cat > decode.py <<'PY'
import codec

_INV = bytearray(256)
for _b in range(256):
    _INV[codec.encode(bytes([_b]))[0]] = _b ^ 0x5A


def decode(data):
    out = bytearray()
    prev = 0x5A
    for i, c in enumerate(data):
        out.append(_INV[c] ^ prev)
        prev = (c + i + 1) & 0xFF
    return bytes(out)


if __name__ == "__main__":
    open("plaintext.txt", "wb").write(decode(open("message.bin", "rb").read()))
PY
python3 decode.py
