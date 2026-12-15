#!/usr/bin/python3
"""Regression sender for qubes.Filecopy receivers (run as the local program of qrexec-client-vm).

Speaks the plain qfile protocol on stdout and reads the receiver's status on stdin.
Cases mirror the refusals upstream's own unpacker tests expect: a parent-directory
name, an absolute name, a write through a received symbolic link, and a slow
transfer that keeps the receiver alive so its process state can be looked at.
"""
import struct
import sys
import time

HDR = struct.Struct("<IIQIIII")
S_IFREG, S_IFLNK, S_IFDIR = 0o100000, 0o120000, 0o040000


def entry(name, mode, data=b""):
    raw = name.encode() + b"\0"
    return HDR.pack(len(raw), mode, len(data), 0, 0, 0, 0) + raw + data


def end():
    return HDR.pack(0, 0, 0, 0, 0, 0, 0)


def main():
    case = sys.argv[1]
    out = sys.stdout.buffer
    if case == "parent":
        out.write(entry("../u54-escape", S_IFREG | 0o644, b"escape\n") + end())
    elif case == "absolute":
        out.write(entry("/tmp/u54-absolute", S_IFREG | 0o644, b"absolute\n") + end())
    elif case == "through-link":
        out.write(entry("u54-link", S_IFLNK | 0o777, b"/etc"))
        out.write(entry("u54-link/u54-through", S_IFREG | 0o644, b"through\n") + end())
    elif case == "hold":
        raw = b"u54-hold.bin\0"
        out.write(HDR.pack(len(raw), S_IFREG | 0o644, 10, 0, 0, 0, 0) + raw + b"12345")
        out.flush()
        time.sleep(int(sys.argv[2]))
        out.write(b"67890" + end())
    else:
        sys.exit("unknown case")
    out.flush()
    status = sys.stdin.buffer.read(16)
    if len(status) == 16:
        code, _pad, crc = struct.unpack("<IIQ", status)
        print(f"case={case} receiver status code={code}", file=sys.stderr)
    else:
        print(f"case={case} receiver closed without a full status ({len(status)} bytes)", file=sys.stderr)


main()
