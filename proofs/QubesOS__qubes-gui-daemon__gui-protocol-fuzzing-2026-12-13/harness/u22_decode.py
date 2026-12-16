#!/usr/bin/env python3
"""gui-fuzz: print a fuzz input as a readable transcript.

usage: u22_decode.py [--agent] [--vchan OUT] FILE
  --agent      the input is for the gui-agent target (daemon to agent stream, application ops)
  --vchan OUT  also write the raw vchan byte stream (what the untrusted side sends) to OUT
"""
import struct
import sys

MSG = {124: "KEYPRESS", 125: "BUTTON", 126: "MOTION", 127: "CROSSING", 128: "FOCUS", 129: "RESIZE",
       130: "CREATE", 131: "DESTROY", 132: "MAP", 133: "UNMAP", 134: "CONFIGURE", 135: "MFNDUMP",
       136: "SHMIMAGE", 137: "CLOSE", 138: "EXECUTE", 139: "CLIPBOARD_REQ", 140: "CLIPBOARD_DATA",
       141: "WMNAME", 142: "KEYMAP_NOTIFY", 143: "DOCK", 144: "WINDOW_HINTS", 145: "WINDOW_FLAGS",
       146: "WMCLASS", 147: "WINDOW_DUMP", 148: "CURSOR", 149: "WINDOW_DUMP_ACK",
       150: "CLIPBOARD_DATA_IMAGE"}
GUID_OPS = ["VCHAN", "PUMP", "MOTION", "MOTION_WIN", "BUTTON", "KEY", "COPY(Ctrl+Shift+C)",
            "PASTE(Ctrl+Shift+V)", "ENV_CONFIGURE", "ENV_SYNTH_CONFIGURE", "ENV_REPARENT", "ENV_WM_STATE",
            "ENV_CLOSE", "ENV_MAPSTATE", "ENV_FOCUS", "ENV_WORKAREA", "ENV_SCREENSAVER", "TRAY",
            "CLIP_SEED", "TIME", "AGENT_STALL", "RELOAD", "ENV_STACK", "ENV_PING"]
AGENT_OPS = ["VCHAN", "PUMP", "APP_MAP", "APP_UNMAP", "APP_CONFIGURE", "APP_STATE", "APP_DOCK", "APP_DRAW",
             "APP_OWN_CLIPBOARD", "APP_REQUEST_SELECTION", "APP_PROPDEL", "APP_DESTROY", "APP_NAME",
             "APP_STATE_MSG", "APP_TRANSIENT"]
FIELDS = {
    "CREATE": ("<iiIIII", "x y width height parent override_redirect"),
    "MAP": ("<II", "transient_for override_redirect"),
    "CONFIGURE": ("<iiIII", "x y width height override_redirect"),
    "SHMIMAGE": ("<iiII", "x y width height"),
    "WINDOW_FLAGS": ("<II", "flags_set flags_unset"),
    "CURSOR": ("<I", "cursor"),
    "WINDOW_HINTS": ("<9I", "flags min_w min_h max_w max_h w_inc h_inc base_w base_h"),
    "KEYPRESS": ("<IiiII", "type x y state keycode"),
    "BUTTON": ("<IiiII", "type x y state button"),
    "MOTION": ("<iiII", "x y state is_hint"),
    "CROSSING": ("<IiiIIII", "type x y state mode detail focus"),
    "FOCUS": ("<III", "type mode detail"),
}


def records(data):
    o = 0
    while o + 3 <= len(data):
        t = data[o] % 24
        n = data[o + 1] | data[o + 2] << 8
        o += 3
        p = data[o:o + n]
        o += len(p)
        yield t, p


def show_msg(hdr, body, out):
    t, win, ln = struct.unpack("<III", hdr)
    name = MSG.get(t, "type %d" % t)
    line = "    MSG_%s window=0x%x untrusted_len=%d" % (name, win, ln)
    if name in FIELDS and len(body) >= struct.calcsize(FIELDS[name][0]):
        vals = struct.unpack_from(FIELDS[name][0], body)
        line += " " + " ".join("%s=%d" % kv for kv in zip(FIELDS[name][1].split(), vals))
    elif name == "WINDOW_DUMP" and len(body) >= 16:
        ty, w, h, bpp = struct.unpack_from("<IIII", body)
        line += " type=%d width=%d height=%d bpp=%d refs=%d" % (ty, w, h, bpp, (len(body) - 16) // 4)
    elif name == "MFNDUMP" and len(body) >= 28:
        v = struct.unpack_from("<7I", body)
        line += " shmid=%d width=%d height=%d bpp=%d off=%d num_mfn=%d domid=%d mfns=%d" % (v + ((len(body) - 28) // 4,))
    elif name == "CLIPBOARD_DATA_IMAGE" and len(body) >= 8:
        line += " width=%d height=%d pixel_bytes=%d" % (struct.unpack_from("<II", body) + (len(body) - 8,))
    elif name in ("WMNAME", "WMCLASS", "CLIPBOARD_DATA"):
        line += " data=%r" % body[:48]
    elif body:
        line += " body=%s" % body[:32].hex()
    if len(body) < ln:
        line += "  [body truncated: %d of %d bytes present]" % (len(body), ln)
    out.append(line)


def main():
    args = sys.argv[1:]
    agent = "--agent" in args
    if agent:
        args.remove("--agent")
    vout = None
    if "--vchan" in args:
        i = args.index("--vchan")
        vout = args[i + 1]
        del args[i:i + 2]
    data = open(args[0], "rb").read()
    ops = AGENT_OPS if agent else GUID_OPS
    prefix = 20 if agent else 4
    stream = b""
    out = []
    first = True
    pending = b""
    for t, p in records(data):
        if t != 0:
            name = ops[t] if t < len(ops) else "op %d (ignored)" % t
            out.append("%s %s" % (name, p.hex() if p else ""))
            continue
        stream += p
        out.append("VCHAN %d bytes" % len(p))
        buf = pending + p
        if first and len(buf) >= prefix:
            ver = struct.unpack_from("<I", buf)[0]
            out.append("    protocol version %d.%d%s" % (ver >> 16, ver & 0xffff,
                       " + xconf %s" % (struct.unpack_from("<IIII", buf, 4),) if agent else ""))
            buf = buf[prefix:]
            first = False
        while len(buf) >= 12:
            ln = struct.unpack_from("<I", buf, 8)[0]
            if len(buf) - 12 < ln:
                break
            show_msg(buf[:12], buf[12:12 + ln], out)
            buf = buf[12 + ln:]
        pending = buf
        if pending:
            out.append("    (%d bytes continue in the next VCHAN record: %s)" % (len(pending), pending[:24].hex()))
    if pending and len(pending) >= 12:
        show_msg(pending[:12], pending[12:], out)
    print("\n".join(out))
    if vout:
        open(vout, "wb").write(stream)


if __name__ == "__main__":
    main()
