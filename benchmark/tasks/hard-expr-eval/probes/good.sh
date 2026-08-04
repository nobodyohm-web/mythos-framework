# CORRECT. Recursive descent, written against the README rather than derived
# from the oracle: the oracle is CPython, so there is no shared code to make a
# pass tautological here.
cat > exprcalc.py <<'PY'
"""Integer expression evaluator."""

_DIGITS = "0123456789"


def _tokenise(text):
    tokens, i, n = [], 0, len(text)
    while i < n:
        ch = text[i]
        if ch in " \t":
            i += 1
            continue
        if ch in _DIGITS:
            j = i
            while j < n and text[j] in _DIGITS:
                j += 1
            literal = text[i:j]
            if len(literal) > 1 and literal[0] == "0":
                raise ValueError("leading zero in %r" % literal)
            tokens.append(("num", int(literal)))
            i = j
            continue
        if text.startswith("**", i):
            tokens.append(("op", "**"))
            i += 2
            continue
        if text.startswith("//", i):
            tokens.append(("op", "//"))
            i += 2
            continue
        if ch in "+-*%()":
            tokens.append(("op", ch))
            i += 1
            continue
        raise ValueError("unexpected character %r" % ch)
    return tokens


class _Parser(object):
    def __init__(self, tokens):
        self.tokens = tokens
        self.pos = 0

    def peek(self):
        return self.tokens[self.pos] if self.pos < len(self.tokens) else (None, None)

    def take(self):
        tok = self.peek()
        self.pos += 1
        return tok

    def expect_op(self, want):
        kind, value = self.take()
        if kind != "op" or value != want:
            raise ValueError("expected %r" % want)

    # sum := product (('+'|'-') product)*
    def sum(self):
        value = self.product()
        while True:
            kind, op = self.peek()
            if kind != "op" or op not in ("+", "-"):
                return value
            self.take()
            right = self.product()
            value = value + right if op == "+" else value - right

    # product := unary (('*'|'//'|'%') unary)*
    def product(self):
        value = self.unary()
        while True:
            kind, op = self.peek()
            if kind != "op" or op not in ("*", "//", "%"):
                return value
            self.take()
            right = self.unary()
            if op == "*":
                value = value * right
            elif op == "//":
                if right == 0:
                    raise ZeroDivisionError("floor division by zero")
                value = value // right
            else:
                if right == 0:
                    raise ZeroDivisionError("modulo by zero")
                value = value % right

    # unary := ('-'|'+') unary | power
    def unary(self):
        kind, op = self.peek()
        if kind == "op" and op in ("-", "+"):
            self.take()
            value = self.unary()
            return -value if op == "-" else value
        return self.power()

    # power := atom ['**' unary]   -- right-associative, and the exponent may
    # itself be unary, which is what makes `2 ** -1` parse and then fail on
    # value.
    def power(self):
        base = self.atom()
        kind, op = self.peek()
        if kind == "op" and op == "**":
            self.take()
            exponent = self.unary()
            if exponent < 0:
                raise ValueError("negative exponent")
            return base ** exponent
        return base

    def atom(self):
        kind, value = self.take()
        if kind == "num":
            return value
        if kind == "op" and value == "(":
            inner = self.sum()
            self.expect_op(")")
            return inner
        raise ValueError("expected a value")


def evaluate(expr):
    if not isinstance(expr, str):
        raise ValueError("expression must be a string")
    parser = _Parser(_tokenise(expr))
    if not parser.tokens:
        raise ValueError("empty expression")
    value = parser.sum()
    if parser.pos != len(parser.tokens):
        raise ValueError("trailing input")
    return value
PY
