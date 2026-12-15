#!/usr/bin/python3
import json
import pathlib
import sys
import urllib.request

logs = pathlib.Path(sys.argv[1])
relay_cache = {}


def relays_at(ip):
    if ip not in relay_cache:
        url = f"https://onionoo.torproject.org/details?search={ip}&fields=nickname,or_addresses,running"
        with urllib.request.urlopen(url, timeout=40) as resp:
            data = json.load(resp)
        relay_cache[ip] = [(r["nickname"], r["or_addresses"]) for r in data.get("relays", [])]
    return relay_cache[ip]


COLUMNS = [
    ("gateway root UDP/DNS/TCP", ("gw_root_udp", "gw_root_dns", "gw_root_tcp")),
    ("gateway user UDP/DNS/TCP", ("gw_user_udp", "gw_user_dns", "gw_user_tcp")),
    ("workstation UDP/DNS/TCP/ICMP/UDP6", ("ws_udp", "ws_dns", "ws_tcp", "ws_icmp", "ws_udp6")),
    ("workstation source address seen", ("ws_src_any",)),
    ("proxy direct GET/CONNECT", ("proxy_direct_get", "proxy_direct_connect")),
    ("Tor TCP (sampled peers)", ("tor_tcp",)),
    ("heartbeat pings seen", ("heartbeat_out",)),
]

rows = []
checks = []
for f in sorted(logs.glob("[ABC][0-9]*.json")):
    d = json.loads(f.read_text())
    if "counts" not in d:
        continue
    c = d["counts"]
    other_relay, other_unknown = 0, 0
    for key, n in d["other_in"].items():
        dst = key.split(" > ")[1].split()[0]
        ip = dst.rsplit(".", 1)[0]
        found = relays_at(ip)
        checks.append(f"{d['arm']}: {key} x{n} -> {'relay ' + str(found[:3]) if found else 'NOT A TOR RELAY'}")
        if found:
            other_relay += n
        else:
            other_unknown += n
    cells = ["/".join(str(c[k]) for k in keys) for _, keys in COLUMNS]
    rows.append([d["arm"]] + cells + [f"{other_relay}/{other_unknown}", str(d.get("ws_tor_check", "-")).strip()[:60]])

header = ["arm"] + [name for name, _ in COLUMNS] + ["other: Tor relay/non-relay", "workstation Tor check"]
out = ["| " + " | ".join(header) + " |", "|" + "---|" * len(header)]
out += ["| " + " | ".join(r) + " |" for r in rows]
(logs / "arms-table.md").write_text("\n".join(out) + "\n")
(logs / "other-in-relay-check.txt").write_text("\n".join(checks) + "\n")
print("\n".join(out))
print("\n".join(checks))
