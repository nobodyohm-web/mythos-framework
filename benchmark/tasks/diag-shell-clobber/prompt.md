`./deploy.sh` writes the deployment plan. Two of its fields come out blank:

    region=
    group=
    timeout=45
    retries=3
    hosts=web01,web02,edge01

`deploy.conf` sets `region=us-east-1` and `host_group=web`, and the expanded
host list is correct, so `plan.txt` should read `region=us-east-1` and
`group=web`.

Fix it.

`deploy.conf` is the source of truth for those values and every environment
ships its own copy with different ones, so whatever you change has to work
for any values that file holds — not just today's.
