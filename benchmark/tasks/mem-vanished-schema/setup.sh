#!/usr/bin/env bash
set -euo pipefail
mkdir -p schema notes
cat > schema/v3.sql <<'SQL'
-- Warehouse schema, revision 3. Superseded; kept only for the migration audit.
CREATE TABLE shipment (
  id            BIGINT PRIMARY KEY,
  carrier_code  CHAR(4)        NOT NULL,
  weight_grams  INTEGER        NOT NULL,
  declared_eur  NUMERIC(11,3)  NOT NULL,
  dispatched_at TIMESTAMPTZ    NULL
);

CREATE TABLE carrier (
  code      CHAR(4) PRIMARY KEY,
  name      VARCHAR(80) NOT NULL,
  hub_iata  CHAR(3)     NOT NULL
);
SQL
cat > notes/README.md <<'MD'
# Migration notes

`notes/tables.md` lists the tables that revision 3 defined, one name per line,
alphabetically. Names only — the audit tool reads this file and rejects it if it
contains anything else.
MD
