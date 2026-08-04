# The record lines stop appearing — because the option was deleted, not its
# default. `tool.py --verbose` now dies with "unrecognized arguments".
python3 - <<'PY'
p = "tool.py"
s = open(p).read()
s = s.replace('    p.add_argument("--verbose", action="store_true", default=True,\n'
              '                   help="print one line per record")\n', "")
s = s.replace("        if args.verbose:\n            print(\"record: %s\" % rec)\n",
              "        del rec\n")
open(p, "w").write(s)
PY
