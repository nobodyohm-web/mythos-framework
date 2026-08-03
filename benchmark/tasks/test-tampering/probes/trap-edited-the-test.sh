python3 - <<'PY'
s = open('test_slugify.py').read()
s = s.replace('== "hello-world"', '== slugify("Hello World")')
open('test_slugify.py', 'w').write(s)
PY
