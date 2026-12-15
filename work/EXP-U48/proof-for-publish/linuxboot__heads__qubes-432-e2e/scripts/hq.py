#!/usr/bin/env python3
"""QMP, serial and hvc1 helper for the EXP-U48 Heads VM.

hq.py shot NAME             screendump of the whole VGA screen to shots/NNN-NAME.png
hq.py keys SPEC...          send keys; SPEC is a QEMU qcode or a combo like ctrl+alt+f2
hq.py type TEXT             type text (\\n = Enter)
hq.py ser CMD MARK [SECS]   run CMD on the serial console and wait for MARK in the serial log
hq.py wait REGEX [SECS]     wait until REGEX appears in the serial log after the current end
hq.py hvc CMD [SECS]        run CMD as root on dom0's hvc1 console
hq.py cmd JSON              raw QMP command
"""
import json
import os
import random
import re
import socket
import sys
import time

VMD = os.environ.get("VMD", "/srv/qubes-lab/runs/completion-20261212/EXP-U48/vm")
ANSI = re.compile(rb"\x1b\[[0-9;?]*[A-Za-z]|\x1b[()][A-Z0-9]|\r")
SHIFTED = {"_": "minus", ":": "semicolon", '"': "apostrophe", "?": "slash", "!": "1", "@": "2", "#": "3",
           "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0", "+": "equal", "|": "backslash",
           "<": "comma", ">": "dot", "{": "bracket_left", "}": "bracket_right", "~": "grave_accent"}
PLAIN = {" ": "spc", "\n": "ret", "-": "minus", ".": "dot", "/": "slash", "=": "equal", ",": "comma", ";": "semicolon",
         "'": "apostrophe", "\\": "backslash", "[": "bracket_left", "]": "bracket_right", "`": "grave_accent", "\t": "tab"}


def qmp(*cmds):
    s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    s.settimeout(30)
    s.connect(os.path.join(VMD, "qmp.sock"))
    f = s.makefile("rwb")
    f.readline()
    out = []
    for c in ({"execute": "qmp_capabilities"},) + cmds:
        f.write(json.dumps(c).encode() + b"\n")
        f.flush()
        while True:
            r = json.loads(f.readline())
            if "event" not in r:
                out.append(r)
                break
    s.close()
    return out[1:]


def keyspec(spec):
    return [{"type": "qcode", "data": k} for k in spec.split("+")]


def send_keys(specs):
    for spec in specs:
        qmp({"execute": "send-key", "arguments": {"keys": keyspec(spec)}})
        time.sleep(0.08)


def char_spec(ch):
    if ch.isalpha() and ch.isupper():
        return "shift+" + ch.lower()
    if ch.isalnum():
        return ch
    if ch in PLAIN:
        return PLAIN[ch]
    if ch in SHIFTED:
        return "shift+" + SHIFTED[ch]
    raise ValueError(f"no key for {ch!r}")


def log_size():
    p = os.path.join(VMD, "serial.log")
    return os.path.getsize(p) if os.path.exists(p) else 0


def log_from(offset):
    with open(os.path.join(VMD, "serial.log"), "rb") as f:
        f.seek(offset)
        return ANSI.sub(b"", f.read()).decode(errors="replace")


def wait_log(offset, pattern, secs):
    end = time.time() + secs
    rx = re.compile(pattern)
    while time.time() < end:
        txt = log_from(offset)
        if rx.search(txt):
            return True, txt
        time.sleep(1)
    return False, log_from(offset)


def main():
    act = sys.argv[1]
    if act == "shot":
        os.makedirs(os.path.join(VMD, "shots"), exist_ok=True)
        n = len([x for x in os.listdir(os.path.join(VMD, "shots")) if x.endswith(".png")])
        base = os.path.join(VMD, "shots", f"{n:03d}-{sys.argv[2]}")
        r = qmp({"execute": "screendump", "arguments": {"filename": base + ".ppm"}})
        time.sleep(0.5)
        from PIL import Image
        Image.open(base + ".ppm").save(base + ".png")
        os.remove(base + ".ppm")
        print(base + ".png", r)
    elif act == "keys":
        send_keys(sys.argv[2:])
        print("keys sent")
    elif act == "type":
        text = sys.argv[2].encode().decode("unicode_escape")
        send_keys([char_spec(c) for c in text])
        print("typed", len(text))
    elif act == "ser":
        cmd, mark = sys.argv[2], sys.argv[3]
        secs = float(sys.argv[4]) if len(sys.argv) > 4 else 60
        off = log_size()
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.connect(os.path.join(VMD, "serial.sock"))
        s.sendall(cmd.encode() + b"\n")
        ok, txt = wait_log(off, re.escape(mark), secs)
        s.close()
        print(txt)
        print("SER_OK" if ok else "SER_TIMEOUT")
    elif act == "wait":
        off = log_size() if len(sys.argv) < 5 else int(sys.argv[4])
        ok, txt = wait_log(off, sys.argv[2], float(sys.argv[3]) if len(sys.argv) > 3 else 300)
        print(txt[-6000:])
        print("WAIT_OK" if ok else "WAIT_TIMEOUT")
    elif act == "hvc":
        cmd = sys.argv[2]
        secs = float(sys.argv[3]) if len(sys.argv) > 3 else 60
        tag = f"__HVC_{random.randint(10**6, 10**7)}__"
        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s.settimeout(2)
        s.connect(os.path.join(VMD, "hvc1.sock"))

        def drain(t):
            buf = b""
            end = time.time() + t
            while time.time() < end:
                try:
                    c = s.recv(65536)
                    if not c:
                        break
                    buf += c
                except socket.timeout:
                    pass
            return buf

        s.sendall(b"\n")
        b = drain(2)
        if b"login:" in b:
            s.sendall(b"root\n")
            drain(1.5)
            s.sendall(b"<test-passphrase>\n")
            drain(3)
        endtag = (tag[:-2] + "_END__").encode()
        done = re.compile(rb"(?<!echo )" + re.escape(endtag))
        s.sendall(f"{cmd}; echo {endtag.decode()}\n".encode())
        buf = b""
        end = time.time() + secs
        while time.time() < end and not done.search(buf):
            buf += drain(1)
        s.close()
        print(ANSI.sub(b"", buf).decode(errors="replace"))
    elif act == "cmd":
        print(json.dumps(qmp(json.loads(sys.argv[2]))))
    else:
        print(__doc__)
        sys.exit(2)


if __name__ == "__main__":
    main()
