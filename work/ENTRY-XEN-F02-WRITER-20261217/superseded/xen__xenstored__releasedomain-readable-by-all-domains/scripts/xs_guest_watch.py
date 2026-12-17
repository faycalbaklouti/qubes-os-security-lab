import os, select, struct, sys, time

domids = sys.argv[1:]
stop_file = "/tmp/xs_stop"
if os.path.exists(stop_file):
    os.unlink(stop_file)

fd = os.open("/dev/xen/xenbus", os.O_RDWR)
req_id = 10

def read_msg():
    hdr = b""
    while len(hdr) < 16:
        c = os.read(fd, 16 - len(hdr))
        if not c:
            raise EOFError("xenbus EOF")
        hdr += c
    mtype, rid, tid, mlen = struct.unpack("<IIII", hdr)
    body = b""
    while len(body) < mlen:
        c = os.read(fd, mlen - len(body))
        if not c:
            raise EOFError("xenbus body EOF")
        body += c
    return mtype, rid, tid, body

def send_req(mtype, payload, label):
    global req_id
    req_id += 1
    rid_sent = req_id
    pkt = struct.pack("<IIII", mtype, rid_sent, 0, len(payload)) + payload
    os.write(fd, pkt)
    t_end = time.time() + 5.0
    while time.time() < t_end:
        r, _, _ = select.select([fd], [], [], 0.2)
        if not r:
            continue
        rt, rid, tid, body = read_msg()
        ts = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
        pretty = body.replace(b"\x00", b"|").decode("utf-8", "replace")
        print(f"{ts} [{label}] type={rt} rid={rid} body={pretty}", flush=True)
        if rt != 15 and rid == rid_sent:
            break

send_req(3, b"@releaseDomain\x00", "get_perms_release")
send_req(3, b"@introduceDomain\x00", "get_perms_introduce")
send_req(4, b"@releaseDomain\x00tok_plain\x00", "watch_plain")
send_req(4, b"@releaseDomain\x00tok_depth1\x001\x00", "watch_depth1")
for d in domids:
    send_req(4, f"@releaseDomain/{d}\x00tok_exact_{d}\x00".encode(), f"watch_exact_{d}")
send_req(4, b"@introduceDomain\x00tok_intro\x001\x00", "watch_intro_depth1")
print("READY_WATCHING", flush=True)

t_end = time.time() + 240.0
while time.time() < t_end and not os.path.exists(stop_file):
    r, _, _ = select.select([fd], [], [], 0.2)
    if not r:
        continue
    rt, rid, tid, body = read_msg()
    ts = time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    pretty = body.replace(b"\x00", b"|").decode("utf-8", "replace")
    print(f"{ts} [EVENT] type={rt} rid={rid} body={pretty}", flush=True)

print("WATCHER_DONE", flush=True)
