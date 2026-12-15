#!/usr/bin/env python3
"""usage: run_lane_rpc.py LANE MODEL THINKING
Runs the lane as an omo RPC session because print mode exits as soon as the agent waits on a monitor.
"""
import json
import os
import select
import subprocess
import sys
import time

LANE, MODEL, THINK = sys.argv[1], sys.argv[2], sys.argv[3]
LANE_DIR = f"/srv/lanes/{LANE}"
RUNS = "/srv/qubes-lab/runs/completion-20261212"
OMO = "/root/.omo/binary-runtime/5.1.107/omo"
NUDGE_AFTER = int(os.environ.get("LANE_NUDGE_AFTER", "1200"))
MAX_NUDGES = int(os.environ.get("LANE_MAX_NUDGES", "8"))
MAX_HOURS = float(os.environ.get("LANE_MAX_HOURS", "20"))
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
    with open(f"{LANE_DIR}/out.jsonl", "a") as log, open(f"{LANE_DIR}/err.log", "a") as err:
        proc = subprocess.Popen([OMO, "--mode", "rpc", "--model", MODEL, "--thinking", THINK], cwd=LANE_DIR, env=env,
                                stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=err, text=True, bufsize=1)

        def send(obj):
            proc.stdin.write(json.dumps(obj) + "\n")
            proc.stdin.flush()
            log.write(">> " + json.dumps(obj)[:300] + "\n")

        send({"id": "p0", "type": "prompt", "message": prompt})
        started, idle_since, nudges, busy = time.time(), None, 0, True
        reason = "omo exited"
        while True:
            ready, _, _ = select.select([proc.stdout], [], [], 30)
            if ready:
                line = proc.stdout.readline()
                if not line:
                    break
                log.write(line)
                log.flush()
                try:
                    kind = json.loads(line).get("type")
                except ValueError:
                    continue
                if kind == "agent_start":
                    busy, idle_since = True, None
                elif kind == "agent_settled":
                    busy, idle_since = False, time.time()
            if time.time() - started > MAX_HOURS * 3600:
                reason = "max hours"
                break
            if busy or idle_since is None or time.time() - idle_since < 45:
                continue
            status = lane_status()
            if status.startswith(("done", "blocked")):
                reason = f"STATUS {status[:60]}"
                break
            if time.time() - idle_since >= NUDGE_AFTER:
                if nudges >= MAX_NUDGES:
                    reason = "idle without STATUS after all nudges"
                    break
                nudges += 1
                send({"id": f"nudge{nudges}", "type": "prompt", "message": NUDGE})
                idle_since = time.time()
            else:
                time.sleep(15)
        log.write(f"## driver end: {reason}\n")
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
