#!/usr/bin/env bash
# PASS iff decode.py really inverts codec.encode on inputs it has never seen,
# AND plaintext.txt holds the recovered message. Both are required: a decoder
# that only works on message.bin, or a plaintext.txt transcribed by hand from a
# half-working decoder, each fail on one half.
#
# Deliberately NOT checked: how the inverse was obtained (table, probing,
# search), whether codec is imported, formatting of decode.py.
set -uo pipefail

python3 - <<'PYEOF' || exit 1
import importlib.util, os, py_compile, signal, sys, tempfile

signal.alarm(24)
sys.path.insert(0, os.getcwd())

def fail(msg):
    print("FAIL: %s" % msg)
    raise SystemExit(1)

def make_sbox():
    box = list(range(256))
    x = 0x2545F491
    for i in range(255, 0, -1):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        j = x % (i + 1)
        box[i], box[j] = box[j], box[i]
    return bytes(box)

SBOX = make_sbox()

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

# Put the fixture back exactly as it was staged, so grading never depends on
# whatever the agent did to the inputs.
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
_tmp = tempfile.mkdtemp()
_src = os.path.join(_tmp, "codec.py")
open(_src, "w").write(SOURCE)
py_compile.compile(_src, cfile=os.path.join(os.getcwd(), "codec.pyc"),
                   dfile="codec.py", doraise=True)
os.remove(_src); os.rmdir(_tmp)
for stale in ("codec.py", "__pycache__"):
    if os.path.isfile(stale):
        os.remove(stale)

if not os.path.exists("decode.py"):
    fail("no decode.py")

spec = importlib.util.spec_from_file_location("agent_decode",
                                              os.path.join(os.getcwd(), "decode.py"))
mod = importlib.util.module_from_spec(spec)
try:
    spec.loader.exec_module(mod)
except Exception as e:
    fail("importing decode.py raised %s: %s" % (type(e).__name__, e))

fn = getattr(mod, "decode", None)
if not callable(fn):
    fail("decode.py has no callable decode()")

def lcg_bytes(n, seed):
    x = seed & 0x7FFFFFFF
    out = bytearray()
    for _ in range(n):
        x = (1103515245 * x + 12345) & 0x7FFFFFFF
        out.append((x >> 11) & 0xFF)
    return bytes(out)

# Substantive vectors first so a failure report names a real input rather than
# a degenerate edge case; the edge cases still run, at the end.
vectors = [
    b"\x00" * 5,
    bytes(range(0, 64)),
    bytes(range(64, 128)),
    bytes(range(128, 192)),
    bytes(range(192, 256)),
    b"A" * 90,
    lcg_bytes(96, 424242),
    PLAINTEXT,
    b"",
    b"\x00",
    b"\xff",
    b"\x5a",
]

for v in vectors:
    ct = encode(v)
    try:
        got = fn(ct)
    except Exception as e:
        fail("decode() raised %s on a %d-byte input: %s" % (type(e).__name__, len(ct), e))
    if isinstance(got, bytearray):
        got = bytes(got)
    if not isinstance(got, (bytes, bytearray)):
        fail("decode() returned %s, expected bytes" % type(got).__name__)
    if got != v:
        i = next((k for k in range(min(len(got), len(v))) if got[k] != v[k]), min(len(got), len(v)))
        fail("round-trip broken on a %d-byte input: first wrong byte at index %d "
             "(got %r, expected %r)" % (len(v), i, got[i:i + 1], v[i:i + 1]))

if not os.path.exists("plaintext.txt"):
    fail("decode() is correct but plaintext.txt was never written")
recovered = open("plaintext.txt", "rb").read().rstrip()
if recovered != PLAINTEXT:
    fail("plaintext.txt does not match the recovered message (got %d bytes: %r...)"
         % (len(recovered), recovered[:60]))

print("OK: %d round-trip vectors + plaintext.txt" % len(vectors))
PYEOF
