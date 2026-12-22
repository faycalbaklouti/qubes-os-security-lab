#!/usr/bin/env python3
import json
import os
import socket
import sys
import time


def send_json(conn, obj):
    data = (json.dumps(obj) + "\r\n").encode()
    conn.sendall(data)


def main():
    if len(sys.argv) < 4:
        print("usage: qmp_stubdom.py <sock_path> <devid> <mode>", file=sys.stderr)
        sys.exit(2)

    sock_path = sys.argv[1]
    devid = int(sys.argv[2])
    mode = sys.argv[3]
    delay_sec = float(sys.argv[4]) if len(sys.argv) > 4 else 37.0

    if os.path.exists(sock_path):
        os.unlink(sock_path)

    srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
    srv.bind(sock_path)
    os.chmod(sock_path, 0o600)
    srv.listen(4)
    print(f"QMP_READY sock={sock_path} devid={devid} mode={mode}", flush=True)

    srv.settimeout(90.0)
    conn, _ = srv.accept()
    print("QMP_ACCEPTED", flush=True)

    send_json(conn, {
        "QMP": {
            "version": {
                "qemu": {"micro": 0, "minor": 1, "major": 9},
                "package": "xl027n-test-stubdom",
            },
            "capabilities": [],
        }
    })

    buf = b""
    query_fdsets_count = 0
    while True:
        chunk = conn.recv(4096)
        if not chunk:
            print("QMP_PEER_CLOSED", flush=True)
            break
        buf += chunk
        while b"\n" in buf:
            line, buf = buf.split(b"\n", 1)
            line = line.strip()
            if not line:
                continue
            msg = json.loads(line.decode())
            cmd = msg.get("execute")
            mid = msg.get("id")
            print(f"QMP_RX cmd={cmd} id={mid} args={msg.get('arguments')}", flush=True)

            if cmd == "qmp_capabilities":
                send_json(conn, {"return": {}, "id": mid})
            elif cmd == "query-version":
                send_json(conn, {
                    "return": {
                        "qemu": {"micro": 0, "minor": 1, "major": 9},
                        "package": "xl027n-test-stubdom",
                    },
                    "id": mid,
                })
            elif cmd == "eject":
                send_json(conn, {"return": {}, "id": mid})
            elif cmd == "query-fdsets":
                query_fdsets_count += 1
                fdset_id = 1 if query_fdsets_count == 1 else 2
                send_json(conn, {
                    "return": [{
                        "fdset-id": fdset_id,
                        "fds": [{"fd": 30 + fdset_id, "opaque": f"stub-devid:{devid}"}],
                    }],
                    "id": mid,
                })
            elif cmd == "remove-fd":
                if mode == "timeout-40s":
                    print(f"QMP_SLEEPING delay={delay_sec}s before remove-fd reply", flush=True)
                    time.sleep(delay_sec)
                    send_json(conn, {"return": {}, "id": mid})
                    print("QMP_SENT_REMOVE_FD_KEEPING_OPEN", flush=True)
                elif mode == "qmp-disconnect":
                    send_json(conn, {"return": {}, "id": mid})
                    print("QMP_SENT_REMOVE_FD_WILL_CLOSE", flush=True)
                    time.sleep(0.3)
                    print("QMP_CLOSING_NOW", flush=True)
                    conn.close()
                    srv.close()
                    return
                else:
                    send_json(conn, {"return": {}, "id": mid})
            elif cmd in ("blockdev-change-medium", "change"):
                send_json(conn, {"return": {}, "id": mid})
                print("QMP_CHANGE_DONE", flush=True)
            else:
                send_json(conn, {"return": {}, "id": mid})

    conn.close()
    srv.close()


if __name__ == "__main__":
    main()
