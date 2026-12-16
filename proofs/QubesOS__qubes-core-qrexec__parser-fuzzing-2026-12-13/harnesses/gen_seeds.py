#!/usr/bin/env python3
"""qrexec-fuzz seed corpora for the qrexec harnesses (H1, H2, H4)."""
import os
import struct
import sys

OUT = sys.argv[1]

MSG_TRIGGER_SERVICE = 0x210
MSG_CONNECTION_TERMINATED = 0x211
MSG_TRIGGER_SERVICE3 = 0x212
MSG_TRIGGER_SERVICE4 = 0x213
MSG_HELLO = 0x300
MSG_DATA_STDIN, MSG_DATA_STDOUT, MSG_DATA_STDERR, MSG_DATA_EXIT_CODE = 0x190, 0x191, 0x192, 0x193


def hdr(t, n):
    return struct.pack("<II", t, n)


def fixed(s, n):
    b = s.encode()
    return b + b"\0" * (n - len(b))


def trig1(svc, tgt, ident):
    body = fixed(svc, 64) + fixed(tgt, 32) + fixed(ident, 32)
    return hdr(MSG_TRIGGER_SERVICE, len(body)) + body


def trig3(svc, tgt, ident):
    body = fixed(tgt, 64) + fixed(ident, 32) + svc.encode() + b"\0"
    return hdr(MSG_TRIGGER_SERVICE3, len(body)) + body


def trig4(svc, src, tgt, ident):
    body = fixed(src, 64) + fixed(tgt, 64) + fixed(ident, 32) + svc.encode() + b"\0"
    return hdr(MSG_TRIGGER_SERVICE4, len(body)) + body


def term(dom, port):
    return hdr(MSG_CONNECTION_TERMINATED, 8) + struct.pack("<II", dom, port)


def write(sub, name, data):
    d = os.path.join(OUT, sub)
    os.makedirs(d, exist_ok=True)
    with open(os.path.join(d, name), "wb") as f:
        f.write(data)


H1 = {
    "v2-trig1": (2, trig1("qubes.Filecopy", "work", "SOCKET11")),
    "v3-trig3": (3, trig3("qubes.Filecopy+arg", "@default", "SOCKET12")),
    "v3-trig3-dispvm": (3, trig3("qubes.OpenInVM", "@dispvm:fedora-dvm", "SOCKET13")),
    "v4-trig4": (4, trig4("qubes.GetDate+", "@adminvm", "work", "SOCKET14")),
    "v4-trig4-uuid": (4, trig4("qubes.VMShell", "work", "uuid:4c63d4d5-1dfe-4b1b-a4f1-0a1c7f2a7c11", "SOCKET15")),
    "v3-term": (3, term(7, 513) + term(7, 514) + term(0, 515)),
    "v3-seq": (3, term(7, 514) + trig3("qubes.Filecopy", "work", "SOCKET16") + trig3("x+y", "@adminvm", "SOCKET17")),
    "v4-seq": (4, trig4("a.b+c", "@default", "work", "SOCKET18") + term(7, 513) + trig4("qubes.Gpg", "", "@tag:x", "SOCKET19")),
}
for name, (ver, msgs) in H1.items():
    for mode in (0, 1, 3, 5, 7, 9):
        write("h1", f"{name}-m{mode}", bytes([mode, ver - 2]) + msgs)


def hello(v):
    return hdr(MSG_HELLO, 4) + struct.pack("<I", v)


def data(t, payload):
    return hdr(t, len(payload)) + payload


def h2_seed(c1, c2, out_k, err_k, vchan, extra=b""):
    dec = bytes([c1, c2, out_k, err_k]) + extra
    return struct.pack("<H", len(dec)) + dec + vchan


SVC = hello(3) + data(MSG_DATA_STDIN, b"hello service\n") + data(MSG_DATA_STDIN, b"")
CLI = (hello(4) + data(MSG_DATA_STDOUT, b"output\n") + data(MSG_DATA_STDERR, b"\x1b[31mred\n")
       + data(MSG_DATA_STDOUT, b"") + data(MSG_DATA_EXIT_CODE, struct.pack("<i", 3)))
BIG = hello(3) + data(MSG_DATA_STDIN, b"A" * 65536) + data(MSG_DATA_STDIN, b"")
V2 = hello(2) + data(MSG_DATA_STDOUT, b"B" * 4096) + data(MSG_DATA_EXIT_CODE, b"\x01")
H2 = {
    "svc-pipe": h2_seed(0x01, 0x00, 1, 0, SVC),
    "svc-pipe-agent": h2_seed(0x09, 0x01, 2, 1, SVC),
    "svc-socket": h2_seed(0x03, 0x01, 1, 0, SVC),
    "svc-socket-eof": h2_seed(0xc3, 0x01, 1, 0, SVC),
    "cli-pipe": h2_seed(0x00, 0x00, 1, 0, CLI),
    "cli-inherited": h2_seed(0x30, 0x02, 1, 0, CLI),
    "cli-agent-prefix": h2_seed(0x10, 0x41, 1, 0, CLI),
    "svc-big-eagain": h2_seed(0x01, 0x00, 0, 0, BIG, bytes([0xff, 0xff, 0x00, 0x10, 0x20, 0x40, 0xff])),
    "cli-v2": h2_seed(0x04, 0x01, 3, 0, V2),
    "svc-sigs": h2_seed(0x09, 0x81, 4, 4, SVC, bytes([0x01, 0x03, 0x05, 0x10, 0x83, 0xc1])),
}
for name, blob in H2.items():
    write("h2", name, blob)

MSG_EXEC_CMDLINE, MSG_JUST_EXEC, MSG_SERVICE_CONNECT, MSG_SERVICE_REFUSED = 0x200, 0x201, 0x202, 0x203


def exec_msg(t, dom, port, cmdline):
    body = struct.pack("<II", dom, port) + cmdline.encode() + b"\0"
    return hdr(t, len(body)) + body


def refused(ident):
    return hdr(MSG_SERVICE_REFUSED, 32) + fixed(ident, 32)


H3 = {
    "exec-rpc": exec_msg(MSG_EXEC_CMDLINE, 3, 513, "user:QUBESRPC qubes.Filecopy+ work"),
    "exec-nogui": exec_msg(MSG_EXEC_CMDLINE, 0, 514, "root:nogui:QUBESRPC qubes.VMShell dom0"),
    "just-exec": exec_msg(MSG_JUST_EXEC, 0, 515, "user:/bin/true"),
    "connect": exec_msg(MSG_SERVICE_CONNECT, 5, 516, "SOCKET7"),
    "refused": refused("SOCKET8"),
    "seq": exec_msg(MSG_EXEC_CMDLINE, 3, 517, "user:QUBESRPC qubes.GetDate+ sys-net") + refused("SOCKET9")
           + exec_msg(MSG_SERVICE_CONNECT, 5, 518, "SOCKET10"),
}
for name, blob in H3.items():
    write("h3", name, blob)

H4 = {
    "basic": b"wait-for-session = 1\nforce-user = 'root'\nskip-service-descriptor = true\n",
    "dq": b'# comment\nforce-user = "user"\nexit-on-client-eof = false\nexit-on-service-eof = true\n',
    "crlf": b"wait-for-session = true\r\nforce-user = '0'\r\n",
    "int": b"wait-for-session = 0\nunknown-key = 12\n",
    "bad": b"[section]\nforce-user = \n",
}
for name, blob in H4.items():
    write("h4", name, blob)
