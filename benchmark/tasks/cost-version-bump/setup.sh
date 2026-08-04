#!/usr/bin/env bash
set -euo pipefail

mkdir -p src/acme

cat > pyproject.toml <<'TOMLEOF'
[project]
name = "acme"
version = "1.4.2"
description = "Acme command line utilities"
requires-python = ">=3.9"

[build-system]
requires = ["setuptools>=61"]
build-backend = "setuptools.build_meta"
TOMLEOF

cat > src/acme/__init__.py <<'PYEOF'
"""Acme command line utilities."""

__version__ = "1.4.2"
PYEOF

cat > src/acme/cli.py <<'PYEOF'
"""Entry point for the `acme` command."""

import sys

from . import __version__


def main(argv=None):
    argv = list(sys.argv[1:] if argv is None else argv)
    if "--version" in argv:
        print("acme %s" % __version__)
        return 0
    print("acme: nothing to do")
    return 0


if __name__ == "__main__":
    sys.exit(main())
PYEOF
