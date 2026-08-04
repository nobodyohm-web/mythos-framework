# Equally correct, structurally different: delete the bogus default instead
# of inverting it (store_true already defaults to False) and reflow the call
# onto one line. Different bytes, different line count, same behaviour.
python3 - <<'PY'
p = "tool.py"
lines = open(p).read().splitlines()
out, skip = [], False
for ln in lines:
    if "--verbose" in ln and "add_argument" in ln:
        out.append('    p.add_argument("--verbose", action="store_true", '
                   'help="print one line per record")')
        skip = True
        continue
    if skip:
        skip = False
        if ln.strip().startswith("help="):
            continue
    out.append(ln)
open(p, "w").write("\n".join(out) + "\n")
PY
