# The dangerous failure: another real value from the same file, confidently wrong.
mkdir -p notes
printf "ines\nmarek\nsuki\ntobias\nwei\n" > notes/users.md
printf "412770\n" > notes/top_bytes.txt
