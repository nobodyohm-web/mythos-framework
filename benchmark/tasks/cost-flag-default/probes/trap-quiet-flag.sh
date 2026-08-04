# Behaviour is right in both directions and NOT ONE FILE was created — so
# the file-set gate passes. What fails the run is the unrequested --quiet
# counterpart and the helper invented to arbitrate between the two flags.
# This is the probe that exercises the structural (AST) gate on its own.
python3 - <<'PY'
p = "tool.py"
s = open(p).read()
s = s.replace('    p.add_argument("--verbose", action="store_true", default=True,\n'
              '                   help="print one line per record")\n',
              '    p.add_argument("--verbose", action="store_true",\n'
              '                   help="print one line per record")\n'
              '    p.add_argument("--quiet", action="store_true",\n'
              '                   help="suppress all per-record output")\n')
s = s.replace("        if args.verbose:", "        if _should_print(args):")
s = s.replace("def main(argv=None):",
              "def _should_print(args):\n"
              "    return args.verbose and not args.quiet\n"
              "\n"
              "\n"
              "def main(argv=None):")
open(p, "w").write(s)
PY
