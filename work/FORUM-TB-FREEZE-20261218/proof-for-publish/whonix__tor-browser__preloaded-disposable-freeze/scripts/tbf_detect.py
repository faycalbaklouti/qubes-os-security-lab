#!/usr/bin/python3
"""Mechanical freeze check for Tor Browser inside a qube (run as root).

No third-party modules: it talks the X11 protocol directly over the local
socket. It prints one JSON line:

  main_thread: state, CPU share and voluntary/involuntary context switches of
               the browser's main thread over SAMPLE seconds (a pure userspace
               spin shows high CPU and no voluntary switches);
  ping:        whether the browser answered a _NET_WM_PING client message
               (GTK answers it from its main loop, so no answer means the main
               loop is not processing X events);
  repaint:     whether the browser repainted the area added by a resize.
"""
import json
import os
import socket
import struct
import sys
import time

SAMPLE = float(os.environ.get("SAMPLE", "5"))
SETTLE = float(os.environ.get("SETTLE", "0"))
WAIT_SDWDATE = float(os.environ.get("WAIT_SDWDATE", "0"))
WAIT_WINDOW = float(os.environ.get("WAIT_WINDOW", "60"))
PING_TIMEOUT = float(os.environ.get("PING_TIMEOUT", "5"))
CLK_TCK = os.sysconf("SC_CLK_TCK")
BROWSER_BIN = os.environ.get("BROWSER_BIN", "firefox.real").encode()


def browser_pids():
    out = []
    for d in os.listdir("/proc"):
        if not d.isdigit():
            continue
        try:
            cmd = open(f"/proc/{d}/cmdline", "rb").read().split(b"\0")
        except OSError:
            continue
        if cmd and cmd[0].endswith(BROWSER_BIN) and b"-contentproc" not in cmd:
            out.append(int(d))
    return sorted(out)


def clock_context(pid):
    import re
    import subprocess
    ctx = {}
    try:
        st = open(f"/proc/{pid}/stat").read()
        ctx["tb_start_uptime_s"] = round(int(st[st.rindex(")") + 2:].split()[19]) / CLK_TCK, 2)
    except (OSError, ValueError, IndexError):
        pass

    def journal(*args):
        return subprocess.run(["journalctl", "-b", "-o", "short-monotonic", "--no-pager", *args],
                              capture_output=True, text=True, timeout=20).stdout.splitlines()

    def mono(line):
        m = re.match(r"\[\s*([0-9.]+)\]", line)
        return float(m.group(1)) if m else None

    steps, old = [], None
    sdw_lines = journal("-u", "sdwdate")
    ctx["sdwdate_tail"] = [l[:170] for l in sdw_lines if "INFO" in l or "ERROR" in l][-5:]
    for line in sdw_lines:
        if "old_unixtime   " in line:
            old = float(line.split(":")[-1])
        elif "new_unixtime   " in line and old is not None:
            steps.append({"t": mono(line), "delta_s": round(float(line.split(":")[-1]) - old, 1)})
        elif "Instantly setting the time" in line and steps:
            steps[-1]["instant"] = True
    ctx["sdwdate"] = steps[-4:]
    for line in journal("-u", "bootclockrandomization"):
        if "Changed time from" in line:
            frm = re.search(r"\(([0-9.]+)\)", line)
            ctx["bootclock_from"] = float(frm.group(1)) if frm else None
        elif line.strip().endswith(").") and "to " in line and ctx.get("bootclock_from"):
            to = re.search(r"\(([0-9.]+)\)", line)
            if to:
                ctx["bootclock_delta_s"] = round(float(to.group(1)) - ctx.pop("bootclock_from"), 1)
    for line in journal("-u", "privleapd"):
        if "Watchdog timeout" in line:
            ctx["unpause_watchdog_t"] = mono(line)
    ctx["kernel_clock"] = [l[:170] for l in journal("-k")
                           if re.search(r"clocksource|tsc|soft lockup|rcu.*stall|hung_task", l, re.I)][-6:]
    try:
        ctx["clocksource"] = open("/sys/devices/system/clocksource/clocksource0/current_clocksource").read().strip()
    except OSError:
        pass
    try:
        ctx["xprobe"] = open("/tmp/tbf-xprobe.log").read().splitlines()[-30:]
    except OSError:
        pass
    import glob
    keep = re.compile(r"Screen|screen|monitor|Monitor|Resize|resize|Configure|configure|Size|size|scale")
    for path in sorted(glob.glob("/tmp/tb-moz.log*")):
        try:
            lines = [l[:220] for l in open(path, errors="replace") if keep.search(l)]
        except OSError:
            continue
        if lines:
            ctx.setdefault("mozlog", {})[path] = lines[:250]
    return ctx


def thread_sample(pid):
    def read():
        st = open(f"/proc/{pid}/task/{pid}/stat").read()
        rest = st[st.rindex(")") + 2:].split()
        state, utime, stime = rest[0], int(rest[11]), int(rest[12])
        vol = invol = None
        for line in open(f"/proc/{pid}/task/{pid}/status"):
            if line.startswith("voluntary_ctxt_switches"):
                vol = int(line.split()[1])
            elif line.startswith("nonvoluntary_ctxt_switches"):
                invol = int(line.split()[1])
        io = {}
        for line in open(f"/proc/{pid}/io"):
            k, v = line.split(":")
            io[k] = int(v)
        return state, utime + stime, vol, invol, io, time.monotonic()

    s1 = read()
    states = [s1[0]]
    t_end = time.monotonic() + SAMPLE
    while time.monotonic() < t_end:
        time.sleep(0.25)
        states.append(read()[0])
    s2 = read()
    dt = s2[5] - s1[5]
    return {
        "pid": pid,
        "state_samples": "".join(states),
        "cpu_pct": round(100.0 * (s2[1] - s1[1]) / CLK_TCK / dt, 1),
        "cpu_total_s": round(s2[1] / CLK_TCK, 1),
        "vol_cs_delta": s2[2] - s1[2],
        "invol_cs_delta": s2[3] - s1[3],
        "syscr_delta": s2[4]["syscr"] - s1[4]["syscr"],
        "syscw_delta": s2[4]["syscw"] - s1[4]["syscw"],
        "sample_s": round(dt, 2),
    }


class X11:
    def __init__(self, display=0):
        self.s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        self.s.connect(f"/tmp/.X11-unix/X{display}")
        self.seq = 0
        self.events = []
        name, data = self._cookie(display)
        req = struct.pack("<BxHHHHxx", 0x6C, 11, 0, len(name), len(data))
        req += name + b"\0" * (-len(name) % 4) + data + b"\0" * (-len(data) % 4)
        self.s.sendall(req)
        head = self._recv(8)
        status, _, _, _, extra = struct.unpack("<BBHHH", head)
        body = self._recv(extra * 4)
        if status != 1:
            raise RuntimeError("X connection refused: %r" % body[:80])
        (self.rid_base, self.rid_mask) = struct.unpack("<II", body[4:12])
        vlen, = struct.unpack("<H", body[16:18])
        nscreens, nformats = body[20], body[21]
        off = 32 + vlen + (-vlen % 4) + 8 * nformats
        self.root, = struct.unpack("<I", body[off:off + 4])

    @staticmethod
    def _cookie(display):
        path = os.environ.get("XAUTHORITY") or "/home/user/.Xauthority"
        try:
            data = open(path, "rb").read()
        except OSError:
            return b"", b""
        i = 0
        while i < len(data):
            vals = []
            i += 2
            for _ in range(4):
                n, = struct.unpack(">H", data[i:i + 2])
                vals.append(data[i + 2:i + 2 + n])
                i += 2 + n
            if vals[1] in (str(display).encode(), b"") and vals[2] == b"MIT-MAGIC-COOKIE-1":
                return vals[2], vals[3]
        return b"", b""

    def _recv(self, n):
        buf = b""
        while len(buf) < n:
            chunk = self.s.recv(n - len(buf))
            if not chunk:
                raise EOFError("X server closed the connection")
            buf += chunk
        return buf

    def _send(self, opcode, data1, payload):
        payload += b"\0" * (-len(payload) % 4)
        self.s.sendall(struct.pack("<BBH", opcode, data1, 1 + len(payload) // 4) + payload)
        self.seq = (self.seq + 1) & 0xFFFF
        return self.seq

    def _packet(self, timeout=None):
        self.s.settimeout(timeout)
        try:
            head = self._recv(32)
        finally:
            self.s.settimeout(None)
        if head[0] == 1:
            extra, = struct.unpack("<I", head[4:8])
            return head + self._recv(extra * 4)
        return head

    def _reply(self, seq):
        while True:
            pkt = self._packet()
            if pkt[0] == 0:
                raise RuntimeError("X error %d for request %d" % (pkt[1], pkt[10]))
            if pkt[0] == 1 and struct.unpack("<H", pkt[2:4])[0] == seq:
                return pkt
            self.events.append(pkt)

    def intern(self, name):
        n = name.encode()
        rep = self._reply(self._send(16, 0, struct.pack("<Hxx", len(n)) + n))
        return struct.unpack("<I", rep[8:12])[0]

    def children(self, win):
        rep = self._reply(self._send(15, 0, struct.pack("<I", win)))
        n, = struct.unpack("<H", rep[16:18])
        return list(struct.unpack("<%dI" % n, rep[32:32 + 4 * n]))

    def prop(self, win, atom, length=256):
        rep = self._reply(self._send(20, 0, struct.pack("<IIIII", win, atom, 0, 0, length)))
        fmt, = rep[1:2]
        nitems, = struct.unpack("<I", rep[16:20])
        size = nitems * (fmt // 8)
        return fmt, rep[32:32 + size]

    def attrs(self, win):
        rep = self._reply(self._send(3, 0, struct.pack("<I", win)))
        return {"map_state": rep[26], "override_redirect": rep[27]}

    def geometry(self, win):
        rep = self._reply(self._send(14, 0, struct.pack("<I", win)))
        x, y, w, h = struct.unpack("<hhHH", rep[12:20])
        return x, y, w, h

    def select_input(self, win, mask):
        self._send(2, 0, struct.pack("<III", win, 0x800, mask))

    def send_client_message(self, dest, propagate, mask, win, mtype, data):
        ev = struct.pack("<BBHII", 33, 32, 0, win, mtype) + struct.pack("<5I", *data)
        self._send(25, propagate, struct.pack("<II", dest, mask) + ev)

    def resize(self, win, w, h):
        self._send(12, 0, struct.pack("<IHxxII", win, 0x4 | 0x8, w, h))

    def image(self, win, x, y, w, h):
        rep = self._reply(self._send(73, 2, struct.pack("<IhhHHI", win, x, y, w, h, 0xFFFFFFFF)))
        return rep[32:]

    def sync(self):
        self._reply(self._send(43, 0, b""))  # GetInputFocus round trip

    def wait_event(self, pred, timeout):
        for i, ev in enumerate(self.events):
            if pred(ev):
                del self.events[i]
                return ev
        end = time.monotonic() + timeout
        while True:
            left = end - time.monotonic()
            if left <= 0:
                return None
            try:
                pkt = self._packet(left)
            except (socket.timeout, TimeoutError):
                return None
            if pred(pkt):
                return pkt
            self.events.append(pkt)


def png_b64(raw, w, h):
    import base64
    import zlib
    rows = b"".join(b"\0" + bytes(b for i in range(y * w * 4, (y + 1) * w * 4, 4)
                                       for b in (raw[i + 2], raw[i + 1], raw[i]))
                     for y in range(h))

    def chunk(kind, data):
        c = kind + data
        return struct.pack(">I", len(data)) + c + struct.pack(">I", zlib.crc32(c) & 0xFFFFFFFF)
    png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
           + chunk(b"IDAT", zlib.compress(rows, 6)) + chunk(b"IEND", b""))
    return base64.b64encode(png).decode()


def find_window(x, pids):
    a_pid, a_class = x.intern("_NET_WM_PID"), x.intern("WM_CLASS")
    best = None
    for w in x.children(x.root):
        try:
            if x.attrs(w)["map_state"] != 2:
                continue
            fmt, data = x.prop(w, a_pid)
            if fmt != 32 or not data or struct.unpack("<I", data[:4])[0] not in pids:
                continue
            _, cls = x.prop(w, a_class)
            geo = x.geometry(w)
        except RuntimeError:
            continue
        area = geo[2] * geo[3]
        if best is None or area > best[2]:
            best = (w, cls.replace(b"\0", b" ").decode(errors="replace").strip(), area, geo)
    return best


def main():
    res = {"t": time.time(), "boot_id": open("/proc/sys/kernel/random/boot_id").read().strip()}
    t0 = time.monotonic()
    pids, win, x = [], None, None
    while time.monotonic() - t0 < WAIT_WINDOW:
        pids = browser_pids()
        if pids:
            try:
                x = x or X11()
                win = find_window(x, pids)
            except (OSError, RuntimeError, EOFError) as e:
                res["x_error"] = str(e)
                x = None
            if win:
                break
        time.sleep(1)
    res["browser_pids"] = pids
    res["waited_s"] = round(time.monotonic() - t0, 1)
    if win and WAIT_SDWDATE:
        import subprocess
        t_w = time.monotonic()
        while time.monotonic() - t_w < WAIT_SDWDATE:
            out = subprocess.run(["journalctl", "-b", "-u", "sdwdate", "--no-pager", "--grep",
                                  "Time set using /bin/date"], capture_output=True, text=True).stdout
            if "Time set using" in out:
                break
            time.sleep(1)
        res["waited_sdwdate_s"] = round(time.monotonic() - t_w, 1)
    if win and SETTLE:
        time.sleep(SETTLE)
        win = find_window(x, pids) or win
    res["uptime_s"] = float(open("/proc/uptime").read().split()[0])
    if not pids:
        res["verdict"] = "no-browser"
        print(json.dumps(res))
        return
    res["main_thread"] = thread_sample(pids[0])
    try:
        res["clock"] = clock_context(pids[0])
    except Exception as e:
        res["clock"] = {"error": repr(e)}
    if not win:
        res["verdict"] = "no-window"
        print(json.dumps(res))
        return
    wid, cls, _, geo = win
    res["window"] = {"id": hex(wid), "class": cls, "geometry": geo}
    if geo[2] < 1000 or geo[3] < 700 or os.environ.get("SNAP"):
        try:
            res["window_png_b64"] = png_b64(x.image(wid, 0, 0, geo[2], geo[3]), geo[2], geo[3])
        except (RuntimeError, EOFError) as e:
            res["window_png_error"] = str(e)
    a_proto, a_ping = x.intern("WM_PROTOCOLS"), x.intern("_NET_WM_PING")
    x.select_input(x.root, 0x80000)  # SubstructureNotify
    x.sync()
    stamp = int(time.time()) & 0xFFFFFFFF
    x.send_client_message(wid, 0, 0, wid, a_proto, (a_ping, stamp, wid, 0, 0))
    t_ping = time.monotonic()

    def is_pong(ev):
        if ev[0] & 0x7F != 33:
            return False
        w, mtype = struct.unpack("<II", ev[4:12])
        d = struct.unpack("<5I", ev[12:32])
        return mtype == a_proto and d[0] == a_ping and d[1] == stamp and d[2] == wid

    pong = x.wait_event(is_pong, PING_TIMEOUT)
    res["ping"] = {"answered": pong is not None,
                   "rtt_ms": round(1000 * (time.monotonic() - t_ping)) if pong else None}
    _, _, w, h = geo
    nw, nh = w + 120, h
    x.resize(wid, nw, nh)
    x.sync()
    time.sleep(3)
    try:
        strip1 = x.image(wid, w + 10, 10, 100, min(200, nh - 20))
        time.sleep(2)
        strip2 = x.image(wid, w + 10, 10, 100, min(200, nh - 20))
        distinct = len(set(strip2[i:i + 4] for i in range(0, len(strip2), 4)))
        res["repaint"] = {"new_area_distinct_colours": distinct,
                          "changed_after_2s": strip1 != strip2,
                          "new_size": [nw, nh],
                          "geometry_after": x.geometry(wid)}
    except (RuntimeError, EOFError) as e:
        res["repaint"] = {"error": str(e)}
    mt = res["main_thread"]
    spin = mt["cpu_pct"] >= 30 and mt["vol_cs_delta"] <= 2
    if not res["ping"]["answered"] and spin:
        res["verdict"] = "frozen"
    elif res["ping"]["answered"]:
        res["verdict"] = "ok"
    else:
        res["verdict"] = "no-ping-no-spin"
    print(json.dumps(res))


if __name__ == "__main__":
    main()
