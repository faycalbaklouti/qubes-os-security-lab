#!/usr/bin/env python3
"""F06 harness: does the client's TOFU source-key trigger survive delete-then-reinsert?

Runs the real securedrop-client schema.sql in SQLite, then replays the exact
statements the client uses (upsertSource / deleteSource from
app/src/main/database/index.ts). Arm STOCK uses schema.sql as shipped; arm
PATCHED also applies the migration from patch 06.
"""
import json
import re
import sqlite3
import sys
from pathlib import Path

SRC_CHECKOUT, PATCH = Path(sys.argv[1]), Path(sys.argv[2])
SRC = SRC_CHECKOUT

UPSERT = ("INSERT INTO sources (uuid, data, version) VALUES (?, ?, ?) "
          "ON CONFLICT(uuid) DO UPDATE SET data=excluded.data, version=excluded.version")
DELETE_SOURCE = "DELETE FROM sources WHERE uuid = ?"
DELETE_ITEMS = "DELETE FROM items WHERE source_uuid = ?"


def migration_from_patch(patch_text):
    m = re.search(r"\+\+\+ b/(app/src/main/database/migrations/[^\n]+\.sql)\n@@[^\n]*\n((?:\+[^\n]*\n)+)", patch_text)
    body = "".join(line[1:] + "\n" for line in m.group(2).splitlines())
    up = body.split("-- migrate:down")[0]
    return m.group(1), up


def meta(key, fpr):
    return json.dumps({"uuid": "S1", "journalist_designation": "test source",
                       "public_key": key, "fingerprint": fpr}, sort_keys=True)


def run_arm(label, extra_sql=None):
    db = sqlite3.connect(":memory:")
    db.executescript((SRC / "app/src/main/database/schema.sql").read_text())
    if extra_sql:
        db.executescript(extra_sql)
    print(f"\n=== ARM {label} ===")
    db.execute(UPSERT, ("S1", meta("KEY-ORIGINAL", "FPR-ORIGINAL"), "v1"))
    db.commit()
    print("1. first sync stores KEY-ORIGINAL")
    try:
        db.execute(UPSERT, ("S1", meta("KEY-REPLACED", "FPR-REPLACED"), "v2"))
        db.commit()
        print("2. in-place key change via upsert: ACCEPTED")
    except sqlite3.DatabaseError as e:
        db.rollback()
        print(f"2. in-place key change via upsert: REJECTED ({e})")
    try:
        db.execute(DELETE_ITEMS, ("S1",))
        db.execute(DELETE_SOURCE, ("S1",))
        db.commit()
        print("3. source omitted from server index -> client deletes S1: OK")
        db.execute(UPSERT, ("S1", meta("KEY-REPLACED", "FPR-REPLACED"), "v3"))
        db.commit()
        print("4. next sync re-adds S1 with KEY-REPLACED: ACCEPTED")
    except sqlite3.DatabaseError as e:
        db.rollback()
        print(f"3/4. delete-then-reinsert with new key: REJECTED ({e})")
        db.execute(UPSERT, ("S1", meta("KEY-ORIGINAL", "FPR-ORIGINAL"), "v4"))
        db.commit()
        print("5. re-add of S1 with its original key: ACCEPTED")
    row = db.execute("SELECT json_extract(data,'$.public_key') FROM sources WHERE uuid='S1'").fetchone()
    print(f"RESULT {label}: stored public_key for S1 = {row[0] if row else None}")
    return row[0] if row else None


def main():
    print(f"sqlite {sqlite3.sqlite_version}; schema {SRC / 'app/src/main/database/schema.sql'}")
    stock = run_arm("STOCK")
    path, up = migration_from_patch(PATCH.read_text())
    print(f"\n(patched arm applies {path} from {PATCH.name})")
    patched = run_arm("PATCHED", up)
    ok = stock == "KEY-REPLACED" and patched == "KEY-ORIGINAL"
    print(f"\nVERDICT: stock={stock} patched={patched} -> {'bypass in stock, closed by patch' if ok else 'UNEXPECTED'}")
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
