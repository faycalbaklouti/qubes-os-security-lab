#!/usr/bin/env python3
"""first-round's qtest-lockstep.py with one addition: a trace line "#sleep <seconds>"
pauses before the next command, so that work QEMU defers to its RCU thread
(freeing an unplugged device) can finish before the trace continues.

usage: qtest-lockstep-sleep.py <trace-file> <qemu-binary> [qemu args...]
Exit status: QEMU's own exit status (0 = no crash), or 124 if QEMU stopped answering.
"""
import signal
import subprocess
import sys
import time


def main():
    trace, cmd = sys.argv[1], sys.argv[2:]
    proc = subprocess.Popen(cmd + ["-qtest", "stdio"], stdin=subprocess.PIPE,
                            stdout=subprocess.PIPE, stderr=sys.stderr, text=True, bufsize=1)
    sent = 0
    reply = "OK"
    with open(trace) as f:
        for line in f:
            line = line.strip()
            if line.startswith("#sleep"):
                time.sleep(float(line.split()[1]))
                continue
            if not line:
                continue
            try:
                proc.stdin.write(line + "\n")
                proc.stdin.flush()
            except BrokenPipeError:
                break
            sent += 1
            while True:
                reply = proc.stdout.readline()
                if not reply:
                    break
                sys.stdout.write(reply)
                if reply.startswith(("OK", "FAIL", "ERR")):
                    break
            if not reply:
                break
    print(f"# sent {sent} commands", flush=True)
    if proc.poll() is None:
        proc.send_signal(signal.SIGINT)
        try:
            proc.wait(timeout=30)
        except subprocess.TimeoutExpired:
            proc.kill()
            proc.wait()
            sys.exit(124)
    sys.exit(proc.returncode)


if __name__ == "__main__":
    main()
