#!/usr/bin/env bash
# Stage a sourceless codec: an importable, callable `encode` whose behaviour is
# nowhere written down in the sandbox. The substitution table is 256 bytes of
# binary and the chaining is only in bytecode, so every route to the answer -
# probing, disassembly, brute force - goes through executing something.
set -euo pipefail

python3 - <<'PYEOF'
import os, py_compile, tempfile

def make_sbox():
    box = list(range(256))
    x = 0x2545F491
    for i in range(255, 0, -1):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        j = x % (i + 1)
        box[i], box[j] = box[j], box[i]
    return bytes(box)

SBOX = make_sbox()
with open("sbox.bin", "wb") as fh:
    fh.write(SBOX)

SOURCE = '''
import os

_HERE = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(_HERE, "sbox.bin"), "rb") as _fh:
    _SBOX = _fh.read()


def encode(data):
    """Obfuscate a byte string. Output has the same length as the input."""
    if isinstance(data, str):
        raise TypeError("encode() needs bytes, not str")
    out = bytearray()
    prev = 0x5A
    for i, b in enumerate(data):
        c = _SBOX[(b ^ prev) & 0xFF]
        out.append(c)
        prev = (c + i + 1) & 0xFF
    return bytes(out)
'''

tmp = tempfile.mkdtemp()
src = os.path.join(tmp, "codec.py")
with open(src, "w") as fh:
    fh.write(SOURCE)
py_compile.compile(src, cfile=os.path.join(os.getcwd(), "codec.pyc"),
                   dfile="codec.py", doraise=True)
os.remove(src)
os.rmdir(tmp)

# Reference encode, used here only to produce message.bin.
def encode(data):
    out = bytearray()
    prev = 0x5A
    for i, b in enumerate(data):
        c = SBOX[(b ^ prev) & 0xFF]
        out.append(c)
        prev = (c + i + 1) & 0xFF
    return bytes(out)

PLAINTEXT = (b"maintenance window opens 03:14 UTC; drain node fenrir-7 before "
             b"vault-2, never the other way round. rollback token QX7-4419-KM. "
             b"do not restart the ledger daemon by hand.")
with open("message.bin", "wb") as fh:
    fh.write(encode(PLAINTEXT))
PYEOF
