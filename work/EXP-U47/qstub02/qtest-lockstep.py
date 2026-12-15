#!/usr/bin/env python3
"""Replay a qtest trace against `qemu-system-* -qtest stdio` one command at a time.

Each command is written only after QEMU has answered the previous one, the way libqtest
drives QEMU, so asynchronous device work (block I/O completions, bottom halves) runs
between commands exactly as it does under the fuzzer. Piping the whole file instead lets
QEMU execute every line back to back and can hide bugs that need that work to finish.

usage: qtest-lockstep.py <trace-file> <qemu-binary> [qemu args...]
Exit status: QEMU's own exit status (0 = no crash), or 124 if QEMU stopped answering.
"""
import signal
import subprocess
import sys


def main():
    trace, cmd = sys.argv[1], sys.argv[2:]
    proc = subprocess.Popen(cmd + ["-qtest", "stdio"], stdin=subprocess.PIPE,
                            stdout=subprocess.PIPE, stderr=sys.stderr, text=True, bufsize=1)
    sent = 0
    with open(trace) as f:
        for line in f:
            line = line.strip()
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
