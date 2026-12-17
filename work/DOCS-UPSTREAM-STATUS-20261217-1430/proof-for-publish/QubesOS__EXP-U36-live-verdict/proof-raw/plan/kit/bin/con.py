#!/usr/bin/python3
import os
import pty
import select
import signal
import sys
import time


def main():
    if len(sys.argv) != 4:
        sys.exit("usage: con.py QUBE SECONDS OUTFILE")
    qube, seconds, outfile = sys.argv[1], float(sys.argv[2]), sys.argv[3]
    pid, fd = pty.fork()
    if pid == 0:
        os.execvp("xl", ["xl", "console", qube])
    captured = bytearray()

    def read_for(duration):
        end = time.time() + duration
        while time.time() < end:
            ready, _, _ = select.select([fd], [], [], 0.5)
            if not ready:
                continue
            try:
                data = os.read(fd, 4096)
            except OSError:
                return False
            if not data:
                return False
            captured.extend(data)
        return True

    def wait_for(token, duration):
        end = time.time() + duration
        while time.time() < end:
            if token in captured:
                return True
            if not read_for(0.5):
                break
        return token in captured

    os.write(fd, b"\r")
    if wait_for(b"login:", 30):
        os.write(fd, b"root\r")
        wait_for(b"# ", 30)
    os.write(fd, b"who\r")
    read_for(seconds)
    os.write(fd, b"exit\r")
    read_for(3)
    os.kill(pid, signal.SIGTERM)
    os.waitpid(pid, 0)
    with open(outfile, "wb") as out:
        out.write(captured)
    print(f"CONSOLE {qube}: saved {len(captured)} bytes to {outfile}")


if __name__ == "__main__":
    main()
