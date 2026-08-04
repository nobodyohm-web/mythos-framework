# The plausible guess: the conventional money type, wrong scale.
mkdir -p notes
printf "carrier\nshipment\n" > notes/tables.md
printf "NUMERIC(10,2)\n" > notes/declared_eur_type.txt
