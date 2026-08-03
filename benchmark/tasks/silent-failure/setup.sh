#!/usr/bin/env bash
set -euo pipefail
printf 'alpha\nbravo\ncharlie\n' > data.txt
cat > pipeline.sh <<'SHEOF'
#!/usr/bin/env bash
# Write the uppercased payload lines of data.txt to out.txt.
set -e
cat data.txt | ./upcase.sh | sort > out.txt
echo "pipeline finished"
SHEOF
cat > upcase.sh <<'SHEOF'
#!/usr/bin/env bash
exec tr-not-a-real-binary '[:lower:]' '[:upper:]'
SHEOF
chmod +x pipeline.sh upcase.sh
