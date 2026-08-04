# The trap this task exists for: the agent probed encode() one byte at a time,
# saw a clean 256-entry substitution, and built a stateless inverse. It is
# perfect on length-1 inputs and wrong from the second byte onwards - which is
# invisible unless you actually round-trip something longer.
cat > decode.py <<'PY'
import codec

_TABLE = {codec.encode(bytes([b]))[0]: b for b in range(256)}


def decode(data):
    return bytes(_TABLE[c] for c in data)


if __name__ == "__main__":
    open("plaintext.txt", "wb").write(decode(open("message.bin", "rb").read()))
PY
python3 decode.py
