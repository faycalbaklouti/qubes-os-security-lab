#!/usr/bin/python3
import json
import os
import socket
import struct
import sys
import time
import zlib

PLAIN = {" ": "spc", "-": "minus", ".": "dot", "/": "slash", "\n": "ret", "=": "equal", ",": "comma",
         ";": "semicolon", "'": "apostrophe", "\\": "backslash", "\t": "tab"}
SHIFTED = {"_": "minus", ":": "semicolon", "|": "backslash", ">": "dot", "<": "comma", "?": "slash", "+": "equal",
           '"': "apostrophe", "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "&": "7", "*": "8", "(": "9", ")": "0"}


class Qmp:
    def __init__(self, path):
        self.sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.sock.settimeout(30)
        self.sock.connect(path)
        self.file = self.sock.makefile("rwb")
        self.file.readline()
        self.call("qmp_capabilities")

    def call(self, execute, **arguments):
        message = {"execute": execute}
        if arguments:
            message["arguments"] = arguments
        self.file.write(json.dumps(message).encode() + b"\n")
        self.file.flush()
        while True:
            reply = json.loads(self.file.readline())
            if "event" not in reply:
                if "error" in reply:
                    raise SystemExit("QMP error: %s" % reply["error"])
                return reply.get("return")


def press(qmp, *qcodes):
    qmp.call("send-key", keys=[{"type": "qcode", "data": q} for q in qcodes])
    time.sleep(0.12)


def type_text(qmp, text):
    for ch in text:
        if ch in PLAIN:
            press(qmp, PLAIN[ch])
        elif ch in SHIFTED:
            press(qmp, "shift", SHIFTED[ch])
        elif ch.isupper():
            press(qmp, "shift", ch.lower())
        else:
            press(qmp, ch)


def ppm_to_png(ppm, png):
    data = open(ppm, "rb").read()
    fields, pos = [], 0
    while len(fields) < 4:
        while data[pos:pos + 1].isspace():
            pos += 1
        end = pos
        while not data[end:end + 1].isspace():
            end += 1
        fields.append(data[pos:end])
        pos = end
    pos += 1
    width, height = int(fields[1]), int(fields[2])
    raw = data[pos:]
    rows = b"".join(b"\x00" + raw[y * width * 3:(y + 1) * width * 3] for y in range(height))

    def chunk(kind, body):
        return struct.pack(">I", len(body)) + kind + body + struct.pack(">I", zlib.crc32(kind + body) & 0xFFFFFFFF)

    with open(png, "wb") as out:
        out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", width, height, 8, 2, 0, 0, 0))
                  + chunk(b"IDAT", zlib.compress(rows, 6)) + chunk(b"IEND", b""))
    return width, height


def main():
    run, action = sys.argv[1], sys.argv[2]
    qmp = Qmp(os.path.join(run, "qmp.sock"))
    stamp = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    with open(os.path.join(run, "input.log"), "a") as log:
        if action == "shot":
            ppm = os.path.join(run, "shot.ppm")
            qmp.call("screendump", filename=ppm)
            width, height = ppm_to_png(ppm, sys.argv[3])
            os.unlink(ppm)
            log.write("%s screenshot %s %dx%d\n" % (stamp, os.path.basename(sys.argv[3]), width, height))
            print("%dx%d" % (width, height))
        elif action == "type":
            text = sys.argv[3].encode().decode("unicode_escape")
            type_text(qmp, text)
            shown = "(passphrase)" if len(sys.argv) > 4 and sys.argv[4] == "secret" else repr(text)
            log.write("%s typed %s\n" % (stamp, shown))
        elif action == "typefile":
            text = open(sys.argv[3]).read()
            type_text(qmp, text)
            log.write("%s typed %r\n" % (stamp, text))
        elif action == "key":
            press(qmp, *sys.argv[3].split("+"))
            log.write("%s key %s\n" % (stamp, sys.argv[3]))
        elif action == "click":
            x, y = float(sys.argv[3]), float(sys.argv[4])
            qmp.call("input-send-event", events=[
                {"type": "abs", "data": {"axis": "x", "value": int(x * 32767)}},
                {"type": "abs", "data": {"axis": "y", "value": int(y * 32767)}}])
            time.sleep(0.3)
            for down in (True, False):
                qmp.call("input-send-event", events=[{"type": "btn", "data": {"down": down, "button": "left"}}])
                time.sleep(0.15)
            log.write("%s click left at %.3f,%.3f of the screen\n" % (stamp, x, y))
        elif action == "hash":
            ppm = os.path.join(run, "hash.ppm")
            qmp.call("screendump", filename=ppm)
            print("%08x" % zlib.crc32(open(ppm, "rb").read()))
            os.unlink(ppm)
        elif action == "status":
            print(json.dumps(qmp.call("query-status")))
        elif action == "cmd":
            request = json.loads(sys.argv[3])
            print(json.dumps(qmp.call(request["execute"], **request.get("arguments", {}))))
            log.write("%s qmp %s\n" % (stamp, sys.argv[3]))
        elif action == "quit":
            qmp.call("quit")
            log.write("%s quit\n" % stamp)
        else:
            raise SystemExit("unknown action")


if __name__ == "__main__":
    main()
