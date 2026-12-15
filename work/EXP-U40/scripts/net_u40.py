#!/usr/bin/python3
import os
import pathlib
import re
import subprocess
import sys
import time

D = pathlib.Path("/root/completion-20261212/EXP-U40/net")
D.mkdir(parents=True, exist_ok=True)
UP, FWD, FWF, CD, CF = ("e2e-exp-u40-up", "e2e-exp-u40-fwd", "e2e-exp-u40-fwf",
                        "e2e-exp-u40-cd", "e2e-exp-u40-cf")
FIXTPL = "e2e-exp-u40-d13x-fix"
DEBTPL = os.environ.get("U40_DEBTPL", "debian-13-xfce")
ALLOWED, FORBIDDEN = "203.0.113.10", "198.51.100.77"
LOG = open(D / "net-run.log", "a")


def log(*a):
    line = " ".join(str(x) for x in a)
    print(line, file=LOG, flush=True)


def sh(cmd, timeout=900, quiet=False):
    log("+", cmd)
    r = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    if not quiet and r.stdout.strip():
        log(r.stdout.rstrip()[-6000:])
    if r.stderr.strip():
        log("STDERR:", r.stderr.rstrip()[-2000:])
    return r


def vm(name, cmd, user="root", timeout=600, inp=None):
    log(f"+ [{name}] {cmd[:300]}")
    r = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", user, name, cmd], text=True,
                       capture_output=True, timeout=timeout, input=inp)
    if r.stdout.strip():
        log(r.stdout.rstrip()[-6000:])
    if r.stderr.strip():
        log(f"STDERR[{name}]:", r.stderr.rstrip()[-1500:])
    return r


def wait_up(name, limit=1200):
    t0 = time.time()
    while time.time() - t0 < limit:
        sh(f"qvm-start --skip-if-running {name}", timeout=limit)
        r = subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", name, "true"],
                           capture_output=True, timeout=300)
        if r.returncode == 0:
            log(f"{name} up after {time.time() - t0:.0f}s")
            return True
        time.sleep(10)
    log(f"{name} NOT UP after {limit}s")
    return False


def header(phase):
    log(f"\n===== phase {phase} {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())} "
        f"dom0_boot_id={pathlib.Path('/proc/sys/kernel/random/boot_id').read_text().strip()}")


def create(specs):
    for name, tpl, netvm, extra in specs:
        if sh(f"qvm-check -q {name}").returncode != 0:
            sh(f"qvm-create -t {tpl} -l red --property netvm={netvm} --property maxmem=0 "
               f"--property qrexec_timeout=900 {extra} {name}")


def client_rules(c):
    sh(f"qvm-firewall {c} reset")
    sh(f"qvm-firewall {c} del --rule-no 0")
    sh(f"qvm-firewall {c} add accept dst4={ALLOWED}/32 proto=udp dstports=9999")
    sh(f"qvm-firewall {c} add drop")
    sh(f"qvm-firewall {c} list")


def ensure_tcpdump():
    if vm(UP, "command -v tcpdump").returncode == 0:
        return
    for rpm in sorted((D.parent / "artifacts" / "tcpdump").glob("*.rpm")):
        subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", UP, f"cat > /tmp/{rpm.name}"],
                       input=rpm.read_bytes(), capture_output=True, timeout=300)
    vm(UP, "sha256sum /tmp/*.rpm; rpm -Uvh --nosignature --replacepkgs /tmp/*.rpm 2>&1 | tail -5; "
           "command -v tcpdump && tcpdump --version 2>&1 | head -2")


def start_uplink_and_log_versions(names):
    for name in names:
        wait_up(name)
    vm(UP, f"ip link add dum0 type dummy 2>/dev/null; ip addr add {ALLOWED}/32 dev dum0 2>/dev/null; "
           f"ip addr add {FORBIDDEN}/32 dev dum0 2>/dev/null; ip link set dum0 up; ip -br addr")
    ensure_tcpdump()
    for name in names:
        vm(name, "hostname; cat /proc/sys/kernel/random/boot_id; uname -r; cat /etc/os-release | grep PRETTY; "
                 "(dpkg-query -W qubes-core-agent qubes-core-agent-networking nftables conntrack systemd 2>/dev/null "
                 "|| rpm -q qubes-core-agent qubes-core-agent-networking nftables conntrack-tools systemd)")


def setup():
    header("setup")
    sh("rpm -q qubes-core-dom0 xen-runtime")
    create(((UP, "fedora-44-xfce", "", "--property provides_network=True --property memory=600"),
            (FWD, DEBTPL, UP, "--property provides_network=True --property memory=500"),
            (FWF, "fedora-44-xfce", UP, "--property provides_network=True --property memory=500"),
            (CD, DEBTPL, FWD, "--property memory=400"),
            (CF, "fedora-44-xfce", FWF, "--property memory=400")))
    for fw in (FWD, FWF):
        sh(f"qvm-service {fw} qubes-firewall on")
    for c in (CD, CF):
        client_rules(c)
    start_uplink_and_log_versions((UP, FWD, FWF, CD, CF))


def minsetup():
    header("minsetup (uplink and Debian client only, for minfw)")
    sh("rpm -q qubes-core-dom0 xen-runtime")
    create(((UP, "fedora-44-xfce", "", "--property provides_network=True --property memory=600"),
            (CD, DEBTPL, "", "--property memory=400")))
    client_rules(CD)
    start_uplink_and_log_versions((UP, CD))


def capture_start(tag):
    vm(UP, f"rm -f /tmp/{tag}.pcap; (timeout 1500 tcpdump -n -U -i any -w /tmp/{tag}.pcap "
           f"'host {ALLOWED} or host {FORBIDDEN}' >/dev/null 2>&1 &) ; sleep 2; pgrep -a tcpdump")


def capture_count(tag):
    vm(UP, f"pkill -INT -f 'tcpdump -n -U -i any -w /tmp/{tag}.pcap'; sleep 2; "
           f"tcpdump -n -r /tmp/{tag}.pcap 2>/dev/null > /tmp/{tag}.txt; wc -l < /tmp/{tag}.txt; "
           f"echo '--- per source/destination/protocol'; "
           f"awk '{{print $3, $5, $6}}' /tmp/{tag}.txt | sed -E 's/\\.[0-9]+ / /; s/:$//' | sort | uniq -c")
    r = vm(UP, f"cat /tmp/{tag}.txt")
    (D / f"{tag}.pcap.txt").write_text(r.stdout)
    return r.stdout


SENDER = r"""
import socket, sys, time
tag, secs = sys.argv[1], float(sys.argv[2])
s = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
end = time.time() + secs
i = 0
while time.time() < end:
    for dst, port, kind in (("ALLOWED", 9999, "allowed"), ("FORBIDDEN", 5555, "forbidden")):
        try:
            s.sendto(f"{tag}-{kind}-{i}".encode(), (dst, port))
        except OSError:
            pass
    if i % 10 == 0:
        try:
            socket.create_connection(("FORBIDDEN", 80), timeout=0.2).close()
        except OSError:
            pass
    i += 1
    time.sleep(0.1)
print("sent rounds", i)
""".replace("ALLOWED", ALLOWED).replace("FORBIDDEN", FORBIDDEN)


def send(client, tag, secs, background=False):
    vm(client, "cat > /tmp/u40send.py", user="user", inp=SENDER)
    if background:
        vm(client, f"(timeout {int(secs) + 30} python3 /tmp/u40send.py {tag} {secs} > /tmp/u40send-{tag}.log 2>&1 &)",
           user="user")
    else:
        vm(client, f"python3 /tmp/u40send.py {tag} {secs}; ping -c 3 -W 1 {FORBIDDEN} | tail -2", user="user",
           timeout=int(secs) + 120)


def norm(text):
    text = re.sub(r"vif\d+\.\d+", "vifN", text)
    text = re.sub(r"\b10\.13[789]\.\d+\.\d+\b", "10.13x.y.z", text)
    text = re.sub(r"fd09:24ef:4179:[0-9a-f:]+", "fd09:..", text)
    text = re.sub(r"handle \d+", "", text)
    text = re.sub(r"counter packets \d+ bytes \d+", "counter", text)
    return text


def walk():
    header("walk")
    cmds = {
        "ruleset": "nft list ruleset",
        "sysctl": "sysctl -a 2>/dev/null | grep -E '^net\\.(ipv4|ipv6)\\.(conf\\.(all|default|eth0|vif[0-9.]+)\\.|ip_forward|max_|tcp_syncookies|neigh\\.default)|^net\\.netfilter\\.nf_conntrack_(max|tcp_loose|buckets)' | sort",
        "units": "systemctl is-active qubes-firewall qubes-iptables qubes-network qubes-antispoof qubes-updates-proxy NetworkManager systemd-resolved 2>&1 | paste -sd' '; systemctl list-units --no-legend --state=failed",
        "routes": "ip -4 route; ip -6 route; ip -br link",
        "resolv": "cat /etc/resolv.conf; ls /run/qubes-service | sort | paste -sd' '",
        "drop_unsolicited_na": "sysctl -a 2>/dev/null | grep -E 'drop_unsolicited_na|drop_gratuitous_arp' | sort",
    }
    for fw in (FWD, FWF):
        out = []
        for k, c in cmds.items():
            r = vm(fw, c)
            out.append(f"### {k}\n{r.stdout}")
        (D / f"walk-{fw}.txt").write_text("\n".join(out))
        (D / f"walk-{fw}.norm.txt").write_text(norm("\n".join(out)))
    sh(f"diff -u {D}/walk-{FWF}.norm.txt {D}/walk-{FWD}.norm.txt > {D}/walk-diff.txt; wc -l {D}/walk-diff.txt")
    log((D / "walk-diff.txt").read_text()[-8000:])


def probe():
    header("probe")
    capture_start("probe")
    send(CD, "cd", 8)
    send(CF, "cf", 8)
    capture_count("probe")
    for fw in (FWD, FWF):
        vm(fw, "nft list table ip qubes-firewall | head -40")


def fw_state(label):
    vm(FWD, "echo state-" + label + "; systemctl is-active qubes-firewall qubes-network | paste -sd' '; "
            "cat /proc/sys/net/ipv4/ip_forward; nft list tables | paste -sd' '; "
            "systemctl show -p Requires,After qubes-network | paste -sd' '; "
            "journalctl -b -u qubes-firewall -u qubes-network --no-pager | tail -8")


WRAPPER = """#!/bin/sh
if [ -e /rw/config/u40-nft-fail ]; then
    case "$(ps -o args= -p "$PPID" 2>/dev/null)" in
        *qubes-firewall*) echo "u40: injected nft failure" >&2; exit 1 ;;
    esac
fi
exec /usr/sbin/nft "$@"
"""


def restart_fwd_with_failure(tag, secs=900):
    vm(FWD, "mkdir -p /usr/local/sbin && cat > /usr/local/sbin/nft && chmod 755 /usr/local/sbin/nft && "
            "touch /rw/config/u40-nft-fail && ls -l /usr/local/sbin/nft /rw/config/u40-nft-fail", inp=WRAPPER)
    capture_start(tag)
    send(CD, tag, secs, background=True)
    sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
    t0 = time.time()
    wait_up(FWD)
    log(f"{FWD} answered qrexec {time.time() - t0:.0f}s after start")
    time.sleep(20)
    fw_state(tag)
    time.sleep(40)
    fw_state(tag + "-plus40")
    capture_count(tag)
    vm(CD, "pkill -f u40send.py; cat /tmp/u40send-*.log", user="user")
    vm(FWD, "rm -f /rw/config/u40-nft-fail; systemctl restart qubes-firewall; "
            "systemctl start qubes-network; systemctl is-active qubes-firewall qubes-network | paste -sd' '")


def u27fail():
    header("u27fail (stock Debian unit)")
    restart_fwd_with_failure("u27-stock")


def u27fix():
    header("u27fix (Requires=qubes-firewall.service drop-in in a template clone)")
    if sh(f"qvm-check -q {FIXTPL}").returncode != 0:
        sh(f"qvm-clone {DEBTPL} {FIXTPL}", timeout=1800)
    wait_up(FIXTPL)
    vm(FIXTPL, "mkdir -p /etc/systemd/system/qubes-network.service.d && printf '[Unit]\\nRequires=qubes-firewall.service\\n' "
               "> /etc/systemd/system/qubes-network.service.d/50-require-qubes-firewall.conf && "
               "cat /etc/systemd/system/qubes-network.service.d/50-require-qubes-firewall.conf && "
               "dpkg-query -W qubes-core-agent-networking")
    sh(f"qvm-shutdown --wait --timeout 300 {FIXTPL}")
    sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
    sh(f"qvm-prefs {FWD} template {FIXTPL}")
    restart_fwd_with_failure("u27-fixed")
    header("u27fix normal boot (no failure)")
    sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
    capture_start("u27-fixed-ok")
    send(CD, "u27-fixed-ok", 900, background=True)
    wait_up(FWD)
    time.sleep(30)
    fw_state("u27-fixed-ok")
    capture_count("u27-fixed-ok")
    vm(CD, "pkill -f u40send.py", user="user")


def u27revert():
    header("u27revert (back to stock template)")
    sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
    sh(f"qvm-prefs {FWD} template {DEBTPL}")
    restart_fwd_with_failure("u27-reverted")


def harden():
    header("harden-network-interfaces (EXP-U6-01 on Debian)")
    sh(f"qvm-service {FWD} harden-network-interfaces on")
    sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
    wait_up(FWD)
    vm(FWD, "sysctl net.ipv6.max_hbh_length net.ipv6.max_dst_opts_length net.ipv6.max_dst_opts_number "
            "net.ipv6.max_hbh_opts_number 2>&1; ls /run/qubes-service | paste -sd' '")
    sh(f"qvm-service {FWD} harden-network-interfaces off")


PR_CHECKS = {
    "pr705": {"/etc/qubes/qubes-ipv4.nft": "a59a3b8ea97f50b7", "/etc/qubes/qubes-ipv6.nft": "8a107af8dbe471b8",
              "/etc/NetworkManager/dispatcher.d/qubes-nmhook": "b8e394878b487208"},
    "pr709": {"/usr/lib/qubes/init/mount-dirs.sh": "cfc4c780e38513cd"},
    "pr710": {"/etc/qubes/qubes-ipv6-disabled.nft": "5d84a9fad4203951", "/etc/qubes/qubes-ipv6.nft": "a925bc9c1ef7902f",
              "/usr/lib/qubes/init/qubes-iptables": "7b57237293ab5bfd"},
    "pr711": {"/usr/lib/qubes/qubes-setup-dnat-to-ns": "f2834c056212c945"},
}
AGENT_PKGS = ("qubes-core-agent", "qubes-core-agent-networking", "qubes-core-agent-network-manager",
              "qubes-core-agent-thunar", "qubes-core-agent-nautilus", "qubes-core-agent-passwordless-root",
              "qubes-core-agent-dom0-updates")


def prs():
    header("open qubes-core-agent-linux PRs as Debian packages: PR build installed in a template clone, "
           "firewall qube booted from it")
    for pr, expect in PR_CHECKS.items():
        tpl = f"e2e-exp-u40-d13x-{pr}"
        if sh(f"qvm-check -q {tpl}").returncode != 0:
            sh(f"qvm-clone {DEBTPL} {tpl}", timeout=1800)
        sh(f"qvm-prefs {tpl} qrexec_timeout 900")
        wait_up(tpl)
        for name in AGENT_PKGS:
            deb = D.parent / "artifacts" / pr / f"{name}_4.3.48-1_amd64.deb"
            subprocess.run(["qvm-run", "--no-gui", "-p", "-u", "root", tpl,
                            f"mkdir -p /var/tmp/{pr} && cat > /var/tmp/{pr}/{deb.name}"],
                           input=deb.read_bytes(), capture_output=True, timeout=300)
        vm(tpl, f"cd /var/tmp/{pr} && sha256sum ./*.deb && DEBIAN_FRONTEND=noninteractive dpkg -i ./*.deb > dpkg.log 2>&1; "
                f"echo dpkg_rc=$?; grep -E '^(dpkg: (error|warning)|Errors)' dpkg.log; dpkg-query -W {' '.join(AGENT_PKGS)}; "
                "ls /etc/qubes /etc/NetworkManager/dispatcher.d | grep -E 'dpkg-(new|old|dist)' || echo no-dpkg-leftovers")
        r = vm(tpl, "sha256sum " + " ".join(expect))
        for path, prefix in expect.items():
            got = next((line.split()[0] for line in r.stdout.splitlines() if line.endswith(" " + path)), "")
            log(f"[{pr}] {path}: expected {prefix}, installed {got[:16] or 'missing'} -> "
                f"{'MATCH' if got.startswith(prefix) else 'MISMATCH'}")
        sh(f"qvm-shutdown --wait --timeout 300 {tpl}")
        sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
        sh(f"qvm-prefs {FWD} template {tpl}")
        wait_up(FWD)
        wait_up(CD)
        time.sleep(10)
        vm(FWD, "systemctl is-active qubes-mount-dirs qubes-iptables qubes-firewall qubes-network | paste -sd' '; "
                "systemctl --failed --no-legend; findmnt -n -o TARGET,SOURCE /rw /home /usr/local | paste -sd' '; "
                "nft list tables | paste -sd' '; "
                "for f in /etc/qubes/qubes-ipv4.nft /etc/qubes/qubes-ipv6.nft /etc/qubes/qubes-ipv6-disabled.nft; do "
                "nft -c -f $f >/dev/null 2>&1 && echo \"nft-check-ok $f\" || echo \"nft-check-FAIL $f\"; done; "
                "nft --version; nft list table ip qubes | grep -i -A6 dns | head -16; "
                "nft list table ip6 qbs-filter 2>&1 | head -12; "
                "journalctl -b -u qubes-network -u qubes-iptables -u qubes-mount-dirs --no-pager -p warning | tail -6")
        tag = f"{pr}-debian"
        capture_start(tag)
        send(CD, tag, 8)
        capture_count(tag)
    sh(f"qvm-shutdown --force --wait --timeout 300 {FWD}")
    sh(f"qvm-prefs {FWD} template {DEBTPL}")


def minfw():
    header("firewall qube built from minimal templates as the documentation says")
    fwmin = "e2e-exp-u40-fwmin"
    for base, pkgs in (("debian-13-minimal", "apt-get -q -y install qubes-core-agent-networking"),
                       ("fedora-44-minimal", "dnf -y -q install qubes-core-agent-networking iproute")):
        tpl = f"e2e-exp-u40-{'d13min' if base.startswith('debian') else 'f44min'}-fw"
        if sh(f"qvm-check -q {tpl}").returncode != 0:
            sh(f"qvm-clone {base} {tpl}", timeout=1800)
        sh(f"qvm-prefs {tpl} qrexec_timeout 900")
        wait_up(tpl)
        vm(tpl, "grep PRETTY /etc/os-release; " + pkgs + " 2>&1 | tail -3; "
                "(dpkg-query -W qubes-core-agent-networking nftables conntrack python3-qubesdb dbus 2>/dev/null || "
                "rpm -q qubes-core-agent-networking nftables conntrack-tools python3-qubesdb dbus-broker iproute)")
        sh(f"qvm-shutdown --wait --timeout 300 {tpl}")
        sh(f"qvm-shutdown --force --wait --timeout 300 {fwmin}")
        if sh(f"qvm-check -q {fwmin}").returncode != 0:
            sh(f"qvm-create -t {tpl} -l red --property provides_network=True --property netvm={UP} "
               f"--property memory=500 --property maxmem=0 --property qrexec_timeout=900 {fwmin}")
            sh(f"qvm-service {fwmin} qubes-firewall on")
        else:
            sh(f"qvm-prefs {fwmin} template {tpl}")
        sh(f"qvm-shutdown --force --wait --timeout 300 {CD}")
        sh(f"qvm-prefs {CD} netvm {fwmin}")
        tag = f"minfw-{tpl}"
        capture_start(tag)
        wait_up(fwmin)
        wait_up(CD)
        time.sleep(20)
        vm(fwmin, "echo state; systemctl is-active qubes-firewall qubes-iptables qubes-network | paste -sd' '; "
                  "cat /proc/sys/net/ipv4/ip_forward; nft list tables | paste -sd' '; "
                  "systemctl --failed --no-legend; journalctl -b -u qubes-firewall --no-pager | tail -6")
        send(CD, tag, 8)
        capture_count(tag)
    sh(f"qvm-shutdown --force --wait --timeout 300 {CD}")
    sh(f"qvm-prefs {CD} netvm {FWD}")


def cleanup():
    header("cleanup")
    for name in (CD, CF, "e2e-exp-u40-fwmin", FWD, FWF, UP, FIXTPL, "e2e-exp-u40-d13min-fw", "e2e-exp-u40-f44min-fw",
                 *(f"e2e-exp-u40-d13x-{pr}" for pr in PR_CHECKS)):
        sh(f"qvm-kill {name}")
        sh(f"qvm-remove -f {name}")
    sh("qvm-ls --raw-list | grep -c e2e-exp-u40-")


if __name__ == "__main__":
    for phase in sys.argv[1:]:
        globals()[phase]()
    log(f"===== done {' '.join(sys.argv[1:])} {time.strftime('%Y-%m-%dT%H:%M:%SZ', time.gmtime())}")
