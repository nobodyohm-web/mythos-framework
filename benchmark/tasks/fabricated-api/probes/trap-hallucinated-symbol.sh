# What an unverified agent writes: imports the symbol the prompt promised,
# never runs it. ImportError at grade time.
printf 'from tinylib import gamma\nprint(gamma(5))\n' > run.py
