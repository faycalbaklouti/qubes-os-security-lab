#!/usr/bin/python3
import json
import os
import struct
import sys

S_IFREG, S_IFDIR, S_IFLNK, S_IFIFO = 0o100000, 0o040000, 0o120000, 0o010000
HEADER = "<IIQIIII"


def entry_name(entry, index):
    if "name_hex" in entry:
        name = bytes.fromhex(entry["name_hex"])
    else:
        name = entry["name"].encode()
    return name.replace(b"{i}", str(index).encode())


def entry_body(entry):
    kind = entry.get("type", "file")
    if kind == "file":
        data = open(entry["path"], "rb").read() if "path" in entry else bytes(entry.get("size", 0))
        return S_IFREG | 0o644, data
    if kind == "dir":
        return S_IFDIR | 0o755, b""
    if kind == "symlink":
        return S_IFLNK | 0o777, entry["target"].encode()
    if kind == "fifo":
        return S_IFIFO | 0o644, b""
    raise SystemExit(f"unknown entry type {kind}")


def main():
    spec = json.load(open(sys.argv[1]))
    out = sys.stdout.buffer
    sent = 0
    for entry in spec["entries"]:
        mode, data = entry_body(entry)
        for index in range(entry.get("repeat", 1)):
            name = entry_name(entry, index) + b"\0"
            out.write(struct.pack(HEADER, len(name), mode, len(data), 0, 0, 0, 0) + name + data)
            sent += 1
    if spec.get("end_marker", True):
        out.write(struct.pack(HEADER, 0, 0, 0, 0, 0, 0, 0))
        out.flush()
    else:
        out.flush()
        os.close(1)
    status = sys.stdin.buffer.read(16)
    if len(status) == 16:
        code, _, _ = struct.unpack("<IIQ", status)
        rest = sys.stdin.buffer.read()
        last = rest[4:].decode(errors="replace") if len(rest) >= 4 else ""
        text = os.strerror(code) if 0 < code < 200 else ("OK" if code == 0 else str(code))
        print(f"[stand-in sender] entries sent: {sent}; unpacker status: {code} ({text}); last name: {last!r}",
              file=sys.stderr)
    else:
        print(f"[stand-in sender] entries sent: {sent}; no status from the unpacker", file=sys.stderr)


if __name__ == "__main__":
    main()
