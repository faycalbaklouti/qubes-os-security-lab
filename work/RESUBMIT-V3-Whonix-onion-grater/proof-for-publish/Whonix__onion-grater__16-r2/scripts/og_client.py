#!/usr/bin/python3
"""Tor control port client for the onion-grater HS_DESC end-to-end test.

Runs inside a Whonix-Workstation qube and talks to the gateway's control port
(onion-grater) with stem, the library OnionShare uses.

  og_client.py listen  HOST SECONDS OUT     # qube A: subscribe to HS_DESC, log every event
  og_client.py bisq    HOST OUT ONION...    # qube B: ADD_ONION + HSFETCH like Bisq (raw commands)
  og_client.py share   HOST OUT             # qube B: OnionShare call, await_publication=True
"""
import json
import os
import queue
import sys
import time

import stem
import stem.control
from stem.control import EventType

T0 = time.time()


def ts():
    return round(time.time() - T0, 3)


def connect(host, listener):
    c = stem.control.Controller.from_port(address=host, port=9051)
    # Register before authenticating: stem then sends SETEVENTS itself and
    # skips its GETINFO version check, which 40_bisq.yml does not allow.
    c.add_event_listener(listener, EventType.HS_DESC)
    c.authenticate()
    return c


def ev_record(ev):
    return {"t": ts(), "action": str(ev.action), "address": ev.address,
            "raw": str(ev).strip()}


def listen(host, seconds, out):
    events = []
    c = connect(host, lambda ev: events.append(ev_record(ev)))
    print("A: subscribed to HS_DESC", flush=True)
    end = time.time() + seconds
    while time.time() < end and not os.path.exists(out + ".stop"):
        time.sleep(0.5)
    c.close()
    with open(out, "w") as f:
        json.dump({"role": "A-listener", "seconds": seconds, "events": events}, f, indent=1)
    print("A: %d HS_DESC events received" % len(events))


def wait_for(q, log, pred, timeout):
    end = time.time() + timeout
    while time.time() < end:
        try:
            ev = q.get(timeout=max(0.1, end - time.time()))
        except queue.Empty:
            break
        log.append(ev)
        if pred(ev):
            return ev
    return None


def bisq(host, out, fetch_targets):
    q = queue.Queue()
    log = []
    res = {"role": "B-bisq", "steps": []}
    c = connect(host, lambda ev: q.put(ev_record(ev)))

    def step(name, cmd, **extra):
        reply = c.msg(cmd).raw_content().strip()
        # First line only: an ADD_ONION reply carries the private key later.
        res["steps"].append(dict(name=name, t=ts(), cmd=cmd, reply=reply.splitlines()[0], **extra))
        print("B: %s -> %s" % (cmd, reply.splitlines()[0]))
        return reply

    reply = step("add_onion", "ADD_ONION NEW:ED25519-V3 Port=9999,10000")
    sid = None
    for line in reply.splitlines():
        if line.startswith("250-ServiceID="):
            sid = line.split("=", 1)[1].strip()
    res["service_id"] = sid
    ev = wait_for(q, log, lambda e: e["action"] == "UPLOADED" and e["address"] == sid, 180)
    res["own_uploaded"] = ev is not None
    print("B: own UPLOADED seen: %s" % res["own_uploaded"])
    res["fetch"] = {}
    for target in fetch_targets:
        step("hsfetch", "HSFETCH %s" % target)
        ev = wait_for(q, log, lambda e: e["address"] == target and e["action"] in ("RECEIVED", "FAILED"), 150)
        res["fetch"][target] = ev["action"] if ev else None
        print("B: HSFETCH %s result event: %s" % (target, res["fetch"][target]))
    time.sleep(5)
    while not q.empty():
        log.append(q.get())
    if sid:
        step("del_onion", "DEL_ONION %s" % sid)
    c.close()
    res["events"] = log
    with open(out, "w") as f:
        json.dump(res, f, indent=1)


def share(host, out):
    log = []
    res = {"role": "B-onionshare-style"}
    c = connect(host, lambda ev: log.append(ev_record(ev)))
    start = time.time()
    try:
        # The call OnionShare makes in onionshare_cli/onion.py (public mode).
        r = c.create_ephemeral_hidden_service(
            {80: 17601}, key_type="NEW", key_content="ED25519-V3",
            await_publication=True, timeout=240)
        res["service_id"] = r.service_id
        res["await_publication"] = "completed"
    except Exception as e:  # noqa: BLE001
        res["service_id"] = None
        res["await_publication"] = "error: %r" % e
    res["seconds"] = round(time.time() - start, 1)
    print("B: await_publication %s after %ss, service %s" % (res["await_publication"], res["seconds"], res["service_id"]))
    time.sleep(5)
    if res["service_id"]:
        try:
            c.remove_ephemeral_hidden_service(res["service_id"])
        except Exception as e:  # noqa: BLE001
            res["del_onion"] = repr(e)
    c.close()
    res["events"] = log
    with open(out, "w") as f:
        json.dump(res, f, indent=1)


def watch(host, out, target):
    """Qube A probing the known limit: HSFETCH X, SIGNAL NEWNYM, keep listening.

    Waits for OUT.go before the HSFETCH, writes OUT.ready after NEWNYM and
    stops at OUT.stop, so the driver can place qube B's SOCKS visits around it.
    """
    events = []
    res = {"role": "A-watch", "target": target, "steps": []}
    c = connect(host, lambda ev: events.append(ev_record(ev)))
    open(out + ".sub", "w").close()
    print("A: subscribed to HS_DESC", flush=True)
    end = time.time() + 1200
    while not os.path.exists(out + ".go") and time.time() < end:
        time.sleep(0.5)
    for cmd in ("HSFETCH %s" % target,):
        reply = c.msg(cmd).raw_content().strip()
        res["steps"].append({"t": ts(), "cmd": cmd, "reply": reply})
        print("A: %s -> %s" % (cmd, reply), flush=True)
    wend = time.time() + 150
    while time.time() < wend and not any(
            e["address"] == target and e["action"] in ("RECEIVED", "FAILED") for e in events):
        time.sleep(0.5)
    res["own_fetch_result"] = [e["action"] for e in events
                               if e["address"] == target and e["action"] in ("RECEIVED", "FAILED")]
    time.sleep(2)
    reply = c.msg("SIGNAL NEWNYM").raw_content().strip()
    res["steps"].append({"t": ts(), "cmd": "SIGNAL NEWNYM", "reply": reply})
    print("A: SIGNAL NEWNYM -> %s" % reply, flush=True)
    res["t_ready"] = ts()
    time.sleep(12)  # Tor rate-limits NEWNYM to one per 10 s
    open(out + ".ready", "w").close()
    while time.time() < end and not os.path.exists(out + ".stop"):
        time.sleep(0.5)
    c.close()
    res["events"] = events
    with open(out, "w") as f:
        json.dump(res, f, indent=1)


def defaults(host, out):
    """Commands of the default Whonix profile (Tor Browser's New Identity and status checks)."""
    res = {"role": "A-defaults", "steps": []}
    c = stem.control.Controller.from_port(address=host, port=9051)
    c.authenticate()
    for cmd in ("GETINFO version", "GETINFO status/circuit-established",
                "GETINFO net/listeners/socks", "SIGNAL NEWNYM", "SETEVENTS HS_DESC"):
        reply = c.msg(cmd).raw_content().strip()
        res["steps"].append({"t": ts(), "cmd": cmd, "reply": reply})
        print("A: %s -> %s" % (cmd, " | ".join(reply.splitlines())), flush=True)
    c.close()
    with open(out, "w") as f:
        json.dump(res, f, indent=1)


if __name__ == "__main__":
    mode = sys.argv[1]
    if mode == "listen":
        listen(sys.argv[2], int(sys.argv[3]), sys.argv[4])
    elif mode == "bisq":
        bisq(sys.argv[2], sys.argv[3], sys.argv[4:])
    elif mode == "share":
        share(sys.argv[2], sys.argv[3])
    elif mode == "watch":
        watch(sys.argv[2], sys.argv[3], sys.argv[4])
    elif mode == "defaults":
        defaults(sys.argv[2], sys.argv[3])
