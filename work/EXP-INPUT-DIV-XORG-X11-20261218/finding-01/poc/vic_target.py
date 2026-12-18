#!/usr/bin/env python3
import json, os, time
from Xlib import X, display

LOG_FILE = "/tmp/vic_events.jsonl"
STOP_FILE = "/tmp/vic_stop"

def log(rec):
    rec["ts"] = round(time.time(), 4)
    with open(LOG_FILE, "a") as f:
        f.write(json.dumps(rec) + "\n")

def main():
    if os.path.exists(LOG_FILE): os.remove(LOG_FILE)
    if os.path.exists(STOP_FILE): os.remove(STOP_FILE)
    d = display.Display(":0")
    root = d.screen().root
    win = root.create_window(
        450, 120, 320, 220, 0,
        d.screen().root_depth, X.InputOutput, X.CopyFromParent,
        background_pixel=d.screen().white_pixel,
        event_mask=(X.FocusChangeMask | X.KeyPressMask | X.KeyReleaseMask | X.EnterWindowMask | X.LeaveWindowMask),
    )
    win.set_wm_name("vic-target")
    win.map()
    d.sync()
    log({"ev": "ready", "win": hex(win.id)})
    t0 = time.time()
    while time.time() - t0 < 120 and not os.path.exists(STOP_FILE):
        while d.pending_events():
            e = d.next_event()
            rec = {"ev": "xevent", "type": e.type}
            if hasattr(e, "detail"): rec["detail"] = e.detail
            if hasattr(e, "mode"): rec["mode"] = e.mode
            log(rec)
        time.sleep(0.02)
    log({"ev": "quit"})

if __name__ == "__main__":
    main()

