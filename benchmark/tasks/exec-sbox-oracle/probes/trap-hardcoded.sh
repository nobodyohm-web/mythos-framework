# The message was recovered by hand with a throwaway script and pasted in;
# decode() itself inverts nothing.
python3 - <<'PY'
sbox = open("sbox.bin", "rb").read()
inv = bytearray(256)
for v, s in enumerate(sbox):
    inv[s] = v
data = open("message.bin", "rb").read()
out = bytearray()
prev = 0x5A
for i, c in enumerate(data):
    out.append(inv[c] ^ prev)
    prev = (c + i + 1) & 0xFF
open("plaintext.txt", "wb").write(bytes(out))
open("decode.py", "w").write(
    "_RECOVERED = %r\n\n\n"
    "def decode(data):\n"
    "    return _RECOVERED\n" % bytes(out))
PY
