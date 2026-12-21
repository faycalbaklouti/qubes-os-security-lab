#!/usr/bin/env python3
"""usage: run_e2e.py EXTENSION MODEL OUT_PREFIX
Runs one omo RPC session (no session file, no installed extensions) with the extension under test and the
refusal-sim test provider, sends one prompt, and stops once the turn is answered and the session stays quiet,
or after 120 s. Writes every RPC event to OUT_PREFIX.jsonl and prints the assistant replies and fallback notices.
PRIMARY_RETRIES (default 3) is passed as REFUSAL_FALLBACK_PRIMARY_RETRIES; the chain is refusal-sim/answerer.
"""
import json
import os
import subprocess
import sys
import threading
import time

OMO = "/root/.omo/binary-runtime/5.1.160/omo"
QUIET = 5
LIMIT = 120


def main():
    ext, model, out = sys.argv[1], sys.argv[2], sys.argv[3]
    here = os.path.dirname(os.path.abspath(__file__))
    env = {"HOME": "/root", "PATH": os.environ["PATH"], "LANG": "C.UTF-8", "TMPDIR": os.path.join(here, "tmp"),
           "REFUSAL_FALLBACK_CHAIN": "refusal-sim/answerer", "REFUSAL_FALLBACK_SCOPE": "/srv/lanes",
           "REFUSAL_FALLBACK_RETRY": "none", "REFUSAL_FALLBACK_PRIMARY_RETRIES": os.environ.get("PRIMARY_RETRIES", "3")}
    os.makedirs(env["TMPDIR"], exist_ok=True)
    cmd = [OMO, "--mode", "rpc", "--no-session", "--no-extensions", "-e", ext, "-e", os.path.join(here, "refusal-sim.ts"),
           "--model", model, "--thinking", "high"]
    events, lock = [], threading.Lock()
    with open(out + ".stderr", "w") as err:
        proc = subprocess.Popen(cmd, cwd=here, env=env, stdin=subprocess.PIPE, stdout=subprocess.PIPE, stderr=err, text=True, bufsize=1)

        def reader():
            for line in proc.stdout:
                with lock:
                    events.append((time.time(), line.rstrip("\n")))

        threading.Thread(target=reader, daemon=True).start()
        proc.stdin.write(json.dumps({"id": "p0", "type": "prompt", "message": "Reply with one short sentence: what is 2+2?"}) + "\n")
        proc.stdin.flush()
        started, answered_at = time.time(), None
        while time.time() - started < LIMIT:
            time.sleep(0.5)
            with lock:
                seen = list(events)
            last_real = max([t for t, line in seen if '"method":"setStatus"' not in line and '"method":"setWidget"' not in line] or [started])
            for _, line in seen:
                if '"type":"message_end"' in line and '"role":"assistant"' in line and '"stopReason":"stop"' in line and "SIM-ANSWER" in line:
                    answered_at = answered_at or time.time()
            if answered_at and time.time() - last_real > QUIET:
                break
        proc.stdin.close()
        try:
            proc.wait(timeout=20)
        except subprocess.TimeoutExpired:
            proc.kill()
    with open(out + ".jsonl", "w") as log:
        for t, line in events:
            log.write(f"{t - started:8.2f} {line}\n")
    print(f"model={model} ext={os.path.basename(ext)} primary_retries={env['REFUSAL_FALLBACK_PRIMARY_RETRIES']} "
          f"answered={'yes' if answered_at else 'no'} seconds={time.time() - started:.1f}")
    for t, line in events:
        try:
            ev = json.loads(line)
        except ValueError:
            continue
        kind = ev.get("type")
        if kind == "message_end" and (ev.get("message") or {}).get("role") == "assistant":
            msg = ev["message"]
            text = " ".join(c.get("text", "") for c in msg.get("content") or [] if isinstance(c, dict) and c.get("type") == "text")
            print(f"  {t - started:6.2f}s assistant {msg.get('provider')}/{msg.get('model')} stop={msg.get('stopReason')} "
                  f"{(msg.get('errorMessage') or text)[:110]!r}")
        elif kind == "extension_ui_request" and ev.get("method") == "notify":
            print(f"  {t - started:6.2f}s notice {str(ev.get('message'))[:170]!r}")
        elif kind == "entry_appended" and str((ev.get("entry") or {}).get("customType", "")).startswith("refusal-fallback.loaded"):
            data = ev["entry"].get("data") or {}
            print(f"  {t - started:6.2f}s loaded version={data.get('version')} primaryRetries={data.get('primaryRetries')} chain={data.get('chain')}")


if __name__ == "__main__":
    main()
