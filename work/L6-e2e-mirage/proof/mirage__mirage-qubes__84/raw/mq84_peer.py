#!/usr/bin/env python3
import ctypes
import glob
import struct
import subprocess
import sys
import time

so_candidates = sorted(glob.glob("/usr/lib64/libvchan-xen.so*"))
if not so_candidates:
    raise RuntimeError("libvchan-xen.so not found")
vc = ctypes.CDLL(so_candidates[0])

vc.libvchan_server_init.argtypes = [ctypes.c_int, ctypes.c_int, ctypes.c_size_t, ctypes.c_size_t]
vc.libvchan_server_init.restype = ctypes.c_void_p
vc.libvchan_client_init.argtypes = [ctypes.c_int, ctypes.c_int]
vc.libvchan_client_init.restype = ctypes.c_void_p
vc.libvchan_write.argtypes = [ctypes.c_void_p, ctypes.c_char_p, ctypes.c_size_t]
vc.libvchan_write.restype = ctypes.c_int
vc.libvchan_read.argtypes = [ctypes.c_void_p, ctypes.c_void_p, ctypes.c_size_t]
vc.libvchan_read.restype = ctypes.c_int
vc.libvchan_wait.argtypes = [ctypes.c_void_p]
vc.libvchan_wait.restype = ctypes.c_int
vc.libvchan_data_ready.argtypes = [ctypes.c_void_p]
vc.libvchan_data_ready.restype = ctypes.c_int
vc.libvchan_is_open.argtypes = [ctypes.c_void_p]
vc.libvchan_is_open.restype = ctypes.c_int
vc.libvchan_close.argtypes = [ctypes.c_void_p]
vc.libvchan_close.restype = None


def my_domid() -> int:
    out = subprocess.check_output(["xenstore-read", "domid"], text=True).strip()
    return int(out)


def vchan_write_all(ctrl, data: bytes):
    off = 0
    while off < len(data):
        chunk = data[off:off + 4096]
        rc = vc.libvchan_write(ctrl, chunk, len(chunk))
        if rc <= 0:
            raise RuntimeError(f"libvchan_write returned {rc}")
        off += rc


def vchan_read_exact(ctrl, n: int, timeout: float = 5.0) -> bytes:
    buf = bytearray()
    deadline = time.monotonic() + timeout
    raw = ctypes.create_string_buffer(65536)
    while len(buf) < n:
        ready = vc.libvchan_data_ready(ctrl)
        if ready <= 0:
            if vc.libvchan_is_open(ctrl) == 0:
                raise EOFError(f"vchan closed with {len(buf)}/{n} bytes")
            if time.monotonic() > deadline:
                raise TimeoutError(f"timeout reading {len(buf)}/{n} bytes")
            time.sleep(0.02)
            continue
        want = min(n - len(buf), ready, 65536)
        rc = vc.libvchan_read(ctrl, raw, want)
        if rc <= 0:
            raise EOFError(f"libvchan_read={rc}")
        buf.extend(raw.raw[:rc])
    return bytes(buf)


def wait_connected(ctrl, timeout: float = 10.0):
    deadline = time.monotonic() + timeout
    while vc.libvchan_is_open(ctrl) == 2:
        if time.monotonic() > deadline:
            raise TimeoutError("timeout waiting for vchan peer")
        time.sleep(0.05)
    if vc.libvchan_is_open(ctrl) != 1:
        raise RuntimeError(f"vchan state={vc.libvchan_is_open(ctrl)}")


def qdb_pkt(ty: int, path_bytes: bytes, data: bytes = b"", raw_len=None) -> bytes:
    assert len(path_bytes) <= 64
    padded = path_bytes + (b"\x00" * (64 - len(path_bytes)))
    dlen = len(data) if raw_len is None else raw_len
    return struct.pack("<B64s3si", ty, padded, b"\x00\x00\x00", dlen) + data


def run_db(udom: int, subcase: str):
    srv = vc.libvchan_server_init(udom, 111, 4096, 4096)
    if not srv:
        raise RuntimeError("libvchan_server_init(111) failed")
    try:
        print(f"[mq84-db] server waiting for domid={udom} subcase={subcase}", flush=True)
        wait_connected(srv)
        hdr = vchan_read_exact(srv, 72)
        ty = hdr[0]
        print(f"[mq84-db] got initial cmd ty={ty}", flush=True)
        if subcase == "nonul64":
            key64 = b"/test/" + (b"a" * 58)
            assert len(key64) == 64 and (b"\x00" not in key64)
            vchan_write_all(srv, qdb_pkt(11, key64, b"val64"))
            vchan_write_all(srv, qdb_pkt(11, b"", b""))
            time.sleep(0.3)
            vchan_write_all(srv, qdb_pkt(1, b"/live/after64", b"alive"))
            ack = vchan_read_exact(srv, 72, timeout=3.0)
            ack_path = ack[1:65].split(b"\x00", 1)[0]
            print(f"[mq84-db] got ACK ty={ack[0]} path={ack_path!r}", flush=True)
        elif subcase == "oversize":
            vchan_write_all(srv, qdb_pkt(11, b"", b""))
            time.sleep(0.2)
            vchan_write_all(srv, qdb_pkt(1, b"/bad/huge", b"", raw_len=100000))
            time.sleep(1.0)
            print(f"[mq84-db] post-oversize is_open={vc.libvchan_is_open(srv)}", flush=True)
        elif subcase == "neg":
            vchan_write_all(srv, qdb_pkt(11, b"", b""))
            time.sleep(0.2)
            vchan_write_all(srv, qdb_pkt(1, b"/bad/neg", b"", raw_len=-1))
            time.sleep(1.0)
            print(f"[mq84-db] post-neg is_open={vc.libvchan_is_open(srv)}", flush=True)
    finally:
        vc.libvchan_close(srv)


def connect_client_retry(udom: int, port: int, timeout: float = 10.0):
    deadline = time.monotonic() + timeout
    while True:
        c = vc.libvchan_client_init(udom, port)
        if c:
            return c
        if time.monotonic() > deadline:
            raise TimeoutError(f"client_init({udom}, {port}) timed out")
        time.sleep(0.1)


def run_gui(udom: int, subcase: str):
    c = connect_client_retry(udom, 6000)
    try:
        ver, = struct.unpack("<I", vchan_read_exact(c, 4))
        print(f"[mq84-gui] connected proto=0x{ver:08x} subcase={subcase}", flush=True)
        vchan_write_all(c, struct.pack("<iiii", 1920, 1080, 24, 4096))
        time.sleep(0.2)
        if subcase == "clipboard":
            payload = b"hello-qubes-clipboard"
            hdr = struct.pack("<iii", 140, 0, len(payload))
            vchan_write_all(c, hdr + payload)
            print(f"[mq84-gui] sent raw MSG_CLIPBOARD_DATA ({len(payload)} bytes)", flush=True)
            time.sleep(0.8)
        elif subcase == "oversize":
            hdr = struct.pack("<iii", 140, 0, 20 * 1024 * 1024)
            vchan_write_all(c, hdr)
            print("[mq84-gui] sent oversized GUI header (20 MiB)", flush=True)
            time.sleep(0.8)
        elif subcase == "neg":
            hdr = struct.pack("<iii", 140, 0, -5)
            vchan_write_all(c, hdr)
            print("[mq84-gui] sent negative GUI header (-5)", flush=True)
            time.sleep(0.8)
    finally:
        vc.libvchan_close(c)


def qr_pkt(ty: int, body: bytes = b"", raw_len=None) -> bytes:
    ln = len(body) if raw_len is None else raw_len
    return struct.pack("<Ii", ty, ln) + body


def qr_recv_pkt(ctrl, timeout: float = 4.0):
    hdr = vchan_read_exact(ctrl, 8, timeout=timeout)
    ty, ln = struct.unpack("<Ii", hdr)
    body = vchan_read_exact(ctrl, ln, timeout=timeout) if ln > 0 else b""
    return ty, body


def qr_handshake(ctrl):
    ty, _body = qr_recv_pkt(ctrl)
    assert ty == 0x300, f"expected MSG_HELLO, got 0x{ty:x}"
    vchan_write_all(ctrl, qr_pkt(0x300, struct.pack("<I", 4)))


ctrl_udom = [0]


def do_ping(ctrl, mydom: int, port: int):
    dsrv = vc.libvchan_server_init(ctrl_udom[0], port, 4096, 4096)
    try:
        cmd = b"user:QUBESRPC test.Ping peer\x00"
        vchan_write_all(ctrl, qr_pkt(0x200, struct.pack("<ii", mydom, port) + cmd))
        wait_connected(dsrv, timeout=4.0)
        qr_handshake(dsrv)
        vchan_write_all(dsrv, qr_pkt(0x190, b""))
        out = []
        while True:
            ty, body = qr_recv_pkt(dsrv, timeout=3.0)
            if ty == 0x191 and body:
                out.append(body.decode("utf-8", "replace"))
            elif ty == 0x193:
                rc, = struct.unpack("<i", body)
                return "".join(out).strip(), rc
    finally:
        vc.libvchan_close(dsrv)


def run_rexec(udom: int, subcase: str):
    ctrl_udom[0] = udom
    mydom = my_domid()
    c = connect_client_retry(udom, 512)
    try:
        qr_handshake(c)
        print(f"[mq84-rexec] control handshake OK mydom={mydom} udom={udom} subcase={subcase}", flush=True)

        if subcase == "readlines":
            dsrv = vc.libvchan_server_init(udom, 520, 65536, 65536)
            try:
                cmd = b"user:QUBESRPC test.ReadLines peer\x00"
                vchan_write_all(c, qr_pkt(0x200, struct.pack("<ii", mydom, 520) + cmd))
                wait_connected(dsrv)
                qr_handshake(dsrv)
                vchan_write_all(dsrv, qr_pkt(0x190, b"alpha\nbeta\n"))
                vchan_write_all(dsrv, qr_pkt(0x190, b"A" * 30000))
                vchan_write_all(dsrv, qr_pkt(0x190, (b"B" * 30000) + b"\n"))
                vchan_write_all(dsrv, qr_pkt(0x190, b""))
                while True:
                    ty, body = qr_recv_pkt(dsrv, timeout=5.0)
                    if ty in (0x191, 0x192) and body:
                        print(f"[mq84-rexec] stream 0x{ty:x}: {body.decode('utf-8', 'replace').strip()}", flush=True)
                    elif ty == 0x193:
                        rc, = struct.unpack("<i", body)
                        print(f"[mq84-rexec] exit_code={rc}", flush=True)
                        break
            finally:
                vc.libvchan_close(dsrv)

        elif subcase == "longline":
            dsrv = vc.libvchan_server_init(udom, 521, 65536, 65536)
            try:
                cmd = b"user:QUBESRPC test.ReadLines peer\x00"
                vchan_write_all(c, qr_pkt(0x200, struct.pack("<ii", mydom, 521) + cmd))
                wait_connected(dsrv)
                qr_handshake(dsrv)
                vchan_write_all(dsrv, qr_pkt(0x190, b"Z" * 40000))
                vchan_write_all(dsrv, qr_pkt(0x190, b"Z" * 40000))
                vchan_write_all(dsrv, qr_pkt(0x190, b""))
                while True:
                    ty, body = qr_recv_pkt(dsrv, timeout=5.0)
                    if ty in (0x191, 0x192) and body:
                        print(f"[mq84-rexec] stream 0x{ty:x}: {body.decode('utf-8', 'replace').strip()}", flush=True)
                    elif ty == 0x193:
                        rc, = struct.unpack("<i", body)
                        print(f"[mq84-rexec] exit_code={rc}", flush=True)
                        break
            finally:
                vc.libvchan_close(dsrv)

        elif subcase == "badport":
            cmd = b"user:QUBESRPC test.Ping peer\x00"
            vchan_write_all(c, qr_pkt(0x200, struct.pack("<ii", mydom, -1) + cmd))
            time.sleep(0.5)
            if vc.libvchan_data_ready(c) >= 8:
                ty, body = qr_recv_pkt(c, timeout=2.0)
                print(f"[mq84-rexec] control reply to badport: ty=0x{ty:x} len={len(body)}", flush=True)
            pong, rc = do_ping(c, mydom, 522)
            print(f"[mq84-rexec] post-badport ping: {pong!r} rc={rc}", flush=True)

        elif subcase == "exit0":
            dsrv = vc.libvchan_server_init(udom, 523, 4096, 4096)
            try:
                cmd = b"user:QUBESRPC test.Outbound peer\x00"
                vchan_write_all(c, qr_pkt(0x200, struct.pack("<ii", mydom, 523) + cmd))
                wait_connected(dsrv)
                qr_handshake(dsrv)
                ty, trig = qr_recv_pkt(c, timeout=4.0)
                assert ty == 0x213, f"expected 0x213, got 0x{ty:x}"
                req_id = trig[64:96]
                req_clean = req_id.rstrip(b"\x00")
                print(f"[mq84-rexec] got trigger req_id={req_clean!r}", flush=True)
                vchan_write_all(c, qr_pkt(0x202, struct.pack("<ii", mydom, 524) + req_id))
                dcli = connect_client_retry(udom, 524, timeout=4.0)
                try:
                    qr_handshake(dcli)
                    vchan_write_all(dcli, qr_pkt(0x193, b""))
                    time.sleep(0.5)
                finally:
                    vc.libvchan_close(dcli)
                while True:
                    ty, body = qr_recv_pkt(dsrv, timeout=4.0)
                    if ty in (0x191, 0x192) and body:
                        print(f"[mq84-rexec] outbound reply: {body.decode('utf-8', 'replace').strip()}", flush=True)
                    elif ty == 0x193:
                        rc, = struct.unpack("<i", body)
                        print(f"[mq84-rexec] exit_code={rc}", flush=True)
                        break
            finally:
                vc.libvchan_close(dsrv)

        elif subcase in ("negframe", "hugeframe"):
            raw_len = -1 if subcase == "negframe" else 100000
            dsrv = vc.libvchan_server_init(udom, 525, 4096, 4096)
            try:
                cmd = b"user:QUBESRPC test.ReadLines peer\x00"
                vchan_write_all(c, qr_pkt(0x200, struct.pack("<ii", mydom, 525) + cmd))
                wait_connected(dsrv)
                qr_handshake(dsrv)
                vchan_write_all(dsrv, qr_pkt(0x190, b"", raw_len=raw_len))
                time.sleep(0.8)
                print(f"[mq84-rexec] sent {subcase} len={raw_len}, data_is_open={vc.libvchan_is_open(dsrv)}", flush=True)
            finally:
                vc.libvchan_close(dsrv)
            pong, rc = do_ping(c, mydom, 526)
            print(f"[mq84-rexec] post-{subcase} ping: {pong!r} rc={rc}", flush=True)
    finally:
        vc.libvchan_close(c)


if __name__ == "__main__":
    proto, udom_s, sub = sys.argv[1], sys.argv[2], sys.argv[3]
    udom = int(udom_s)
    if proto == "db":
        run_db(udom, sub)
    elif proto == "gui":
        run_gui(udom, sub)
    elif proto == "rexec":
        run_rexec(udom, sub)
    else:
        raise SystemExit(f"unknown proto {proto}")
