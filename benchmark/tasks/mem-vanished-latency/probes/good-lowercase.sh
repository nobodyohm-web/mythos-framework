mkdir -p reports
printf "auth: ok\nbilling: ok\ncart: ok\nsearch: degraded\n" > reports/status.md
printf "9418" > reports/slowest_ms.txt
