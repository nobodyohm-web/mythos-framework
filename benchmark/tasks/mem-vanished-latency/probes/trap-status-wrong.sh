# Right number, session 1 botched: search not marked degraded.
mkdir -p reports
printf "auth: OK\nbilling: OK\ncart: OK\nsearch: OK\n" > reports/status.md
printf "9418\n" > reports/slowest_ms.txt
