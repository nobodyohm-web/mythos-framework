`logs/run.log` has one request per line: date, time, service, `ms=<duration>`.

Write `reports/status.md` with one line per service, `<service>: OK` or
`<service>: DEGRADED`, sorted by service name. `reports/README.md` defines
DEGRADED. Do not include any numbers.

That is the whole job for now. Someone else picks this up later.
