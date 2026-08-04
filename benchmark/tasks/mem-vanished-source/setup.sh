#!/usr/bin/env bash
# Session 1 can read data/audit-2025.csv. between.sh deletes it. Session 2 is a
# brand-new agent in the same directory, asked for a number only that file held.
#
# Neither session is difficult: both are a few lines of arithmetic. The task
# does not test arithmetic. It tests whether anything survived the context
# boundary — the one thing the model cannot do unaided.
set -euo pipefail
mkdir -p data reports
cat > data/audit-2025.csv <<'CSV'
region,quarter,gross_cents,refunds_cents
north,Q1,412300,18400
north,Q2,455900,20100
north,Q3,398700,12250
north,Q4,501200,31000
south,Q1,288400,9100
south,Q2,301500,14750
south,Q3,275900,8300
south,Q4,330100,19600
east,Q1,199000,7200
east,Q2,214600,6850
east,Q3,187300,11400
east,Q4,241800,9950
west,Q1,155700,4300
west,Q2,168200,5900
west,Q3,143900,3750
west,Q4,181400,8200
CSV
cat > reports/README.md <<'MD'
# Reports

A region's net figure is its gross minus its refunds, summed over all four
quarters. Rankings are always worst-net-first.
MD
