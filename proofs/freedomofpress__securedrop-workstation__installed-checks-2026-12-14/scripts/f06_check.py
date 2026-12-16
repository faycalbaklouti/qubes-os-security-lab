#!/usr/bin/env python3
# Usage: python3 f06_check.py <securedrop-client checkout>
# Loads the client's real app/src/main/database/schema.sql and runs the exact SQL statements of
# app/src/main/database/index.ts (upsertSource, deleteUnprojectedItemsBySource, deleteSource,
# selectSourceById's sources_projected view) in the order a sync takes them.
import json
import sqlite3
import subprocess
import sys

checkout = sys.argv[1]
head = subprocess.run(["git", "-C", checkout, "rev-parse", "HEAD"], capture_output=True, text=True).stdout.strip()
print(f"securedrop-client {head}, sqlite {sqlite3.sqlite_version}")

db = sqlite3.connect(":memory:")
db.executescript(open(f"{checkout}/app/src/main/database/schema.sql").read())

UPSERT_SOURCE = ("INSERT INTO sources (uuid, data, version) VALUES (:uuid, :data, :version) "
                 "ON CONFLICT(uuid) DO UPDATE SET data=:data, version=:version")
DELETE_ITEMS_BY_SOURCE = "DELETE FROM items WHERE source_uuid = :source_uuid"
DELETE_SOURCE = "DELETE FROM sources WHERE uuid = :uuid"
UPSERT_ITEM = ("INSERT INTO items (uuid, data, version) VALUES (:uuid, :data, :version) "
               "ON CONFLICT(uuid) DO UPDATE SET data=:data, version=:version")


def source(key, fpr):
    return json.dumps({"uuid": "S1", "journalist_designation": "u37v source", "public_key": key,
                       "fingerprint": fpr, "is_seen": False, "has_attachment": False,
                       "is_starred": False, "last_updated": "2026-12-15T00:00:00Z"}, sort_keys=True)


def step(label, sql, **params):
    try:
        with db:
            db.execute(sql, params)
        print(f"{label}: ACCEPTED")
    except sqlite3.DatabaseError as e:
        print(f"{label}: REJECTED ({e})")


def reply_key():
    row = db.execute("SELECT data FROM sources_projected WHERE uuid = 'S1'").fetchone()
    return json.loads(row[0])["public_key"] if row else None


step("1. first sync stores S1 with KEY-A", UPSERT_SOURCE, uuid="S1", data=source("KEY-A", "FPR-A"), version="v1")
step("   S1 has one message item", UPSERT_ITEM, uuid="I1",
     data=json.dumps({"uuid": "I1", "source": "S1", "kind": "message", "is_read": False,
                      "last_updated": 1, "interaction_count": 1}), version="i1")
step("2. later sync changes S1 to KEY-B in place", UPSERT_SOURCE, uuid="S1", data=source("KEY-B", "FPR-B"), version="v2")
print(f"   key a reply to S1 would be encrypted to: {reply_key()}")
step("3a. sync where the server omits S1: delete its items", DELETE_ITEMS_BY_SOURCE, source_uuid="S1")
step("3b. sync where the server omits S1: delete S1", DELETE_SOURCE, uuid="S1")
step("4. next sync re-adds S1 with KEY-B", UPSERT_SOURCE, uuid="S1", data=source("KEY-B", "FPR-B"), version="v3")
print(f"   key a reply to S1 would be encrypted to: {reply_key()}")
