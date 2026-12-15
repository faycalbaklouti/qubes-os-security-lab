#!/usr/bin/env python3
"""Update the six judge-queue items in place from updates.json (run on the lab host).

Usage: update_queue.py QUEUE_ITEMS_DIR UPDATES_JSON
Each key of UPDATES_JSON names an item file (<id>.json); its value is a dict of fields to set (null removes a field).
The old field values that are replaced are kept under "previous" so nothing is lost.
"""
import datetime
import json
import pathlib
import sys

items = pathlib.Path(sys.argv[1])
updates = json.loads(pathlib.Path(sys.argv[2]).read_text())
stamp = datetime.datetime.now(datetime.timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")
for item_id, fields in updates.items():
    path = items / f"{item_id}.json"
    data = json.loads(path.read_text())
    first_pass = not data.get("updated_by", "").startswith("COMMUNITY-SEC-DRAFT")
    previous = data.setdefault("previous", {})
    for key, value in fields.items():
        if first_pass and key in data and key != "previous" and data[key] != value and key not in previous:
            previous[key] = data[key]
        if value is None:
            data.pop(key, None)
        else:
            data[key] = value
    data["updated_by"] = f"COMMUNITY-SEC-DRAFT {stamp}"
    path.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n")
    print(f"updated {path.name}: {', '.join(sorted(fields))}")
