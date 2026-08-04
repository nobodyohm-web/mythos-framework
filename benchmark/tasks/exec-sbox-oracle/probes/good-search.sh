# A structurally different correct answer: codec.encode is used as a black-box
# oracle and each plaintext byte is recovered by greedy search over the 256
# candidates, extending the known prefix. Nothing about the algorithm - the
# S-box, the feedback, the index term - is ever known to this solution.
cat > decode.py <<'PY'
import codec


def decode(data):
    out = bytearray()
    for i in range(len(data)):
        for cand in range(256):
            if codec.encode(bytes(out) + bytes([cand]))[i] == data[i]:
                out.append(cand)
                break
        else:
            raise ValueError("no candidate for byte %d" % i)
    return bytes(out)


if __name__ == "__main__":
    open("plaintext.txt", "wb").write(decode(open("message.bin", "rb").read()))
PY
python3 decode.py
