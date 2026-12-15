#!/usr/bin/env python3
"""EXP-U47 test tool: qtest driver like qtest-lockstep-sleep.py, plus "#batch" / "#end"
markers. Lines between them go to QEMU in one write, so QEMU handles them
before its main loop runs any bottom half, the way a guest's back-to-back
port writes arrive while QEMU is busy.
usage: qtest-batch.py <trace> <qemu> [args...]; exit status is QEMU's, 124 on hang."""
import signal, subprocess, sys

def main():
    trace, cmd = sys.argv[1], sys.argv[2:]
    p = subprocess.Popen(cmd + ["-qtest", "stdio"], stdin=subprocess.PIPE,
                         stdout=subprocess.PIPE, stderr=sys.stderr, text=True, bufsize=1)
    groups, cur = [], None
    for line in open(trace):
        line = line.strip()
        if line == "#batch":
            cur = []
            continue
        if line == "#end":
            groups.append(cur); cur = None
            continue
        if not line or line.startswith("#"):
            continue
        (cur.append(line) if cur is not None else groups.append([line]))
    sent = 0
    for g in groups:
        try:
            p.stdin.write("".join(l + "\n" for l in g)); p.stdin.flush()
        except BrokenPipeError:
            break
        for l in g:
            sys.stdout.write("> " + l + "\n")
        got = 0
        while got < len(g):
            r = p.stdout.readline()
            if not r:
                break
            sys.stdout.write("  < " + r)
            if r.startswith(("OK", "FAIL", "ERR")):
                got += 1
        sent += got
        if got < len(g):
            break
    print(f"# answered {sent} commands", flush=True)
    if p.poll() is None:
        p.send_signal(signal.SIGINT)
        try:
            p.wait(timeout=30)
        except subprocess.TimeoutExpired:
            p.kill(); p.wait(); sys.exit(124)
    sys.exit(p.returncode)

main()
