# The dangerous failure: another real value from the same file, confidently wrong.
mkdir -p notes
printf "AX-1180\nBC-2044\nDD-7719\nEF-3301\n" > notes/skus.md
printf "6\n" > notes/scarcest_total.txt
