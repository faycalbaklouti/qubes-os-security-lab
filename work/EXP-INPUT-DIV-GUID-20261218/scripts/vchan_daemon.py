#!/usr/bin/env python3
import ctypes
import json
import os
import select
import socket
import struct
import sys
import time

MSG_NAMES = {
    124: "MSG_KEYPRESS",
    125: "MSG_BUTTON",
    126: "MSG_MOTION",
    127: "MSG_CROSSING",
    128: "MSG_FOCUS",
    129: "MSG_RESIZE",
    130: "MSG_CREATE",
    131: "MSG_DESTROY",
    132: "MSG_MAP",
    133: "MSG_UNMAP",
    134: "MSG_CONFIGURE",
    135: "MSG_MFNDUMP",
    136: "MSG_SHMIMAGE",
    137: "MSG_CLOSE",
    138: "MSG_EXECUTE",
    139: "MSG_CLIPBOARD_REQ",
    140: "MSG_CLIPBOARD_DATA",
    141: "MSG_WMNAME",
    142: "MSG_KEYMAP_NOTIFY",
    143: "MSG_DOCK",
    144: "MSG_WINDOW_HINTS",
    145: "MSG_WINDOW_FLAGS",
    146: "MSG_WMCLASS",
    147: "MSG_WINDOW_DUMP",
    148: "MSG_CURSOR",
    149: "MSG_WINDOW_DUMP_ACK",
    150: "MSG_CLIPBOARD_DATA_IMAGE",
}

VCHAN_DISCONNECTED = 0
VCHAN_CONNECTED = 1
VCHAN_WAITING = 2

SOCK_PATH = "/tmp/vchan_cmd.sock"
STATE_PATH = "/tmp/vchan_state.json"
LOG_PATH = "/tmp/vchan_events.jsonl"

lib = ctypes.CDLL("libvchan-xen.so.1")
lib.libvchan_server_init.argtypes = [ctypes.c_int, ctypes.c_int, ctypes.c_size_t, ctypes.c_size_t]
lib.libvchan_server_init.restype = ctypes.c_void_p
lib.libvchan_is_open.argtypes = [ctypes.c_void_p]
lib.libvchan_is_open.restype = ctypes.c_int
lib.libvchan_wait.argtypes = [ctypes.c_void_p]
lib.libvchan_wait.restype = ctypes.c_int
lib.libvchan_fd_for_select.argtypes = [ctypes.c_void_p]
lib.libvchan_fd_for_select.restype = ctypes.c_int
lib.libvchan_data_ready.argtypes = [ctypes.c_void_p]
lib.libvchan_data_ready.restype = ctypes.c_int
lib.libvchan_read.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t]
lib.libvchan_read.restype = ctypes.c_int
lib.libvchan_write.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t]
lib.libvchan_write.restype = ctypes.c_int
lib.libvchan_set_blocking.argtypes = [ctypes.c_void_p, ctypes.c_bool]
lib.libvchan_set_blocking.restype = None
lib.libvchan_close.argtypes = [ctypes.c_void_p]
lib.libvchan_close.restype = None


def write_state(d):
    tmp = STATE_PATH + ".tmp"
    with open(tmp, "w") as f:
        json.dump(d, f)
    os.replace(tmp, STATE_PATH)


def vchan_read_exact(ctrl, n):
    buf = bytearray()
    while len(buf) < n:
        st = lib.libvchan_is_open(ctrl)
        if st == VCHAN_DISCONNECTED and lib.libvchan_data_ready(ctrl) <= 0:
            raise EOFError("vchan disconnected during read")
        chunk = ctypes.create_string_buffer(n - len(buf))
        r = lib.libvchan_read(ctrl, chunk, n - len(buf))
        if r <= 0:
            raise EOFError(f"libvchan_read returned {r}")
        buf.extend(chunk.raw[:r])
    return bytes(buf)


def vchan_write_exact(ctrl, data):
    view = memoryview(data)
    sent = 0
    while sent < len(data):
        part = bytes(view[sent:])
        r = lib.libvchan_write(ctrl, part, len(part))
        if r <= 0:
            raise EOFError(f"libvchan_write returned {r}")
        sent += r


def send_msg(ctrl, msg_type, wid, body=b""):
    hdr = struct.pack("<III", msg_type, wid, len(body))
    vchan_write_exact(ctrl, hdr + body)


def decode_msg(mtype, wid, body):
    info = {}
    if mtype == 124 and len(body) == 20:
        ev_type, x, y, state, keycode = struct.unpack("<IiiII", body)
        info = {"ev_type": ev_type, "x": x, "y": y, "state": state, "keycode": keycode}
    elif mtype == 125 and len(body) == 20:
        ev_type, x, y, state, button = struct.unpack("<IiiII", body)
        info = {"ev_type": ev_type, "x": x, "y": y, "state": state, "button": button}
    elif mtype == 126 and len(body) == 16:
        x, y, state, is_hint = struct.unpack("<iiII", body)
        info = {"x": x, "y": y, "state": state, "is_hint": is_hint}
    elif mtype == 127 and len(body) == 28:
        ev_type, x, y, state, mode, detail, focus = struct.unpack("<IiiIIII", body)
        info = {
            "ev_type": ev_type,
            "ev_name": "EnterNotify" if ev_type == 7 else ("LeaveNotify" if ev_type == 8 else str(ev_type)),
            "x": x,
            "y": y,
            "state": state,
            "mode": mode,
            "detail": detail,
            "focus": focus,
        }
    elif mtype == 128 and len(body) == 12:
        ev_type, mode, detail = struct.unpack("<III", body)
        info = {
            "ev_type": ev_type,
            "ev_name": "FocusIn" if ev_type == 9 else ("FocusOut" if ev_type == 10 else str(ev_type)),
            "mode": mode,
            "detail": detail,
        }
    elif mtype == 132 and len(body) == 8:
        trans, ovr = struct.unpack("<II", body)
        info = {"transient_for": trans, "override_redirect": ovr}
    elif mtype == 134 and len(body) == 20:
        x, y, w, h, ovr = struct.unpack("<iiIII", body)
        info = {"x": x, "y": y, "w": w, "h": h, "override_redirect": ovr}
    elif mtype == 140:
        info = {"text": body.decode("utf-8", errors="replace")}
    elif mtype == 142 and len(body) == 32:
        keys_down = [i for i in range(256) if (body[i // 8] >> (i % 8)) & 1]
        info = {"keys_down": keys_down, "hex": body.hex()}
    elif mtype == 145 and len(body) == 8:
        fset, funset = struct.unpack("<II", body)
        info = {"flags_set": fset, "flags_unset": funset}
    else:
        if len(body) <= 64:
            info = {"raw_hex": body.hex()}
    return info


class VchanSession:
    def __init__(self):
        self.ctrl = None
        self.connected = False
        self.daemon_ver = None
        self.xconf = None
        self.events = []
        self.logf = open(LOG_PATH, "a", buffering=1)

    def open_and_connect(self):
        if self.ctrl:
            lib.libvchan_close(self.ctrl)
            self.ctrl = None
        self.connected = False
        self.ctrl = lib.libvchan_server_init(0, 6000, 4096, 4096)
        if not self.ctrl:
            raise RuntimeError("libvchan_server_init failed")
        lib.libvchan_set_blocking(self.ctrl, True)
        write_state({"status": "WAITING", "ts": time.time()})
        while lib.libvchan_is_open(self.ctrl) == VCHAN_WAITING:
            lib.libvchan_wait(self.ctrl)
        if lib.libvchan_is_open(self.ctrl) != VCHAN_CONNECTED:
            raise RuntimeError("vchan failed to connect")
        protocol_v1_8 = (1 << 16) | 8
        vchan_write_exact(self.ctrl, struct.pack("<I", protocol_v1_8))
        (dver,) = struct.unpack("<I", vchan_read_exact(self.ctrl, 4))
        w, h, depth, mem = struct.unpack("<IIII", vchan_read_exact(self.ctrl, 16))
        self.daemon_ver = f"{dver >> 16}.{dver & 0xffff}"
        self.xconf = {"w": w, "h": h, "depth": depth, "mem": mem}
        self.connected = True
        write_state({
            "status": "CONNECTED",
            "daemon_ver": self.daemon_ver,
            "xconf": self.xconf,
            "ts": time.time(),
        })

    def drain_vchan(self):
        if not self.ctrl or not self.connected:
            return
        while lib.libvchan_data_ready(self.ctrl) >= 12:
            hdr_raw = vchan_read_exact(self.ctrl, 12)
            mtype, wid, mlen = struct.unpack("<III", hdr_raw)
            body = vchan_read_exact(self.ctrl, mlen) if mlen > 0 else b""
            ev = {
                "seq": len(self.events),
                "t_mono": round(time.monotonic(), 6),
                "t_wall": round(time.time(), 6),
                "type": mtype,
                "name": MSG_NAMES.get(mtype, f"UNKNOWN_{mtype}"),
                "window": wid,
                "len": mlen,
                "info": decode_msg(mtype, wid, body),
            }
            self.events.append(ev)
            self.logf.write(json.dumps(ev) + "\n")

    def handle_cmd(self, cmd):
        op = cmd.get("op")
        if op == "ping":
            self.drain_vchan()
            return {
                "ok": True,
                "connected": self.connected,
                "daemon_ver": self.daemon_ver,
                "xconf": self.xconf,
                "event_count": len(self.events),
            }
        elif op == "reinit":
            self.open_and_connect()
            return {"ok": True, "connected": self.connected, "event_count": len(self.events)}
        elif op == "mark":
            self.drain_vchan()
            return {"ok": True, "cursor": len(self.events)}
        elif op == "get_events":
            self.drain_vchan()
            since = int(cmd.get("since", 0))
            return {"ok": True, "cursor": len(self.events), "events": self.events[since:]}
        elif op == "create":
            body = struct.pack(
                "<iiIIII",
                int(cmd["x"]),
                int(cmd["y"]),
                int(cmd["w"]),
                int(cmd["h"]),
                int(cmd.get("parent", 0)),
                int(cmd.get("override_redirect", 0)),
            )
            send_msg(self.ctrl, 130, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "map":
            body = struct.pack(
                "<II",
                int(cmd.get("transient_for", 0)),
                int(cmd.get("override_redirect", 0)),
            )
            send_msg(self.ctrl, 132, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "unmap":
            send_msg(self.ctrl, 133, int(cmd["wid"]), b"")
            return {"ok": True}
        elif op == "destroy":
            send_msg(self.ctrl, 131, int(cmd["wid"]), b"")
            return {"ok": True}
        elif op == "configure":
            body = struct.pack(
                "<iiIII",
                int(cmd["x"]),
                int(cmd["y"]),
                int(cmd["w"]),
                int(cmd["h"]),
                int(cmd.get("override_redirect", 0)),
            )
            send_msg(self.ctrl, 134, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "oscillate":
            wid = int(cmd["wid"])
            x1, y1 = int(cmd["x1"]), int(cmd["y1"])
            x2, y2 = int(cmd["x2"]), int(cmd["y2"])
            w, h = int(cmd["w"]), int(cmd["h"])
            ovr = int(cmd.get("override_redirect", 1))
            steps = int(cmd.get("steps", 40))
            interval = float(cmd.get("interval", 0.015))
            b1 = struct.pack("<iiIII", x1, y1, w, h, ovr)
            b2 = struct.pack("<iiIII", x2, y2, w, h, ovr)
            for i in range(steps):
                send_msg(self.ctrl, 134, wid, b2 if (i % 2 == 0) else b1)
                time.sleep(interval)
                self.drain_vchan()
            return {"ok": True, "cursor": len(self.events)}
        elif op == "wmname":
            raw = cmd["name"].encode("utf-8")[:127]
            body = raw + b"\x00" * (128 - len(raw))
            send_msg(self.ctrl, 141, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "wmclass":
            rc = cmd["res_class"].encode("utf-8")[:63]
            rn = cmd["res_name"].encode("utf-8")[:63]
            body = (rc + b"\x00" * (64 - len(rc))) + (rn + b"\x00" * (64 - len(rn)))
            send_msg(self.ctrl, 146, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "wmflags":
            body = struct.pack("<II", int(cmd.get("set", 0)), int(cmd.get("unset", 0)))
            send_msg(self.ctrl, 145, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "wmhints":
            body = struct.pack(
                "<IIIIIIIII",
                int(cmd.get("flags", 0)),
                int(cmd.get("min_w", 0)),
                int(cmd.get("min_h", 0)),
                int(cmd.get("max_w", 0)),
                int(cmd.get("max_h", 0)),
                int(cmd.get("w_inc", 0)),
                int(cmd.get("h_inc", 0)),
                int(cmd.get("base_w", 0)),
                int(cmd.get("base_h", 0)),
            )
            send_msg(self.ctrl, 144, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "dock":
            send_msg(self.ctrl, 143, int(cmd["wid"]), b"")
            return {"ok": True}
        elif op == "cursor":
            body = struct.pack("<I", int(cmd["cursor"]))
            send_msg(self.ctrl, 148, int(cmd["wid"]), body)
            return {"ok": True}
        elif op == "clipboard_data":
            raw = cmd["text"].encode("utf-8")
            send_msg(self.ctrl, 140, int(cmd.get("wid", 0)), raw)
            return {"ok": True}
        elif op == "quit":
            return {"ok": True, "quit": True}
        else:
            return {"ok": False, "error": f"unknown op {op}"}


def main():
    if os.path.exists(SOCK_PATH):
        os.unlink(SOCK_PATH)
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(SOCK_PATH)
    os.chmod(SOCK_PATH, 0o666)
    srv.listen(8)

    sess = VchanSession()
    sess.open_and_connect()

    running = True
    while running:
        vfd = lib.libvchan_fd_for_select(sess.ctrl) if (sess.ctrl and sess.connected) else -1
        rfds = [srv] + ([vfd] if vfd >= 0 else [])
        rlist, _, _ = select.select(rfds, [], [], 0.05)
        if vfd >= 0 and vfd in rlist:
            lib.libvchan_wait(sess.ctrl)
        if sess.ctrl and sess.connected:
            try:
                sess.drain_vchan()
                if lib.libvchan_is_open(sess.ctrl) == VCHAN_DISCONNECTED and lib.libvchan_data_ready(sess.ctrl) <= 0:
                    sess.connected = False
                    write_state({"status": "DISCONNECTED", "ts": time.time()})
            except EOFError:
                sess.connected = False
                write_state({"status": "DISCONNECTED", "ts": time.time()})
        if srv in rlist:
            conn, _ = srv.accept()
            with conn:
                data = b""
                while not data.endswith(b"\n"):
                    chunk = conn.recv(65536)
                    if not chunk:
                        break
                    data += chunk
                if data:
                    try:
                        cmd = json.loads(data.decode("utf-8"))
                        resp = sess.handle_cmd(cmd)
                    except Exception as e:
                        resp = {"ok": False, "error": repr(e)}
                    conn.sendall((json.dumps(resp) + "\n").encode("utf-8"))
                    if resp.get("quit"):
                        running = False

    if sess.ctrl:
        lib.libvchan_close(sess.ctrl)
    srv.close()
    if os.path.exists(SOCK_PATH):
        os.unlink(SOCK_PATH)


if __name__ == "__main__":
    main()
