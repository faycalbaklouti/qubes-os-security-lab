#!/usr/bin/env python3
"""Checks for qubes-tunnel.

usage: harness.py REPO_DIR [GROUP]

Prints "PASS <case>" or "FAIL <case>" for every case of the group (all
groups without GROUP). Groups: filter, dns, firewall, rpm.

The dns group starts a transient unit with systemd, so it needs root and a
running systemd; without them it prints SKIP. The firewall group needs
root and unshare(1) to use a private network namespace; it prints SKIP
without them.
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
GROUPS = sys.argv[2:] or ["filter", "dns", "firewall", "rpm"]
RESULTS = []


def case(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    RESULTS.append(ok)


def run(*args, **kwargs):
    kwargs.setdefault("capture_output", True)
    kwargs.setdefault("text", True)
    return subprocess.run(args, **kwargs)


def filter_opts_of(unit_text):
    """The value filter_opts has after the unit's Environment= lines.

    An empty assignment resets the earlier ones, as systemd does.
    """
    value = None
    for line in unit_text.splitlines():
        match = re.match(r'Environment="filter_opts=(.*)"$', line)
        if match:
            value = match.group(1)
    return value


# ----------------------------------------------------------------- filter

def prestart_filter_block():
    """The part of qtunnel-setup --pre-start that copies the config."""
    text = (REPO / "qtunnel-setup").read_text()
    match = re.search(r'    if \[ -n "\$filter_opts" \]; then\n.*?\n    fi\n', text, re.S)
    return match.group(0)


def filtered_config(filter_opts, config):
    with tempfile.TemporaryDirectory(prefix="qt-filter-") as td:
        td = pathlib.Path(td)
        (td / "qtunnel.conf").write_text(config)
        block = (
            prestart_filter_block()
            .replace(">/tmp/qtunnel.conf", f">{td}/out.conf")
            .replace("cp -aL $qtunpath/qtunnel.conf /tmp", f"cp -aL $qtunpath/qtunnel.conf {td}/out.conf")
        )
        run("sh", "-c", block, env=dict(os.environ, filter_opts=filter_opts, qtunpath=str(td)), check=True)
        return (td / "out.conf").read_text()


WG_CONFIG = """[Interface]
PrivateKey = AAAA
Address = 10.0.0.2/32
DNS = 1.1.1.1, 9.9.9.9
{}
[Peer]
PublicKey = BBBB
Endpoint = 192.0.2.1:51820
AllowedIPs = 0.0.0.0/0
"""


def group_filter():
    wg_opts = filter_opts_of((REPO / "10_wg.example").read_text()) or ""
    for names, label in (
        (["PostUp = /bin/touch /tmp/x"], "PostUp is"),
        (["postup = /bin/touch /tmp/x"], "postup in lower case is"),
        (["PreUp = a", "PreDown = b", "PostDown = c", "SaveConfig = true", "Table = off"],
         "PreUp, PreDown, PostDown, SaveConfig and Table are"),
    ):
        config = WG_CONFIG.format("\n".join(names))
        out = filtered_config(wg_opts, config)
        dangerous = [l for l in out.splitlines() if re.match(r"\s*(pre|post)(up|down)|\s*saveconfig|\s*table", l, re.I)]
        case(f"10_wg.example: {label} removed from the config", not dangerous)
    out = filtered_config(wg_opts, WG_CONFIG.format("PostUp = a"))
    case("10_wg.example: the other options are kept",
         all(k in out for k in ("PrivateKey = AAAA", "Address = 10.0.0.2/32", "DNS = 1.1.1.1, 9.9.9.9", "Endpoint = 192.0.2.1:51820")))
    ovpn_opts = filter_opts_of((REPO / "qubes-tunnel.service").read_text())
    out = filtered_config(ovpn_opts, "remote 192.0.2.1 1194\nup /bin/x\nscript-security 2\ndown /bin/y\nclient\n")
    case("qubes-tunnel.service: the OpenVPN filter still removes up, down and script-security",
         out == "remote 192.0.2.1 1194\nclient\n")


# -------------------------------------------------------------------- dns

def systemd_usable():
    return os.geteuid() == 0 and os.path.isdir("/run/systemd/system") and os.access("/run/systemd/system", os.W_OK)


def group_dns():
    if not systemd_usable():
        print("SKIP dns: needs root and a running systemd")
        return
    line = next(l for l in (REPO / "10_wg.example").read_text().splitlines() if "set_dns()" in l)
    with tempfile.TemporaryDirectory(prefix="qt-dns-") as td:
        td = pathlib.Path(td)
        (td / "qtunnel-connect").write_text('#!/bin/sh\necho "$tunnel_dns" > "$0.out"\n')
        (td / "qtunnel-connect").chmod(0o755)
        # wg-quick, as far as the unit changes it
        (td / "wg-quick").write_text(
            "#!/bin/bash\n# ~~ function override insertion point\nDNS=(1.1.1.1 9.9.9.9)\nset_dns\n"
        )
        unit_line = line.replace("/tmp/wg-quick", str(td / "wg-quick")).replace(
            "/usr/lib/qubes/qtunnel-connect", str(td / "qtunnel-connect"))
        unit = pathlib.Path(f"/run/systemd/system/qt-harness-{os.getpid()}.service")
        unit.write_text(f"[Service]\nType=oneshot\nExecStart=/bin/true\n{unit_line}\n")
        try:
            run("systemctl", "daemon-reload", check=True)
            started = run("systemctl", "start", unit.name)
        finally:
            unit.unlink()
            run("systemctl", "daemon-reload")
        run("bash", str(td / "wg-quick"))
        got = (td / "qtunnel-connect.out").read_text().strip() if (td / "qtunnel-connect.out").exists() else None
        case("10_wg.example: the unit starts", started.returncode == 0)
        case("10_wg.example: set_dns() passes every DNS server of wg-quick", got == "1.1.1.1 9.9.9.9")


# --------------------------------------------------------------- firewall

def group_firewall():
    probe = run("unshare", "-n", "true")
    if os.geteuid() != 0 or probe.returncode != 0:
        print("SKIP firewall: needs root and unshare -n")
        return
    script = str(REPO / "tunnel-restrict-firewall")
    # a private network namespace with the chain the script looks for
    check = (
        "iptables -N QBS-FORWARD && sh " + script + " >/dev/null 2>&1; "
        "for t in iptables ip6tables; do "
        "for i in qtunnel tun+; do $t -C INPUT -i $i -j DROP && echo \"$t $i\"; done; done"
    )
    p = run("unshare", "-n", "sh", "-c", check)
    dropped = set(p.stdout.split("\n"))
    for tool in ("iptables", "ip6tables"):
        case(f"tunnel-restrict-firewall: {tool} drops input from qtunnel", f"{tool} qtunnel" in dropped)
        case(f"tunnel-restrict-firewall: {tool} drops input from tun+", f"{tool} tun+" in dropped)


# -------------------------------------------------------------------- rpm

def group_rpm():
    with tempfile.TemporaryDirectory(prefix="qt-rpm-") as td:
        td = pathlib.Path(td)
        for d in ("BUILD", "RPMS", "SOURCES", "SPECS", "SRPMS"):
            (td / d).mkdir()
        version = (REPO / "version").read_text().strip()
        spec = (REPO / "rpm_spec/qubes-tunnel.spec.in").read_text().replace("@VERSION@", version).replace("@REL@", "1")
        (td / "SPECS/qubes-tunnel.spec").write_text(spec)
        src = td / f"qubes-tunnel-{version}"
        shutil.copytree(REPO, src, ignore=shutil.ignore_patterns(".git"))
        run("tar", "-czf", str(td / f"SOURCES/qubes-tunnel-{version}.tar.gz"), "-C", str(td), src.name, check=True)
        run("rpmbuild", "--nodeps", "--define", f"_topdir {td}", "-bb", str(td / "SPECS/qubes-tunnel.spec"), check=True)
        rpm = next((td / "RPMS").rglob("*.rpm"))
        preun = run("rpm", "-qp", "--qf", "%{PREUN}", str(rpm), check=True).stdout
        bindir = td / "bin"
        bindir.mkdir()
        log = td / "systemctl.log"
        (bindir / "systemctl").write_text(f'#!/bin/sh\necho "$@" >> {log}\n')
        (bindir / "systemctl").chmod(0o755)
        env = dict(os.environ, PATH=f"{bindir}:{os.environ['PATH']}")
        for arg, label, disabled in (("1", "upgrade", False), ("0", "removal", True)):
            log.write_text("")
            run("sh", "-c", preun, "preun", arg, env=env, check=True)
            calls = log.read_text()
            if disabled:
                case(f"rpm %preun on {label}: the service is stopped and disabled",
                     "stop qubes-tunnel.service" in calls and "disable qubes-tunnel.service" in calls)
            else:
                case(f"rpm %preun on {label}: the service stays enabled", "disable" not in calls and "stop" not in calls)


for group in GROUPS:
    globals()["group_" + group]()
sys.exit(0 if all(RESULTS) else 1)
