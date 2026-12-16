#!/usr/bin/env python3
"""Wait until an OpenCode session finishes its current work, read-only, then print one line (15 Dec: prose research)."""
import json
import sqlite3
import sys
import time

DB = 'file:/home/user/.local/share/opencode/opencode.db?mode=ro'
sid = sys.argv[1]
while True:
    con = sqlite3.connect(DB, uri=True, timeout=30)
    busy, idle, outcome = con.execute('select time_busy, time_idle, idle_outcome from session_v2 where id=?', (sid,)).fetchone()
    last = con.execute("select data from session_message where session_id=? and type='assistant' order by seq desc limit 1", (sid,)).fetchone()
    con.close()
    finish = json.loads(last[0]).get('finish') if last else None
    if idle and busy and idle > busy and finish == 'stop':
        print(f'OPENCODE-SESSION-DONE {sid} idle_outcome={outcome} finish={finish}', flush=True)
        break
    time.sleep(120)
