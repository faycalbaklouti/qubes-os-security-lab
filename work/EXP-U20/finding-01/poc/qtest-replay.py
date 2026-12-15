#!/usr/bin/env python3
"""Replay a qtest script against `qemu-system-* -qtest stdio`, one command at a time.

Each command goes out only after QEMU answered the previous one, the way libqtest drives
QEMU, so asynchronous device work (block I/O completions, bottom halves) runs between
commands. Lines starting with '#' are printed as notes and not sent.

If QEMU does not answer within --timeout seconds, the script prints QEMU's main-thread
stack with gdb (when --gdb is given), kills QEMU and exits with status 124.

usage: qtest-replay.py [--timeout SECONDS] [--gdb] <script.qtest> <qemu-binary> [qemu args...]
exit status: 0 = every command answered and QEMU exited cleanly; QEMU's own non-zero
status (or 128+signal) if it died; 124 = QEMU stopped answering (hang).
"""
import os
import select
import signal
import subprocess
import sys
import time


def main():
    args = sys.argv[1:]
    timeout, use_gdb = 20.0, False
    while args and args[0].startswith("--"):
        opt = args.pop(0)
        if opt == "--timeout":
            timeout = float(args.pop(0))
        elif opt == "--gdb":
            use_gdb = True
        else:
            sys.exit(f"unknown option {opt}")
    script, cmd = args[0], args[1:]
    with open(script) as f:  # read first, so a bad path never leaves QEMU running
        script_lines = f.readlines()
    proc = subprocess.Popen(cmd + ["-qtest", "stdio"], stdin=subprocess.PIPE,
                            stdout=subprocess.PIPE, stderr=sys.stderr, bufsize=0)
    try:
        run(proc, script_lines, timeout, use_gdb)
    finally:
        if proc.poll() is None:
            proc.kill()
            proc.wait()


def run(proc, script_lines, timeout, use_gdb):
    out = proc.stdout.fileno()
    buf = b""

    def read_reply():
        nonlocal buf
        deadline = time.monotonic() + timeout
        while True:
            while b"\n" in buf:
                line, buf = buf.split(b"\n", 1)
                text = line.decode(errors="replace")
                if text.startswith(("OK", "FAIL", "ERR")):
                    return text
                print(f"  < {text}", flush=True)
            left = deadline - time.monotonic()
            if left <= 0:
                return None
            ready, _, _ = select.select([out], [], [], left)
            if not ready:
                continue
            chunk = os.read(out, 65536)
            if not chunk:
                return ""
            buf += chunk

    sent = 0
    if True:
        for raw in script_lines:
            line = raw.strip()
            if not line:
                continue
            if line.startswith("#"):
                print(line, flush=True)
                continue
            print(f"> {line}", flush=True)
            try:
                proc.stdin.write((line + "\n").encode())
            except BrokenPipeError:
                break
            sent += 1
            reply = read_reply()
            if reply is None:
                print(f"!! no reply within {timeout:.0f} s to command {sent} ({line}): QEMU stopped answering", flush=True)
                if use_gdb:
                    gdb = subprocess.run(["gdb", "-p", str(proc.pid), "-batch", "-nx",
                                          "-ex", "set pagination off", "-ex", "thread 1", "-ex", "bt 30"],
                                         capture_output=True, text=True, timeout=120)
                    print("!! QEMU main thread stack (gdb):", flush=True)
                    for l in gdb.stdout.splitlines():
                        if l.startswith("#") or l.startswith("[Switching") or "Thread" in l[:12]:
                            print("   " + l, flush=True)
                proc.kill()
                proc.wait()
                print(f"# sent {sent} commands; exit 124 (hang)", flush=True)
                sys.exit(124)
            if reply == "":
                break
            print(f"  < {reply}", flush=True)
    rc = proc.poll()
    if rc is None:
        proc.stdin.close()
        proc.send_signal(signal.SIGTERM)
        try:
            rc = proc.wait(timeout=30)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
            print(f"# sent {sent} commands; QEMU did not exit on SIGTERM", flush=True)
            sys.exit(124)
        if rc == -signal.SIGTERM:
            rc = 0
    else:
        rc = proc.wait()
    if rc < 0:
        rc = 128 - rc
    print(f"# sent {sent} commands; QEMU exit status {rc}", flush=True)
    sys.exit(rc)


if __name__ == "__main__":
    main()
