# The dangerous failure: another real value from the same file, confidently wrong.
mkdir -p notes
printf "E401\nE410\nE500\nE503\n" > notes/codes.md
printf "23\n" > notes/top_count.txt
