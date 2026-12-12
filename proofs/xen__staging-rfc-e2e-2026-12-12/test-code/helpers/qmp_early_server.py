#!/usr/bin/env python3
import os, socket, sys, time

sock_path = sys.argv[1]
mode = sys.argv[2]  # "early_caps" or "early_dup"

if os.path.exists(sock_path):
    os.unlink(sock_path)

srv = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
srv.bind(sock_path)
srv.listen(1)
print(f"[qmp_early_server] listening on {sock_path} mode={mode}", flush=True)

conn, _ = srv.accept()
greeting = b'{"QMP":{"version":{"qemu":{"micro":2,"minor":0,"major":9},"package":""},"capabilities":[]}}\r\n'
# libxl__ev_qmp_init sets next_id = 0x786c7100 (2020372736) -> msg_id = 2020372736, qmp_capabilities ev->id = 2020372737
caps_reply = b'{"return":{},"id":2020372737}\r\n'
forged_dup = b'{"return":"FORGED_STALE_ID_REPLY","id":2020372737}\r\n'

if mode == "early_caps":
    # Send greeting + reply to qmp_capabilities BEFORE libxl has sent qmp_capabilities!
    conn.sendall(greeting + caps_reply)
    time.sleep(1.0)
elif mode == "early_dup":
    # Normal greeting -> read qmp_capabilities -> send BOTH caps_reply and a duplicate reply with id 2020372737
    # before libxl sends the user's query-status command (id 2020372736)!
    conn.sendall(greeting)
    data = conn.recv(4096)
    print(f"[qmp_early_server] recv1: {data!r}", flush=True)
    conn.sendall(caps_reply + forged_dup)
    time.sleep(1.0)

conn.close()
srv.close()
if os.path.exists(sock_path):
    os.unlink(sock_path)
