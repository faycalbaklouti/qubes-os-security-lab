#!/usr/bin/env python3
"""Run wake_meminfo_writer() of qrexec-agent with different process IDs.

Usage: meminfo_writer_pid.py TREE

TREE holds qubes-core-qrexec. The function is cut out of the real agent/qrexec-agent.c
and built with -Wall -Wextra -Werror and the address and undefined behaviour
sanitizers. The pid file is a scratch file and kill() is replaced by a function
that prints the process ID it gets. Exit code 1 means at least one process ID was
handled differently than expected, 0 means all matched.
"""
import os
import re
import subprocess
import sys
import tempfile

tree = os.path.abspath(sys.argv[1])
with open(os.path.join(tree, "qubes-core-qrexec/agent/qrexec-agent.c")) as src:
    text = src.read()
func = re.search(r"^static void wake_meminfo_writer\(void\)\n\{.*?^\}\n", text,
                 re.S | re.M).group(0)

HARNESS = r"""
#include <stdio.h>
#include <signal.h>
#include <stdlib.h>
#include <unistd.h>

#define MEMINFO_WRITER_PIDFILE "@PIDFILE@"
#define kill fake_kill
static int fake_kill(pid_t pid, int sig)
{
    printf("kill(%d, %d)\n", (int)pid, sig);
    return 0;
}
static int meminfo_write_started = 0;

@FUNC@

int main(void)
{
    wake_meminfo_writer();
    wake_meminfo_writer();
    return 0;
}
"""

CASES = [
    ("a small process ID", "300\n", ["kill(300, 10)"]),
    ("a process ID just above 65535", "65536\n", ["kill(65536, 10)"]),
    ("the highest process ID Linux gives out", "4194303\n",
     ["kill(4194303, 10)"]),
    ("process ID 1", "1\n", []),
    ("process ID 0", "0\n", []),
    ("a negative process ID", "-7\n", []),
    ("an empty file", "", []),
]

status = 0
with tempfile.TemporaryDirectory() as work:
    pidfile = os.path.join(work, "meminfo-writer.pid")
    code = os.path.join(work, "wake.c")
    exe = os.path.join(work, "wake")
    with open(code, "w") as out:
        out.write(HARNESS.replace("@FUNC@", func).replace("@PIDFILE@", pidfile))
    subprocess.run(["gcc", "-Wall", "-Wextra", "-Werror", "-g",
                    "-fsanitize=address,undefined", "-o", exe, code],
                   check=True)
    for name, content, want in CASES:
        with open(pidfile, "w") as out:
            out.write(content)
        got = subprocess.run([exe], capture_output=True, text=True,
                             check=True).stdout.split("\n")[:-1]
        ok = got == want
        print("%s: %s -> %s, expected %s" % (
            "ok" if ok else "WRONG", name, got, want))
        if not ok:
            status = 1
sys.exit(status)
