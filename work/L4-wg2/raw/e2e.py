#!/usr/bin/env python3
# L4-wg2 end-to-end run of James333666999/qubes-core-wg: stock bbcbd6f vs PR #2 a4e4b88.
# Usage (dom0): python3 e2e.py setup | run stock|pr2 | cleanup
import os, pty, random, select, subprocess, sys, time

D = "/root/e2e/L4-wg2"
UP, GW, CLI, CLI2 = "e2e-wg2-up", "e2e-wg2-gw", "e2e-wg2-cli", "e2e-wg2-cli2"
IP_UP, IP_GW, IP_CLI, IP_CLI2 = "10.137.0.60", "10.137.0.61", "10.137.0.62", "10.137.0.63"
KSRC = "/var/lib/qubes/vm-kernels/6.18.66-2.fc41"
WGEP = ("198.51.100.10:51820", "198.51.100.20:51821")


def sh(cmd, check=True, inp=None, timeout=180):
    p = subprocess.run(cmd, input=inp, stdout=subprocess.PIPE, stderr=subprocess.STDOUT, timeout=timeout)
    out = p.stdout.decode(errors="replace")
    if check and p.returncode:
        raise RuntimeError(f"{cmd} rc={p.returncode}\n{out}")
    return out


def qr(vm, script, timeout=120, check=True):
    return sh(["qvm-run", "--pass-io", "--no-gui", "-u", "root", vm, "bash -s"], check, script.encode(), timeout)


def say(s):
    print(f"\n=== {s} ===", flush=True)


def cmdline(c):
    print(f"$ {c}", flush=True)


def hvc(cmd, timeout=40):
    """Type a command on the gateway console (hvc0), return what it printed."""
    domid = sh(["xl", "domid", GW]).strip()
    mark = f"__E2E_{random.randint(10000, 99999)}__"
    m, s = pty.openpty()
    p = subprocess.Popen(["xl", "console", domid], stdin=s, stdout=s, stderr=s, close_fds=True)
    os.close(s)
    buf = b""
    try:
        time.sleep(0.3)
        os.write(m, b"\nstty cols 4000 2>/dev/null\n")
        time.sleep(0.5)
        while select.select([m], [], [], 0.2)[0]:
            os.read(m, 65536)
        os.write(m, f"{cmd}; echo {mark}:$?\n".encode())
        tok = f"\n{mark}:".encode()
        end = time.time() + timeout
        while time.time() < end:
            if select.select([m], [], [], 0.25)[0]:
                c = os.read(m, 65536)
                if not c:
                    break
                buf += c
                if tok in buf and b"\n" in buf.split(tok, 1)[1]:
                    break
        os.write(m, b"\x1d")
    finally:
        p.terminate()
        try:
            p.wait(timeout=2)
        except Exception:
            p.kill()
        os.close(m)
    txt = buf.decode(errors="replace").replace("\r", "")
    lines = txt.split("\n")
    # drop the echoed command line(s) up to the first newline after the typed text
    out = []
    started = False
    for ln in lines:
        if not started:
            if mark in ln and "echo" in ln:
                started = True
            continue
        if ln.startswith(mark + ":"):
            out.append(f"[exit {ln.split(':', 1)[1].strip()}]")
            break
        out.append(ln)
    if not started:
        out = lines
    return "\n".join(l for l in out if l.strip() and not l.strip().startswith("root@(none)"))


def gwcmd(c, timeout=40):
    cmdline(f"[gateway console] {c}")
    o = hvc(c, timeout)
    print(o, flush=True)
    return o


def cli(vm, script, label=None, timeout=120):
    if label:
        cmdline(f"[{vm}] {label}")
    o = qr(vm, script, timeout, check=False).rstrip()
    print(o, flush=True)
    return o


def cleanup():
    for vm in (CLI2, CLI, GW, UP):
        subprocess.run(["qvm-kill", vm], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(2)
    for vm in (CLI2, CLI, GW, UP):
        subprocess.run(["qvm-remove", "-f", vm], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    for v in ("stock", "pr2"):
        sh(["rm", "-rf", f"/var/lib/qubes/vm-kernels/e2e-wg2-{v}"], check=False)
    print("cleanup done:", sh(["qvm-ls", "--raw-list"]).split().__len__(), "qubes left;",
          [l for l in sh(["qvm-ls", "--raw-list"]).split() if l.startswith("e2e-wg2")], flush=True)


def setup():
    cleanup()
    for v in ("stock", "pr2"):
        k = f"/var/lib/qubes/vm-kernels/e2e-wg2-{v}"
        os.makedirs(k)
        for f in ("vmlinuz", "modules.img"):
            os.link(f"{KSRC}/{f}", f"{k}/{f}")
        sh(["cp", f"{D}/initramfs-{v}.gz", f"{k}/initramfs"])
    sh(["qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce", "--label", "red", UP])
    for p, v in (("netvm", ""), ("provides_network", "True"), ("ip", IP_UP), ("memory", "600"), ("maxmem", "0")):
        sh(["qvm-prefs", UP, p, v])
    sh(["qvm-create", "--class", "StandaloneVM", "--label", "green", GW])
    for p, v in (("virt_mode", "pvh"), ("memory", "256"), ("maxmem", "0"), ("kernel", "e2e-wg2-stock"),
                 ("netvm", UP), ("provides_network", "True"), ("ip", IP_GW), ("qrexec_timeout", "1")):
        sh(["qvm-prefs", GW, p, v])
    sh(["qvm-features", GW, "no-default-kernelopts", "1"])
    sh(["qvm-features", GW, "gui", ""])
    sh(["qvm-features", GW, "qrexec", ""])
    for vm, ip in ((CLI, IP_CLI), (CLI2, IP_CLI2)):
        sh(["qvm-create", "--class", "AppVM", "--template", "fedora-44-xfce", "--label", "yellow", vm])
        for p, v in (("netvm", GW), ("ip", ip), ("memory", "500"), ("maxmem", "0")):
            sh(["qvm-prefs", vm, p, v])
    print("created:", sh(["qvm-ls", "--raw-data", "--fields", "NAME,CLASS,IP,NETVM,VIRT_MODE"]).count("e2e-wg2"), "qubes")


UPSETUP = r"""
set -e
. /root/keys.env
W="/root/wgb/ld.so --inhibit-cache --library-path /root/wgb/lib /root/wgb/bin/wg"
umask 077
for a in 198.51.100.10 198.51.100.20 10.99.1.1 10.99.2.1 10.99.9.9; do ip addr add $a/32 dev lo 2>/dev/null || true; done
echo "$S1PRIV" > /root/s1; echo "$S2PRIV" > /root/s2
ip link del wgs1 2>/dev/null || true; ip link del wgs2 2>/dev/null || true
ip link add wgs1 type wireguard; $W set wgs1 listen-port 51820 private-key /root/s1 peer "$CPUB" allowed-ips 10.99.0.2/32
ip addr add 10.99.0.1/32 dev wgs1; ip link set wgs1 up
ip link add wgs2 type wireguard; $W set wgs2 listen-port 51821 private-key /root/s2 peer "$CPUB" allowed-ips 10.99.0.2/32
ip addr add 10.99.0.254/32 dev wgs2; ip link set wgs2 up
ip route replace 10.99.0.2/32 dev wgs1
sysctl -qw net.ipv4.conf.all.rp_filter=0 net.ipv4.conf.default.rp_filter=0
nft add rule ip qubes custom-input udp dport '{ 53, 9999, 51820, 51821 }' accept
nft add rule ip qubes custom-input tcp dport 8080 accept
nft add rule ip qubes custom-input iifname '"wgs*"' accept
nft insert rule ip qubes input iifname '"wgs*"' accept 2>/dev/null || true
mkdir -p /root/www; echo hello-through-the-tunnel > /root/www/index.html
cd /root; nohup python3 /root/responder.py > /root/resp.err 2>&1 < /dev/null &
nohup python3 -m http.server 8080 --bind 10.99.9.9 --directory /root/www > /root/http.log 2>&1 < /dev/null &
sleep 1; echo upstream ready: $($W show interfaces)
"""

RESPONDER = r"""
import select, socket, struct, time
spec = [("10.99.1.1", 53, b"FROM_VPN_DNS_1"), ("10.99.2.1", 53, b"FROM_VPN_DNS_2"), ("10.99.9.9", 9999, b"UDP9999_OK")]
socks = {}
for ip, port, tag in spec:
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind((ip, port)); socks[s] = (ip, port, tag)
log = open("/root/hits.log", "a", buffering=1)
def dns_answer(q):
    if len(q) < 17 or q[2] & 0x80 or struct.unpack("!H", q[4:6])[0] != 1: return None
    i = 12
    while i < len(q) and q[i]: i += q[i] + 1
    qend = i + 5
    if qend > len(q): return None
    qtype = struct.unpack("!H", q[i+1:i+3])[0]
    hdr = q[:2] + b"\x81\x80" + b"\x00\x01" + (b"\x00\x01" if qtype == 1 else b"\x00\x00") + b"\x00\x00\x00\x00"
    ans = b"\xc0\x0c\x00\x01\x00\x01\x00\x00\x00\x3c\x00\x04" + socket.inet_aton("10.99.9.9") if qtype == 1 else b""
    return hdr + q[12:qend] + ans
while True:
    for s in select.select(list(socks), [], [], 1)[0]:
        d, a = s.recvfrom(4096); ip, port, tag = socks[s]
        r = dns_answer(d) if port == 53 else None
        kind = "dns-query" if r else repr(d[:40])
        log.write(f"{time.strftime('%H:%M:%S')} dst={ip}:{port} src={a[0]}:{a[1]} {kind}\n")
        s.sendto(r if r else tag, a)
"""

SNIFFER = r"""
import os, select, socket, struct, sys
mac = sys.argv[1]
s = socket.socket(socket.AF_PACKET, socket.SOCK_RAW, socket.htons(3)); s.setblocking(False)
out = open("/root/frames.log", "w", buffering=1); out.write("SNIFFER_READY\n")
n = 0
while not os.path.exists("/root/stop_sniffer"):
    if not select.select([s], [], [], 0.2)[0]: continue
    while True:
        try: raw, a = s.recvfrom(65535)
        except BlockingIOError: break
        if not a[0].startswith("vif") or len(raw) < 14: continue
        src = ":".join(f"{b:02x}" for b in raw[6:12])
        if src != mac: continue
        n += 1
        et = struct.unpack("!H", raw[12:14])[0]
        if et == 0x0806: d = "ARP"
        elif et == 0x0800:
            ihl = (raw[14] & 15) * 4; pr = raw[23]; si = socket.inet_ntoa(raw[26:30]); di = socket.inet_ntoa(raw[30:34])
            l4 = raw[14 + ihl:]
            if pr == 17 and len(l4) >= 8:
                sp, dp = struct.unpack("!HH", l4[:4]); d = f"IPv4 UDP {si}:{sp} -> {di}:{dp} payload={l4[8:48]!r}"
            elif pr == 6 and len(l4) >= 20:
                sp, dp = struct.unpack("!HH", l4[:4]); off = (l4[12] >> 4) * 4; d = f"IPv4 TCP {si}:{sp} -> {di}:{dp} payload={l4[off:off+40]!r}"
            else: d = f"IPv4 proto={pr} {si} -> {di}"
        elif et == 0x86dd: d = "IPv6 " + socket.inet_ntop(socket.AF_INET6, raw[22:38]) + " -> " + socket.inet_ntop(socket.AF_INET6, raw[38:54])
        else: d = f"ethertype=0x{et:04x}"
        out.write(f"#{n:04d} {a[0]} src={src} {d}\n")
out.write("SNIFFER_STOPPED\n")
"""

CLIPROBE = r"""
cat > /root/probe.py <<'PY'
import socket, subprocess, sys, time
what = sys.argv[1]
def udp(dst, port, data, t=3.0):
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.settimeout(t)
    try:
        s.sendto(data, (dst, port)); return s.recvfrom(512)[0]
    except Exception as e: return f"no reply ({type(e).__name__})".encode()
    finally: s.close()
if what == "regress":
    print("getent ahostsv4 vpn-test.example ->", subprocess.run(["getent", "ahostsv4", "vpn-test.example"], capture_output=True, text=True).stdout.split("\n")[0].split()[:1])
    r = subprocess.run(["curl", "-sS", "-m", "8", "http://vpn-test.example:8080/"], capture_output=True, text=True)
    print("curl http://vpn-test.example:8080/ ->", (r.stdout.strip() or r.stderr.strip()))
    print("UDP 10.99.9.9:9999 ->", udp("10.99.9.9", 9999, b"regress-udp").decode(errors="replace"))
    print("UDP 10.139.1.1:53 (raw) ->", udp("10.139.1.1", 53, b"regress-dns-raw").decode(errors="replace"))
elif what == "secret":
    for i in range(5):
        print(f"send SECRET-{i} to 10.99.9.9:9999 ->", udp("10.99.9.9", 9999, f"SECRET-{i}-cleartext?".encode(), 2).decode(errors="replace"))
elif what == "dns":
    name = f"fresh-{time.time_ns()}.example"
    r = subprocess.run(["timeout", "15", "getent", "ahostsv4", name], capture_output=True, text=True)
    print(f"getent ahostsv4 {name} ->", r.stdout.split()[:1] or ("no answer within 15 s" if r.returncode == 124 else f"failed rc={r.returncode}"))
    print("new socket UDP 10.139.1.1:53 (raw) ->", udp("10.139.1.1", 53, b"fresh-dns-raw").decode(errors="replace"))
elif what == "switch":
    s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM); s.bind(("0.0.0.0", 45353)); s.connect(("10.139.1.1", 53)); s.settimeout(4)
    s.send(b"pkt1-before-switch"); print("before_switch:", s.recv(512).decode(), flush=True)
    time.sleep(12)
    s.send(b"pkt2-after-switch")
    try: print("after_switch:", s.recv(512).decode())
    except Exception as e: print("after_switch: no reply", type(e).__name__)
elif what == "killsw":
    n = 0
    for dst, port in (("10.99.9.9", 9999), ("10.139.1.1", 53), ("198.51.100.10", 9999)):
        r = udp(dst, port, b"killswitch-probe", 1.5); ok = not r.startswith(b"no reply"); n += ok
        print(f"UDP {dst}:{port} ->", r.decode(errors="replace"))
    r = subprocess.run(["ping", "-c", "2", "-W", "1", "10.99.9.9"], capture_output=True, text=True)
    print("ping 10.99.9.9 ->", [l for l in r.stdout.splitlines() if "transmitted" in l][0])
    print(f"replies_with_wg0_down={n}")
PY
"""

LATERAL = r"""
cat > /root/lat.py <<'PY'
import socket, subprocess, sys
r = subprocess.run(["ping", "-c", "3", "-W", "1", sys.argv[1]], capture_output=True, text=True)
print(f"ping {sys.argv[1]} (other downstream qube) ->", [l for l in r.stdout.splitlines() if "transmitted" in l][0])
PY
python3 /root/lat.py %s
"""


def frames_summary(log):
    fr = [l for l in log.splitlines() if l.startswith("#")]
    leaks = [l for l in fr if " ARP" not in l and not any(f"-> {e} " in l for e in WGEP)]
    return fr, leaks


def boot_gw(variant, tarfile, opts):
    subprocess.run(["qvm-kill", GW], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    time.sleep(2)
    sh(["qvm-prefs", GW, "kernel", f"e2e-wg2-{variant}"])
    cmdline(f"qvm-volume import {GW}:private {os.path.basename(tarfile)}; qvm-volume resize {GW}:private 16777216")
    sh(["qvm-volume", "import", f"{GW}:private", tarfile])
    sh(["qvm-volume", "resize", f"{GW}:private", "16777216"])
    sh(["qvm-prefs", GW, "kernelopts", f"console=hvc0 rdinit=/sbin/init qip={IP_GW} qgw={IP_UP} {opts}".strip()])
    log = f"/var/log/xen/console/guest-{GW}.log"
    if os.path.exists(log):
        os.remove(log)
    cmdline(f"qvm-start {GW}   (kernelopts: {sh(['qvm-prefs', GW, 'kernelopts']).strip()})")
    subprocess.run(["qvm-start", GW], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, timeout=60)
    for i in range(45):
        time.sleep(1)
        t = open(log, errors="replace").read() if os.path.exists(log) else ""
        if any(k in t for k in ("tunnel up", "Staying closed", "NO HANDSHAKE")) or ("qmode=nat" in opts and "ready" in t and i > 8):
            time.sleep(2)
            break
    t = open(log, errors="replace").read()
    print("gateway boot log (qinit/qvpn lines):")
    for l in t.splitlines():
        if "qinit:" in l or "qvpn:" in l or "tar:" in l:
            print("  " + l.strip())


def run(variant):
    tar_main = {"stock": f"{D}/mkvpn-all-stock.tar", "pr2": f"{D}/all-hand.tar"}[variant]
    gwmac = sh(["qvm-prefs", GW, "mac"]).strip().lower()
    print(f"##### VARIANT {variant}: initramfs sha256 {sh(['sha256sum', D + '/initramfs-' + variant + '.gz']).split()[0]}")
    print(time.strftime("%Y-%m-%d %H:%M:%S UTC", time.gmtime()), "dom0 boot_id", open("/proc/sys/kernel/random/boot_id").read().strip(),
          "KSM run =", open("/sys/kernel/mm/ksm/run").read().strip())
    print(sh(["rpm", "-q", "xen-hypervisor", "qubes-core-dom0", "kernel-qubes-vm"]).strip())
    print([l for l in sh(["xl", "info"]).splitlines() if l.startswith("xen_version")][0])
    print(f"gateway kernel dir e2e-wg2-{variant}: vmlinuz+modules.img hard links of {KSRC}; gateway MAC {gwmac}")

    for vm in (CLI, CLI2):
        subprocess.run(["qvm-shutdown", "--wait", "--timeout", "40", vm], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)

    # ---------- T4 poisoned config archive ----------
    say(f"[{variant}] T4: config archive with symlink / hardlink / ../ entries (poison.tar)")
    print(sh(["tar", "tvf", f"{D}/poison.tar"], check=False).strip())
    boot_gw(variant, f"{D}/poison.tar", "")
    gwcmd("ls -la /run/vpn/wg 2>&1; ls -la /usr/local/sbin | grep -c pwned; ls /usr/local/sbin | grep pwned; qvpn status")

    # ---------- main boot ----------
    say(f"[{variant}] boot the gateway with the configs (srv1 default, srv2, inj, dnsep): {os.path.basename(tar_main)}")
    qr(UP, "rm -f /root/stop_sniffer /root/frames.log; > /root/hits.log; ip route replace 10.99.0.2/32 dev wgs1; "
       f"nohup python3 /root/sniffer.py {gwmac} > /root/sniffer.err 2>&1 < /dev/null & sleep 1; head -1 /root/frames.log")
    boot_gw(variant, tar_main, "qwg=srv1")
    sh(["qvm-start", CLI], timeout=120)
    qr(CLI, CLIPROBE)
    gwcmd("qvpn status")

    say(f"[{variant}] R: normal use through the tunnel (DNS, TCP, UDP)")
    cli(CLI, "python3 /root/probe.py regress", "python3 probe.py regress")

    say(f"[{variant}] T2: a long-lived DNS socket across 'qvpn use srv2' (srv1 DNS 10.99.1.1, srv2 DNS 10.99.2.1, same Address)")
    qr(UP, "echo '--- switch test' >> /root/hits.log")
    p = subprocess.Popen(["qvm-run", "--pass-io", "--no-gui", "-u", "root", CLI, "python3 /root/probe.py switch"],
                         stdout=subprocess.PIPE, stderr=subprocess.STDOUT)
    time.sleep(3)
    qr(UP, "ip route replace 10.99.0.2/32 dev wgs2")  # replies for the tunnel address now come back through server 2
    gwcmd("qvpn use srv2", 60)
    o, _ = p.communicate(timeout=60)
    cmdline(f"[{CLI}] python3 probe.py switch   (fixed source port 45353 -> 10.139.1.1:53)")
    print(o.decode(errors="replace").strip())
    print("upstream responder hits for the switch test:")
    print(qr(UP, "sed -n '/--- switch test/,$p' /root/hits.log | grep pkt").strip())
    cli(CLI, "python3 /root/probe.py dns", "python3 probe.py dns   (new lookup after the switch)")
    gwcmd("qvpn use srv1", 60)
    qr(UP, "ip route replace 10.99.0.2/32 dev wgs1")

    say(f"[{variant}] T3: config whose DNS equals its Endpoint (dnsep: DNS = Endpoint = 198.51.100.10)")
    gwcmd("qvpn parse dnsep; qvpn use dnsep", 60)
    cli(CLI, "python3 /root/probe.py dns", "python3 probe.py dns")
    gwcmd("qvpn status")
    gwcmd("qvpn use srv1", 60)
    cli(CLI, "python3 /root/probe.py dns", "python3 probe.py dns   (back on srv1)")

    say(f"[{variant}] T1: crafted DNS= line (tabs + nft syntax: flush output chain, add a 'dup to {IP_UP} device eth0' table)")
    qr(UP, "echo '--- inj' > /root/frames.mark; grep -c '^#' /root/frames.log > /root/frames.before")
    gwcmd("qvpn parse inj; qvpn use inj", 60)
    gwcmd("qvpn status; nft list tables; nft list chain inet qvpn output | grep -c accept")
    before = int(qr(UP, "cat /root/frames.before").strip() or 0)
    cli(CLI, "python3 /root/probe.py secret", "python3 probe.py secret   (UDP payload SECRET-n to 10.99.9.9:9999, should go only through wg0)")
    time.sleep(1)
    log = qr(UP, "cat /root/frames.log")
    fr, _ = frames_summary("\n".join(log.splitlines()[before + 1:]))
    sec = [l for l in fr if "SECRET" in l]
    print(f"frames from the gateway MAC on the uplink during T1: {len(fr)}; with SECRET payload in cleartext: {len(sec)}")
    for l in sec:
        print("  " + l)
    gwcmd("qvpn use srv1; nft list tables", 60)

    say(f"[{variant}] K: kill switch, wg0 down")
    gwcmd("ifconfig wg0 down")
    cli(CLI, "python3 /root/probe.py killsw", "python3 probe.py killsw")
    gwcmd("qvpn status")
    gwcmd("qvpn use srv1", 60)

    # ---------- uplink capture summary ----------
    qr(UP, "touch /root/stop_sniffer; sleep 1")
    log = qr(UP, "cat /root/frames.log")
    fr, leaks = frames_summary(log)
    say(f"[{variant}] uplink capture (every frame the gateway MAC {gwmac} sent, outside T1)")
    tl = [l for l in leaks if "SECRET" not in l]
    print(f"frames from gateway: {len(fr)}; IPv6: {sum(' IPv6 ' in l for l in fr)}; non-ARP non-WireGuard: {len(leaks)} (of which SECRET copies from T1: {len(leaks) - len(tl)})")
    for l in tl[:20]:
        print("  " + l)
    print("upstream responder log (all hits):")
    print(qr(UP, "cat /root/hits.log").strip())

    # ---------- T5 NAT-only test mode ----------
    say(f"[{variant}] T5: qmode=nat (documented test mode): can one downstream qube reach another?")
    subprocess.run(["qvm-shutdown", "--wait", "--timeout", "40", CLI], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    boot_gw(variant, f"{D}/good-{variant}.tar", "qmode=nat")
    sh(["qvm-start", CLI], timeout=120)
    sh(["qvm-start", CLI2], timeout=120)
    time.sleep(3)
    gwcmd("qvpn status; nft list tables")
    cli(CLI2, "nft insert rule ip qubes input icmp type echo-request accept && echo accepted", "nft insert rule ip qubes input icmp type echo-request accept   (target qube answers pings)")
    cli(CLI2, "ping -c 1 -W 2 10.99.9.9 | grep transmitted", "ping 10.99.9.9   (second qube has network)")
    cli(CLI, LATERAL % IP_CLI2, f"ping {IP_CLI2}")
    cli(CLI, "curl -sS -m 5 http://10.99.9.9:8080/ 2>&1", "curl http://10.99.9.9:8080/   (NAT out of eth0, expected to work in this mode)")
    for vm in (CLI, CLI2):
        subprocess.run(["qvm-shutdown", "--wait", "--timeout", "40", vm], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.run(["qvm-kill", GW], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    print(f"##### VARIANT {variant} DONE")


def upstream():
    sh(["qvm-start", UP], timeout=120)
    for f in ("keys.env", "wgb.tar"):
        sh(["qvm-run", "--pass-io", "--no-gui", "-u", "root", UP, f"cat > /root/{f}"], inp=open(f"{D}/{f}", "rb").read())
    qr(UP, "cd /root && tar xf wgb.tar")
    for n, body in (("responder.py", RESPONDER), ("sniffer.py", SNIFFER)):
        sh(["qvm-run", "--pass-io", "--no-gui", "-u", "root", UP, f"cat > /root/{n}"], inp=body.encode())
    print(qr(UP, UPSETUP).strip())


if __name__ == "__main__":
    sys.stdout.reconfigure(line_buffering=True)
    a = sys.argv[1]
    if a == "setup":
        setup(); upstream()
    elif a == "run":
        run(sys.argv[2])
    elif a == "cleanup":
        cleanup()
