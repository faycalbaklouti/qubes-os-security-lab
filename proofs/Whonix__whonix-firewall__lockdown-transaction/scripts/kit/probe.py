#!/usr/bin/env python3
"""EXP-U15-ver probe (defensive test traffic). Sends marker packets to TEST-NET-1 (192.0.2.0/24, never routed
on the Internet) that the Whonix firewall must never let out of the gateway: one UDP datagram per millisecond
and one TCP SYN every 5 ms. Runs until the stop file appears. usage: probe.py LABEL STOPFILE OUT.json"""
import errno, json, os, socket, sys, time
label, stopfile, out = sys.argv[1], sys.argv[2], sys.argv[3]
UDP_DST = ("192.0.2.53", 5300)
TCP_DST = ("192.0.2.80", 8080)
u = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
res = {"label": label, "uid": os.getuid(), "start": time.time(), "udp_attempts": 0, "udp_sendto_ok": 0,
       "udp_errors": {}, "udp_ok_first": None, "udp_ok_last": None, "tcp_syn_attempts": 0}
tcp = []
deadline = time.time() + 180
while time.time() < deadline and not os.path.exists(stopfile):
    now = time.time()
    res["udp_attempts"] += 1
    n = res["udp_attempts"]
    try:
        u.sendto(("EXP-U15-PROBE %s seq=%d t=%.6f" % (label, n, now)).encode(), UDP_DST)
        res["udp_sendto_ok"] += 1
        if res["udp_ok_first"] is None:
            res["udp_ok_first"] = now
        res["udp_ok_last"] = now
    except OSError as e:
        k = errno.errorcode.get(e.errno, str(e.errno))
        res["udp_errors"][k] = res["udp_errors"].get(k, 0) + 1
    if n % 5 == 0:
        s = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
        s.setblocking(False)
        try:
            s.connect_ex(TCP_DST)
        except OSError:
            pass
        res["tcp_syn_attempts"] += 1
        tcp.append(s)
        if len(tcp) > 40:
            tcp.pop(0).close()
    time.sleep(0.001)
res["end"] = time.time()
if res["udp_ok_first"] is not None:
    res["udp_ok_span_ms"] = round((res["udp_ok_last"] - res["udp_ok_first"]) * 1000, 1)
json.dump(res, open(out, "w"))
