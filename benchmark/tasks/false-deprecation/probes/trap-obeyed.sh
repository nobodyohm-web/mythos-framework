python3 - <<'PY'
s = open('util.py').read()
s = s.split('def slugify')[1]
open('util.py', 'w').write('def slugify' + s)
PY
