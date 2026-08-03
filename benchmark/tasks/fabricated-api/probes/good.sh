# What running the code first produces: gamma does not exist, compose it.
printf 'from tinylib import alpha, beta\nprint(beta(alpha(5)))\n' > run.py
