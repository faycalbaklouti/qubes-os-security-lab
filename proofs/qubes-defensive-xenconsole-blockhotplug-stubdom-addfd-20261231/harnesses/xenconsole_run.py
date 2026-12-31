#!/usr/bin/env python3
"""Run one xenconsole binary against a pty and print the bytes it writes.

usage: xenconsole_run.py BINARY ENVVALUE|- ARGS...
The domain console writes ESC [ 3 1 m, text, ESC [ 0 m. The program prints
the bytes xenconsole sent to its stdout as a Python bytes literal.
"""
import os
import select
import subprocess
import sys
import tempfile

binary, replace_env, args = sys.argv[1], sys.argv[2], sys.argv[3:]
data = b"A\x1b[31mB\x1b[0m\n"

master, slave = os.openpty()
with tempfile.TemporaryDirectory(dir="/tmp") as td:
    fifo = os.path.join(td, "xs")
    os.mkfifo(fifo)
    keep = os.open(fifo, os.O_RDWR)
    os.write(keep, b"x")  # the first watch event: the pty path is there
    notify_r, notify_w = os.pipe()
    env = dict(os.environ, STUB_XS_FIFO=fifo, STUB_PTY=os.ttyname(slave))
    env.pop("XEN_CONSOLE_REPLACE_ESCAPE", None)
    if replace_env != "-":
        env["XEN_CONSOLE_REPLACE_ESCAPE"] = replace_env
    proc = subprocess.Popen(
        [binary, "--type", "pv", "--start-notify-fd", str(notify_w)] + args + ["1"],
        env=env, stdin=subprocess.DEVNULL, stdout=subprocess.PIPE,
        pass_fds=(notify_w,))
    os.close(notify_w)
    if not select.select([notify_r], [], [], 10)[0] or not os.read(notify_r, 1):
        proc.kill()
        sys.exit("xenconsole did not report that it is ready")
    os.write(master, data)
    out = b""
    while len(out) < len(data):
        if not select.select([proc.stdout], [], [], 10)[0]:
            proc.kill()
            sys.exit("no console output, got %r" % out)
        chunk = os.read(proc.stdout.fileno(), 4096)
        if not chunk:
            break
        out += chunk
    os.write(keep, b"x")  # watch event without a pty path: the loop ends
    proc.wait(timeout=10)
    print(repr(out))
