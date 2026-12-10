#!/usr/bin/env python3
"""Print the qrexec-agent.c pieces that handle qrexec_trigger pipe clients, verbatim.

Copied unchanged from the given qrexec-agent.c (pre-fix or post-fix tree):
struct CLIENT_CONTEXT, ReceiveExecParams(), StartChild() .. HandleServiceConnect(),
and everything after XifLogger() up to the end of ClientConnectedCallback()
(PipeClientThread() and, post-fix, ReadClientString()/SetRequestUser()).
"""
import sys

lines = open(sys.argv[1], encoding="utf-8").read().splitlines()


def find(prefix, start=0):
    for i in range(start, len(lines)):
        if lines[i].startswith(prefix):
            return i
    raise SystemExit(f"marker not found: {prefix}")


def end_of_block(start):
    for i in range(start, len(lines)):
        if lines[i] in ("}", "};"):
            return i
    raise SystemExit("unterminated block")


out = []


def emit(a, b):
    out.append(f'#line {a + 1} "qrexec-agent.c"')
    out.extend(lines[a:b + 1])


s = find("struct CLIENT_CONTEXT")
emit(s, end_of_block(s))
s = find("struct exec_params* ReceiveExecParams(")
emit(s, end_of_block(s))
s = find("static DWORD StartChild(")
emit(s, end_of_block(find("DWORD HandleServiceConnect(")))
x = find("static void XifLogger(")
s = end_of_block(x) + 1
emit(s, end_of_block(find("void ClientConnectedCallback(")))
print("\n".join(out))
