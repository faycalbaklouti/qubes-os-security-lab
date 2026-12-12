#!/usr/bin/env python3
"""Background Proton Mail watcher via local hydroxide IMAP bridge."""

import atexit
import email
from email.header import decode_header
import imaplib
import json
import os
import signal
import socket
import subprocess
import sys
import time

HYDROXIDE_BIN = "/home/user/.local/bin/hydroxide"
BRIDGE_PASS_FILE = "/home/user/.config/hydroxide/bridge.pass"
MAIL_USER = "uugzozefng@proton.me"
IMAP_HOST = "127.0.0.1"
IMAP_PORT = 1143
STATE_FILE = "/home/user/sec/mail_state.json"
POLL_SECONDS = 60
MAILBOXES = ("INBOX", "Spam")
IGNORED_SENDERS = ("no-reply@notify.proton.me",)

_hydro_proc = None


def _cleanup():
    global _hydro_proc
    if _hydro_proc is not None and _hydro_proc.poll() is None:
        _hydro_proc.terminate()
        try:
            _hydro_proc.wait(timeout=5)
        except subprocess.TimeoutExpired:
            _hydro_proc.kill()
    _hydro_proc = None


atexit.register(_cleanup)
signal.signal(signal.SIGTERM, lambda *_: sys.exit(0))


def _port_open():
    try:
        with socket.create_connection((IMAP_HOST, IMAP_PORT), timeout=1):
            return True
    except OSError:
        return False


def ensure_hydroxide():
    global _hydro_proc
    if _port_open():
        return
    if _hydro_proc is not None and _hydro_proc.poll() is not None:
        _hydro_proc = None
    if _hydro_proc is None:
        _hydro_proc = subprocess.Popen(
            [
                HYDROXIDE_BIN,
                "-imap-host",
                IMAP_HOST,
                "-imap-port",
                str(IMAP_PORT),
                "imap",
            ],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    for _ in range(30):
        if _port_open():
            return
        if _hydro_proc.poll() is not None:
            raise RuntimeError(f"hydroxide exited with code {_hydro_proc.returncode}")
        time.sleep(0.25)
    raise RuntimeError("timed out waiting for hydroxide IMAP port")


def decode_hdr(val):
    if not val:
        return ""
    parts = []
    for chunk, enc in decode_header(val):
        if isinstance(chunk, bytes):
            parts.append(chunk.decode(enc or "utf-8", errors="replace"))
        else:
            parts.append(chunk)
    return " ".join("".join(parts).split())


def extract_snippet(raw_bytes, limit=600):
    msg = email.message_from_bytes(raw_bytes)
    text = ""
    if msg.is_multipart():
        for part in msg.walk():
            if part.get_content_type() == "text/plain" and not part.get_filename():
                payload = part.get_payload(decode=True) or b""
                text = payload.decode(part.get_content_charset() or "utf-8", errors="replace")
                break
    else:
        payload = msg.get_payload(decode=True) or b""
        text = payload.decode(msg.get_content_charset() or "utf-8", errors="replace")
    text = text.replace("\r\n", "\n").strip()
    return text[:limit]


def fetch_mail_state(bridge_pass):
    ensure_hydroxide()
    m = imaplib.IMAP4(IMAP_HOST, IMAP_PORT, timeout=30)
    try:
        typ, _ = m.login(MAIL_USER, bridge_pass)
        if typ != "OK":
            raise RuntimeError(f"IMAP login failed: {typ}")
        snap = {}
        for box in MAILBOXES:
            typ, _ = m.select(f'"{box}"', readonly=True)
            if typ != "OK":
                snap[box] = []
                continue
            typ, data = m.uid("search", None, "ALL")
            uids = [u.decode("ascii") for u in (data[0] or b"").split()] if typ == "OK" else []
            snap[box] = uids
        return snap
    finally:
        try:
            m.logout()
        except Exception:
            pass


def fetch_details(bridge_pass, new_items):
    ensure_hydroxide()
    m = imaplib.IMAP4(IMAP_HOST, IMAP_PORT, timeout=30)
    results = []
    try:
        m.login(MAIL_USER, bridge_pass)
        for box, uids in new_items.items():
            if not uids:
                continue
            m.select(f'"{box}"', readonly=True)
            for uid in uids:
                typ, data = m.uid("fetch", uid.encode("ascii"), "(BODY.PEEK[])")
                if typ != "OK" or not data or not data[0] or len(data[0]) < 2:
                    continue
                raw = data[0][1]
                msg = email.message_from_bytes(raw)
                frm = decode_hdr(msg.get("From"))
                subj = decode_hdr(msg.get("Subject"))
                date = decode_hdr(msg.get("Date"))
                if any(ig in frm.lower() for ig in IGNORED_SENDERS):
                    continue
                snippet = extract_snippet(raw)
                results.append(
                    {
                        "box": box,
                        "uid": uid,
                        "from": frm,
                        "date": date,
                        "subject": subj,
                        "snippet": snippet,
                    }
                )
        return results
    finally:
        try:
            m.logout()
        except Exception:
            pass


def save_state(state):
    tmp = STATE_FILE + ".tmp"
    fd = os.open(tmp, os.O_WRONLY | os.O_CREAT | os.O_TRUNC, 0o600)
    with os.fdopen(fd, "w", encoding="utf-8") as f:
        json.dump(state, f, indent=2)
    os.replace(tmp, STATE_FILE)


def main():
    bridge_pass = open(BRIDGE_PASS_FILE, encoding="utf-8").read().strip()
    if os.path.exists(STATE_FILE):
        old = json.load(open(STATE_FILE, encoding="utf-8"))
    else:
        old = fetch_mail_state(bridge_pass)
        save_state(old)

    while True:
        try:
            cur = fetch_mail_state(bridge_pass)
            new_items = {}
            for box in MAILBOXES:
                prev_set = set(old.get(box, []))
                added = [u for u in cur.get(box, []) if u not in prev_set]
                if added:
                    new_items[box] = added
            if new_items:
                details = fetch_details(bridge_pass, new_items)
                save_state(cur)
                old = cur
                if details:
                    print("MAIL_WATCHER_TRIGGERED")
                    for d in details:
                        print(f" - [{d['box']} uid={d['uid']}] From: {d['from']} | Date: {d['date']}")
                        print(f"   Subject: {d['subject']}")
                        print(f"   Preview: {d['snippet']!r}")
                    sys.stdout.flush()
                    return 0
        except Exception as exc:
            print(f"[mail-watcher warn] {exc}", file=sys.stderr, flush=True)
        time.sleep(POLL_SECONDS)


if __name__ == "__main__":
    raise SystemExit(main())
