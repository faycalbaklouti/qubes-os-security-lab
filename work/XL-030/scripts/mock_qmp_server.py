#!/usr/bin/env python3
import argparse
import errno
import json
import os
import select
import socket
import sys
import time


GREETING = (
    '{"QMP":{"version":{"qemu":{"major":9,"minor":1,"micro":0}},'
    '"package":""}}\r\n'
).encode("ascii")


def recv_line(conn, buf, timeout=10.0):
    deadline = time.monotonic() + timeout
    while b"\n" not in buf:
        rem = deadline - time.monotonic()
        if rem <= 0:
            raise TimeoutError("timed out waiting for QMP client command")
        r, _, _ = select.select([conn], [], [], rem)
        if not r:
            raise TimeoutError("timed out waiting for QMP client command")
        chunk = conn.recv(4096)
        if not chunk:
            raise EOFError("client closed QMP socket")
        buf += chunk
    line, rest = buf.split(b"\n", 1)
    return line.decode("utf-8", errors="replace").strip(), rest


def stream_events(conn, duration, event_bytes, sndbuf):
    if sndbuf > 0:
        conn.setsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF, sndbuf)
    actual_sndbuf = conn.getsockopt(socket.SOL_SOCKET, socket.SO_SNDBUF)
    conn.setblocking(False)

    reps = max(1, 4096 // len(event_bytes))
    chunk = event_bytes * reps
    chunk_len = len(chunk)

    start = time.monotonic()
    end = start + duration
    next_log = start + 1.0
    total_bytes = 0
    last_log_bytes = 0
    pending = b""

    print(
        f"SERVER_STREAM_START duration={duration:.1f}s event_len={len(event_bytes)} "
        f"req_sndbuf={sndbuf} actual_sndbuf={actual_sndbuf}",
        flush=True,
    )

    while True:
        now = time.monotonic()
        if now >= end:
            break
        if not pending:
            pending = chunk
        try:
            n = conn.send(pending)
            total_bytes += n
            pending = pending[n:]
        except BlockingIOError:
            rem = end - time.monotonic()
            if rem <= 0:
                break
            wait = min(0.05, rem)
            _, w, _ = select.select([], [conn], [], wait)
            if not w:
                pass
        except (BrokenPipeError, ConnectionResetError) as exc:
            print(f"SERVER_CLIENT_CLOSED at={time.monotonic() - start:.3f}s err={exc}", flush=True)
            break

        now = time.monotonic()
        if now >= next_log:
            delta_b = total_bytes - last_log_bytes
            ev_total = total_bytes // len(event_bytes)
            ev_delta = delta_b // len(event_bytes)
            print(
                f"SERVER_TICK t={now - start:.2f}s bytes_total={total_bytes} "
                f"events_total={ev_total} delta_events={ev_delta}",
                flush=True,
            )
            last_log_bytes = total_bytes
            next_log += 1.0

    rem_in_frame = total_bytes % len(event_bytes)
    if rem_in_frame:
        tail = event_bytes[rem_in_frame:]
        conn.settimeout(10.0)
        try:
            conn.sendall(tail)
            total_bytes += len(tail)
        except OSError:
            pass

    elapsed = time.monotonic() - start
    print(
        f"SERVER_STREAM_STOP elapsed={elapsed:.3f}s bytes_total={total_bytes} "
        f"events_total={total_bytes // len(event_bytes)}",
        flush=True,
    )
    return total_bytes


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--socket", required=True)
    ap.add_argument(
        "--mode",
        choices=["normal", "silent", "stream", "pre-greeting"],
        required=True,
    )
    ap.add_argument("--duration", type=float, default=20.0)
    ap.add_argument("--hold-after", type=float, default=25.0)
    ap.add_argument("--sndbuf", type=int, default=4096)
    ap.add_argument("--event", default='{"event":"X"}\r\n')
    ap.add_argument("--ready-file", default="")
    args = ap.parse_args()

    if os.path.exists(args.socket):
        os.unlink(args.socket)

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(args.socket)
    os.chmod(args.socket, 0o755)
    srv.listen(5)

    if args.ready_file:
        with open(args.ready_file, "w") as f:
            f.write("ready\n")
    print(f"SERVER_LISTENING socket={args.socket} mode={args.mode}", flush=True)

    srv.settimeout(30.0)
    conn, _ = srv.accept()
    t_accept = time.monotonic()
    print(f"SERVER_ACCEPTED mode={args.mode}", flush=True)

    try:
        if args.mode == "pre-greeting":
            stream_events(
                conn, args.duration, args.event.encode("ascii"), args.sndbuf
            )
            conn.setblocking(False)
            deadline = time.monotonic() + args.hold_after
            while time.monotonic() < deadline:
                r, _, _ = select.select([conn], [], [], 0.2)
                if r:
                    data = conn.recv(4096)
                    if not data:
                        print(
                            f"SERVER_PEER_EOF elapsed={time.monotonic() - t_accept:.3f}s",
                            flush=True,
                        )
                        break
            return

        conn.sendall(GREETING)
        buf = b""
        line1, buf = recv_line(conn, buf)
        msg1 = json.loads(line1)
        print(f"SERVER_RX_CAP cmd={msg1.get('execute')} id={msg1.get('id')}", flush=True)
        resp1 = json.dumps({"return": {}, "id": msg1["id"]}) + "\r\n"
        conn.sendall(resp1.encode("ascii"))

        line2, buf = recv_line(conn, buf)
        msg2 = json.loads(line2)
        print(f"SERVER_RX_CMD cmd={msg2.get('execute')} id={msg2.get('id')}", flush=True)

        if args.mode == "normal":
            resp2 = (
                json.dumps(
                    {
                        "return": [
                            {
                                "cpu-index": 0,
                                "arch": "x86",
                                "target": "i386",
                                "thread-id": 1000,
                            }
                        ],
                        "id": msg2["id"],
                    }
                )
                + "\r\n"
            )
            conn.sendall(resp2.encode("ascii"))
            time.sleep(0.5)
        elif args.mode == "silent":
            print(f"SERVER_SILENT_HOLD hold={args.hold_after:.1f}s", flush=True)
            conn.setblocking(False)
            deadline = time.monotonic() + args.hold_after
            while time.monotonic() < deadline:
                r, _, _ = select.select([conn], [], [], 0.2)
                if r:
                    data = conn.recv(4096)
                    if not data:
                        print(
                            f"SERVER_PEER_EOF elapsed={time.monotonic() - t_accept:.3f}s",
                            flush=True,
                        )
                        break
        elif args.mode == "stream":
            stream_events(
                conn, args.duration, args.event.encode("ascii"), args.sndbuf
            )
            conn.setblocking(False)
            deadline = time.monotonic() + args.hold_after
            while time.monotonic() < deadline:
                r, _, _ = select.select([conn], [], [], 0.2)
                if r:
                    data = conn.recv(4096)
                    if not data:
                        print(
                            f"SERVER_PEER_EOF elapsed={time.monotonic() - t_accept:.3f}s",
                            flush=True,
                        )
                        break
    finally:
        try:
            conn.close()
        except OSError:
            pass
        try:
            srv.close()
        except OSError:
            pass


if __name__ == "__main__":
    main()
