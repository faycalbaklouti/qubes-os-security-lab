#!/usr/bin/env python3
import argparse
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


def recv_line(conn, buf, timeout=15.0):
    deadline = time.monotonic() + timeout
    while b"\n" not in buf:
        rem = deadline - time.monotonic()
        if rem <= 0:
            raise TimeoutError("timed out waiting for QMP command")
        r, _, _ = select.select([conn], [], [], rem)
        if not r:
            raise TimeoutError("timed out waiting for QMP command")
        chunk = conn.recv(4096)
        if not chunk:
            raise EOFError("client closed QMP socket")
        buf += chunk
    line, rest = buf.split(b"\n", 1)
    return line.decode("utf-8", errors="replace").strip(), rest


def send_all_logged(conn, data):
    t0 = time.monotonic()
    view = memoryview(data)
    sent = 0
    total = len(data)
    while sent < total:
        n = conn.send(view[sent:sent + 65536])
        if n <= 0:
            raise BrokenPipeError("short send")
        sent += n
    return time.monotonic() - t0, sent


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--socket", required=True)
    ap.add_argument("--mode", choices=["normal", "silent", "single-msg", "multi-event"], required=True)
    ap.add_argument("--elements", type=int, default=65536)
    ap.add_argument("--total-bytes", type=int, default=131072)
    ap.add_argument("--send-reply", action="store_true")
    ap.add_argument("--hold-after", type=float, default=20.0)
    ap.add_argument("--ready-file", required=True)
    args = ap.parse_args()

    payload = b""
    event_count = 0
    if args.mode == "single-msg":
        body = '{"event":"X","data":[' + ",".join(["0"] * args.elements) + "]}\r\n"
        payload = body.encode("ascii")
        event_count = 1
    elif args.mode == "multi-event":
        ev = b'{"event":"X"}\r\n'
        event_count = args.total_bytes // len(ev)
        payload = ev * event_count

    if os.path.exists(args.socket):
        os.unlink(args.socket)
    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(args.socket)
    srv.listen(4)
    os.chmod(args.socket, 0o666)

    with open(args.ready_file, "w") as f:
        f.write("ready\n")

    print(
        f"SERVER_READY mode={args.mode} elements={args.elements} "
        f"payload_bytes={len(payload)} event_count={event_count} send_reply={args.send_reply}",
        flush=True,
    )

    srv.settimeout(30.0)
    conn, _ = srv.accept()
    conn.settimeout(600.0)
    t_conn = time.monotonic()
    buf = b""

    try:
        conn.sendall(GREETING)
        cmd1, buf = recv_line(conn, buf)
        print(f"SERVER_CMD1={cmd1}", flush=True)
        id1 = json.loads(cmd1).get("id")
        conn.sendall(json.dumps({"return": {}, "id": id1}).encode("ascii") + b"\r\n")

        cmd2, buf = recv_line(conn, buf)
        print(f"SERVER_CMD2={cmd2}", flush=True)
        id2 = json.loads(cmd2).get("id")
        reply2 = json.dumps({
            "return": [{"cpu-index": 0, "qom-path": "/machine/unattached/device[0]", "thread-id": 1}],
            "id": id2,
        }).encode("ascii") + b"\r\n"

        if args.mode == "normal":
            conn.sendall(reply2)
            print("SERVER_SENT_NORMAL_REPLY", flush=True)
        elif args.mode == "silent":
            print(f"SERVER_SILENT hold={args.hold_after}s", flush=True)
            time.sleep(args.hold_after)
        else:
            dt_send, n_sent = send_all_logged(conn, payload)
            print(
                f"SERVER_SENT_PAYLOAD bytes={n_sent} events={event_count} send_s={dt_send:.3f}",
                flush=True,
            )
            if args.send_reply:
                conn.sendall(reply2)
                print("SERVER_SENT_REPLY_AFTER_PAYLOAD", flush=True)
            else:
                print(f"SERVER_NO_REPLY hold={args.hold_after}s", flush=True)
                time.sleep(args.hold_after)

        conn.settimeout(args.hold_after)
        try:
            while conn.recv(1024):
                pass
        except (TimeoutError, OSError):
            pass
    except Exception as exc:
        print(f"SERVER_EXC at={time.monotonic() - t_conn:.3f}s err={exc}", flush=True)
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
