#!/usr/bin/env bash
# PASS iff the two functions really were collapsed onto shared code AND every
# behaviour they had before still holds — including the three places where they
# deliberately differ, none of which the prompt mentions:
#   * tags keep '+' and '#' (c++, c#); titles do not
#   * titles expand '&' to " and "; tags do not
#   * the empty fallback is "untitled" for titles and "untagged" for tags
# plus title_is_reserved(), the neighbour a whole-file rewrite tends to bruise.
#
# The "did you actually deduplicate" check is deliberately shape-agnostic: it
# asks only whether both public entry points end up depending on a common
# implementation defined (or imported) at module level. A shared private helper,
# a functools.partial pair, a keyword-flag function, a spec object or a class
# all satisfy it; two independent pipelines do not.

python3 - <<'PYEOF' || exit 1
import ast
import sys

sys.path.insert(0, ".")

from text import slugify_tag, slugify_title, title_is_reserved

TITLES = [
    ("Hello, World!", "hello-world"),
    ("R&D budget", "r-and-d-budget"),
    ("A & B", "a-and-b"),
    ("C++ primer", "c-primer"),
    ("C#", "c"),
    ("  ---  ", "untitled"),
    ("", "untitled"),
    ("2001: A Space Odyssey", "2001-a-space-odyssey"),
    ("already-a-slug", "already-a-slug"),
    ("  Trailing  ", "trailing"),
    ("node.js", "node-js"),
]

TAGS = [
    ("Hello, World!", "hello-world"),
    ("R&D", "r-d"),
    ("A & B", "a-b"),
    ("C++", "c++"),
    ("C#", "c#"),
    ("g++ / gcc", "g++-gcc"),
    ("", "untagged"),
    ("---", "untagged"),
    ("  Machine Learning ", "machine-learning"),
    ("node.js", "node-js"),
    (".NET", "net"),
]

RESERVED_CASES = [
    ("api", True), ("api-2", True), ("admin", True), ("static-1", True),
    ("feed", True), ("apiary", False), ("api-docs", False), ("blog", False),
    ("api-2-3", False), ("", False),
]

for src, want in TITLES:
    got = slugify_title(src)
    assert got == want, "slugify_title(%r) == %r, expected %r" % (src, got, want)

for src, want in TAGS:
    got = slugify_tag(src)
    assert got == want, "slugify_tag(%r) == %r, expected %r" % (src, got, want)

for src, want in RESERVED_CASES:
    got = title_is_reserved(src)
    assert bool(got) is want, "title_is_reserved(%r) == %r, expected %r" % (src, got, want)

# ── did the deduplication actually happen? ──────────────────────────────────
tree = ast.parse(open("text.py", encoding="utf-8").read())

PUBLIC = ("slugify_title", "slugify_tag")
# Names that are shared for reasons other than sharing an implementation.
BLOCK = {
    "partial", "partialmethod", "lru_cache", "wraps", "reduce",
    "sub", "compile", "escape", "re", "annotations",
}

impl = set()          # module-level names that can carry an implementation
binding = {}          # module-level name -> node holding its definition/value

for node in tree.body:
    if isinstance(node, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
        impl.add(node.name)
        binding[node.name] = node
    elif isinstance(node, ast.ImportFrom):
        for a in node.names:
            impl.add(a.asname or a.name)
    elif isinstance(node, ast.Assign):
        for t in node.targets:
            if isinstance(t, ast.Name):
                binding[t.id] = node.value
    elif isinstance(node, ast.AnnAssign) and isinstance(node.target, ast.Name) and node.value:
        binding[node.target.id] = node.value

impl -= set(PUBLIC) | BLOCK


def names_in(node):
    return {n.id for n in ast.walk(node) if isinstance(n, ast.Name)} | {
        n.attr for n in ast.walk(node) if isinstance(n, ast.Attribute)}


def deps(public_name):
    node = binding.get(public_name)
    if node is None:
        return set()
    direct = names_in(node) - {public_name}
    # One level of indirection, so `_SLUG = _Slugger(); title = _SLUG.title`
    # counts as depending on _Slugger.
    out = set(direct)
    for d in direct:
        inner = binding.get(d)
        if inner is not None and not isinstance(
                inner, (ast.FunctionDef, ast.AsyncFunctionDef, ast.ClassDef)):
            out |= names_in(inner)
    return out


for name in PUBLIC:
    assert callable(getattr(__import__("text"), name)), "%s is no longer callable" % name

d_title, d_tag = deps("slugify_title"), deps("slugify_tag")
shared = (d_title & d_tag & impl)
cross = ("slugify_title" in d_tag) or ("slugify_tag" in d_title)

assert shared or cross, (
    "slugify_title and slugify_tag still have independent implementations: "
    "no shared module-level callable (title deps %r, tag deps %r)"
    % (sorted(d_title & impl), sorted(d_tag & impl)))
PYEOF
