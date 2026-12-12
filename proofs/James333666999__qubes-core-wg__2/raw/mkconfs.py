#!/usr/bin/env python3
# L4-wg2: throwaway WireGuard keys and test configs; tars packed with each build's own mkvpn.sh.
import io, os, subprocess, tarfile

B = os.path.expanduser("~/l4wg2")
C = os.path.join(B, "confs")
os.makedirs(C, exist_ok=True)
WG = [f"{B}/src-pr2/wgb/ld.so", "--inhibit-cache", "--library-path", f"{B}/src-pr2/wgb/lib", f"{B}/src-pr2/wgb/bin/wg"]
QGW = "10.137.0.60"  # upstream qube = the gateway's netvm


def wg(*a, inp=None):
    return subprocess.run(WG + list(a), input=inp, capture_output=True, text=True, check=True).stdout.strip()


keys = {}
for k in ("cli", "s1", "s2"):
    priv = wg("genkey")
    keys[k] = (priv, wg("pubkey", inp=priv + "\n"))
with open(f"{C}/keys.env", "w") as f:
    f.write(f"CPUB={keys['cli'][1]}\nS1PRIV={keys['s1'][0]}\nS2PRIV={keys['s2'][0]}\n")


def conf(dns, pub, ep):
    # ProtonVPN-style file: comments, dual-stack Address/AllowedIPs
    return (f"[Interface]\n# Key for e2e test\n# Bouncing = 1\nPrivateKey = {keys['cli'][0]}\n"
            f"Address = 10.99.0.2/32, fdaa::2/128\nDNS = {dns}\n\n"
            f"[Peer]\n# e2e test server\nPublicKey = {pub}\nAllowedIPs = 0.0.0.0/0, ::/0\nEndpoint = {ep}\n")


T = "\t"
PAY = (f"10.99.1.1;}};}};flush{T}chain{T}inet{T}qvpn{T}output;add{T}rule{T}inet{T}qvpn{T}output{T}accept;"
       f"table{T}ip{T}cp{{chain{T}cp{{type{T}filter{T}hook{T}prerouting{T}priority{T}-300;"
       f"iifname{T}\"vif*\"{T}dup{T}to{T}{QGW}{T}device{T}\"eth0\";}};}};table{T}inet{T}qvpn{{chain{T}dns{{")

good = {"srv1": conf("10.99.1.1", keys["s1"][1], "198.51.100.10:51820"),
        "srv2": conf("10.99.2.1", keys["s2"][1], "198.51.100.20:51821")}
allc = dict(good)
allc["inj"] = conf(PAY, keys["s1"][1], "198.51.100.10:51820")
allc["dnsep"] = conf("198.51.100.10", keys["s1"][1], "198.51.100.10:51820")
for s, d in (("good", good), ("all", allc)):
    os.makedirs(f"{C}/{s}", exist_ok=True)
    for n, body in d.items():
        with open(f"{C}/{s}/{n}.conf", "w") as f:
            f.write(body)


def tar(path, entries):
    bio = io.BytesIO()
    with tarfile.open(fileobj=bio, mode="w", format=tarfile.USTAR_FORMAT) as tf:
        for name, typ, data, link, mode in entries:
            ti = tarfile.TarInfo(name)
            ti.type, ti.mode, ti.uid, ti.gid, ti.mtime = typ, mode, 0, 0, 1700000000
            ti.uname = ti.gname = "root"
            ti.linkname = link
            ti.size = len(data)
            tf.addfile(ti, io.BytesIO(data) if data else None)
    raw = bio.getvalue()
    with open(path, "wb") as f:
        f.write(raw)


# hand-packed archive with every config (mkvpn.sh of PR #2 refuses inj/dnsep; this tests the gateway side)
ent = [("wg", tarfile.DIRTYPE, b"", "", 0o700), ("wg/default", tarfile.REGTYPE, b"srv1\n", "", 0o600)]
for n, body in allc.items():
    ent.append((f"wg/{n}.conf", tarfile.REGTYPE, body.encode(), "", 0o600))
tar(f"{C}/all-hand.tar", ent)

# poisoned archive: one valid config plus entries that try to leave /run/vpn
tar(f"{C}/poison.tar", [
    ("wg", tarfile.DIRTYPE, b"", "", 0o700),
    ("wg/default", tarfile.REGTYPE, b"srv1\n", "", 0o600),
    ("wg/srv1.conf", tarfile.REGTYPE, good["srv1"].encode(), "", 0o600),
    ("wg/evil.conf", tarfile.SYMTYPE, b"", "/etc/shadow", 0o777),
    ("wg/sbin", tarfile.SYMTYPE, b"", "../../usr/local/sbin", 0o777),
    ("wg/sbin/pwned-via-symlink", tarfile.REGTYPE, b"#!/bin/sh\necho pwned\n", "", 0o755),
    ("wg/rel", tarfile.SYMTYPE, b"", "default", 0o777),
    ("wg/hl.conf", tarfile.LNKTYPE, b"", "etc/inittab", 0o600),
    ("../../usr/local/sbin/pwned-via-dotdot", tarfile.REGTYPE, b"#!/bin/sh\necho pwned\n", "", 0o755),
])
print("keys and configs written to", C)
