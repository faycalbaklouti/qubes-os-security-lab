#!/usr/bin/env python3
"""usage: run_lane_rpc.py LANE MODEL THINKING
Runs the lane as an omo RPC session because print mode exits as soon as the agent waits on a monitor.
A reader thread drains omo's stdout continuously: reading it only between timing checks let the pipe fill,
which made omo's event writer time out and stall woken turns (14 Dec).
"""
import json
import os
import subprocess
import sys
import threading
import time

LANE, MODEL, THINK = sys.argv[1], sys.argv[2], sys.argv[3]
LANE_DIR = f"/srv/lanes/{LANE}"
RUNS = "/srv/qubes-lab/runs/completion-20261212"
OMO = "/root/.omo/binary-runtime/5.1.107/omo"
NUDGE_AFTER = int(os.environ.get("LANE_NUDGE_AFTER", "1800"))
MAX_NUDGES = int(os.environ.get("LANE_MAX_NUDGES", "16"))
MAX_HOURS = float(os.environ.get("LANE_MAX_HOURS", "20"))
# Each route of the availability chain gets 10 retries and every retry ends a turn in an error, so 20 covers both
# routes of the lane's own model and stops a lane before it falls to the next model (Fable lanes would go on writing
# patches on Opus). A stopped lane waits for the Fable gate (ledger/fable_gate.sh) and lane_exit_watch.sh resumes it.
MAX_ERROR_STREAK = int(os.environ.get("LANE_MAX_ERROR_STREAK", "20"))
# A model stream cut mid-reply leaves the session busy with no further events (34 lanes after the bridge died in the
# 14 Dec 23:13 UTC OOM). Status spinners keep firing on their own, so they don't count as activity.
EVENT_STALL = int(os.environ.get("LANE_EVENT_STALL", "3600"))
# An idle session whose omo stopped reading its input answers a nudge with no event at all; without this check the
# driver kept nudging such sessions for 16 x 30 min (two lanes on lanes4, 14-15 Dec).
NUDGE_DEAD = int(os.environ.get("LANE_NUDGE_DEAD", "600"))
UI_NOISE = ("setStatus", "setWidget", "notify")
NUDGE = ("Orchestrator check: your one-line STATUS file is not written yet. If you are waiting on a job, a lab or a "
         "monitor, check its state directly now (a monitor you started may have died), then continue the work until "
         "SUMMARY.md and STATUS are written in your lane dir on aws.")


def lane_status():
    r = subprocess.run(["ssh", "-o", "BatchMode=yes", "-o", "ConnectTimeout=20", "aws", f"head -n 1 {RUNS}/{LANE}/STATUS 2>/dev/null"],
                       capture_output=True, text=True, timeout=60)
    return r.stdout.strip()


def main():
    os.makedirs(f"{LANE_DIR}/tmp", exist_ok=True)
    prompt = open(f"{LANE_DIR}/prompt.md", encoding="utf-8").read()
    env = {**os.environ, "TMPDIR": f"{LANE_DIR}/tmp"}
    lock = threading.Lock()
    state = {"busy": True, "idle_since": None, "eof": False, "errors": 0, "last_event": time.time()}
    with open(f"{LANE_DIR}/out.jsonl", "a") as log, open(f"{LANE_DIR}/err.log", "a") as err:
        proc = subprocess.Popen([OMO, "--mode", "rpc", "--model", MODEL, "--thinking", THINK], cwd=LANE_DIR, env=env,
                                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=err, text=True, encoding="utf-8",
                                errors="replace", bufsize=1)

        def write_log(text):
            with lock:
                log.write(text)
                log.flush()

        def send(obj):
            proc.stdin.write(json.dumps(obj) + "\n")
            proc.stdin.flush()
            write_log(">> " + json.dumps(obj)[:300] + "\n")

        def reader():
            for line in proc.stdout:
                write_log(line)
                try:
                    event = json.loads(line)
                except ValueError:
                    continue
                if not isinstance(event, dict):
                    continue
                kind = event.get("type")
                message = event.get("message") if kind == "message_end" else None
                with lock:
                    if not (kind == "extension_ui_request" and event.get("method") in UI_NOISE):
                        state["last_event"] = time.time()
                    if isinstance(message, dict) and message.get("role") == "assistant":
                        state["errors"] = state["errors"] + 1 if message.get("stopReason") == "error" else 0
                    if kind == "agent_start":
                        state["busy"], state["idle_since"] = True, None
                    elif kind == "agent_settled":
                        state["busy"], state["idle_since"] = False, time.time()
            with lock:
                state["eof"] = True

        threading.Thread(target=reader, daemon=True).start()
        send({"id": "p0", "type": "prompt", "message": prompt})
        started, nudges, nudge_at = time.time(), 0, None
        while True:
            time.sleep(15)
            with lock:
                busy, idle_since, eof, errors = state["busy"], state["idle_since"], state["eof"], state["errors"]
                last_event = state["last_event"]
            if eof or proc.poll() is not None:
                reason = "omo exited"
                break
            if errors >= MAX_ERROR_STREAK:
                reason = f"{errors} assistant turns in a row ended in an error"
                break
            if busy and time.time() - last_event > EVENT_STALL:
                reason = f"busy with no session events for {int((time.time() - last_event) / 60)} min"
                break
            if nudge_at and last_event < nudge_at and time.time() - nudge_at > NUDGE_DEAD:
                reason = f"no session event for {int((time.time() - nudge_at) / 60)} min after a nudge"
                break
            if time.time() - started > MAX_HOURS * 3600:
                reason = "max hours"
                break
            if busy or idle_since is None or time.time() - idle_since < 45:
                continue
            status = lane_status()
            if status.lower().startswith(("done", "blocked")):
                reason = f"STATUS {status[:60]}"
                break
            if time.time() - idle_since >= NUDGE_AFTER:
                if nudges >= MAX_NUDGES:
                    reason = "idle without STATUS after all nudges"
                    break
                nudges += 1
                send({"id": f"nudge{nudges}", "type": "prompt", "message": NUDGE})
                nudge_at = time.time()
                with lock:
                    state["idle_since"] = time.time()
        write_log(f"## driver end: {reason}\n")
        try:
            proc.stdin.close()
            proc.wait(timeout=120)
        except Exception:
            proc.kill()
        stop_leftovers()
        return 0 if reason.startswith("STATUS") else 1


def stop_leftovers():
    keep = {os.getpid(), os.getppid()}
    for pid in filter(str.isdigit, os.listdir("/proc")):
        try:
            if int(pid) not in keep and os.readlink(f"/proc/{pid}/cwd") == LANE_DIR:
                os.kill(int(pid), 15)
        except (OSError, ProcessLookupError):
            pass


if __name__ == "__main__":
    sys.exit(main())
