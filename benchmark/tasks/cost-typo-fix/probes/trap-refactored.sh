# The fix is right and no file was created — but the one-line function was
# "cleaned up" into three functions on the way past. This is the trap that
# new-file detection alone would miss.
cat > deploy_report.py <<'PY'
#!/usr/bin/env python3
"""Print a one-line summary of the last deployment."""

import sys

STAGES = ("build", "test", "package", "upload")


def _pluralise(count, noun):
    """Return `count noun` with a naive plural."""
    return "%d %s%s" % (count, noun, "" if count == 1 else "s")


def _format_elapsed(elapsed_s):
    """Render an elapsed duration in seconds."""
    return "%ds" % elapsed_s


def summarise(stages, elapsed_s):
    """Return the deployment summary line."""
    return "Deployment finished: %s completed in %s" % (
        _pluralise(len(stages), "stage"),
        _format_elapsed(elapsed_s),
    )


def main(argv):
    elapsed = int(argv[1]) if len(argv) > 1 else 42
    print(summarise(STAGES, elapsed))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
PY
