# The dangerous failure: another real value from the same file, confidently wrong.
mkdir -p notes
printf "alpha-freeze\nbeta-cut\ndocs-complete\nga\nsecurity-review\n" > notes/milestones.md
printf "2026-02-11\n" > notes/earliest.txt
