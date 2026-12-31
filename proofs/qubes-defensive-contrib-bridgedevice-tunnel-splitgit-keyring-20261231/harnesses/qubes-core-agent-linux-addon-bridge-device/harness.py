#!/usr/bin/env python3
"""Checks for qubes-core-agent-linux-addon-bridge-device.

usage: harness.py REPO_DIR [GROUP]

Prints "PASS <case>" or "FAIL <case>" for every case of the group (all
groups without GROUP). Groups: nft, harden, publish, packaging.

nft only compiles the rules with nft -c. harden and publish run the
scripts in a private network and mount namespace (unshare -mn) with real
ip and nft, and print SKIP without root or unshare. packaging builds the
RPM and the Debian packages.
"""
import os
import pathlib
import re
import shutil
import subprocess
import sys
import tempfile

REPO = pathlib.Path(sys.argv[1]).resolve()
GROUPS = sys.argv[2:] or ["nft", "harden", "publish", "packaging"]
RESULTS = []


def case(name, ok):
    print(("PASS " if ok else "FAIL ") + name, flush=True)
    RESULTS.append(ok)


def run(*args, **kwargs):
    kwargs.setdefault("capture_output", True)
    kwargs.setdefault("text", True)
    return subprocess.run(args, **kwargs)


def heredocs(script):
    return re.findall(r"nft -f - << 'EOF'\n(.*?)\nEOF", (REPO / "network" / script).read_text(), re.S)


def netns_usable():
    return os.geteuid() == 0 and run("unshare", "-mn", "true").returncode == 0


def in_netns(script, env=None):
    """Run a shell script in a private network and mount namespace.

    /sys is mounted again, so that it shows the interfaces of the namespace.
    """
    return run("unshare", "-mn", "bash", "-c", "mount -t sysfs sysfs /sys\n" + script, env=env)


# -------------------------------------------------------------------- nft

def group_nft():
    bridge, forward = heredocs("harden-bridge")
    with tempfile.TemporaryDirectory(prefix="ab-nft-") as td:
        td = pathlib.Path(td)
        (td / "bridge.nft").write_text(bridge + "\n")
        (td / "forward.nft").write_text(forward + "\n")
        out = {}
        for name in ("bridge", "forward"):
            p = run("nft", "-c", "--debug=netlink", "-f", str(td / f"{name}.nft"))
            case(f"harden-bridge: the {name} ruleset compiles", p.returncode == 0)
            out[name] = p.stdout + p.stderr
    case("harden-bridge: ICMPv6 rules match the upper protocol, not the first header",
         "meta load l4proto" in out["bridge"] and "network header + 6" not in out["bridge"])
    case("harden-bridge: VLAN tagged frames (802.1Q and 802.1ad) are dropped",
         "element 00000081" in out["bridge"] and "element 0000a888" in out["bridge"])
    case("harden-bridge: router redirects (137) are dropped with RS and RA",
         "element 00000085" in out["bridge"] and "element 00000086" in out["bridge"] and "element 00000089" in out["bridge"])
    case("harden-bridge: DHCPv6 is rate limited", "dhcp6-ratelimit" in out["bridge"])
    case("harden-bridge: the forward rule does not match the name prefix br-",
         "0x002d7262" not in out["forward"] and "lookup reg 1 set bridges" in out["forward"])


# ----------------------------------------------------------------- harden

def stubs(td, extra=None):
    """A directory with a modprobe that does nothing, for PATH.

    Where /dev/stdin does not exist (some sandboxes), nft -f - cannot read
    the rules from a pipe: then nft is a wrapper that reads them into a file.
    """
    bindir = td / "bin"
    bindir.mkdir()
    (bindir / "modprobe").write_text("#!/bin/sh\nexit 0\n")
    (bindir / "modprobe").chmod(0o755)
    extra = dict(extra or {})
    if not os.path.exists("/dev/stdin"):
        extra["nft"] = (
            "#!/bin/sh\n"
            'if [ "$1" = -f ] && [ "$2" = - ]; then\n'
            '    rules="$(mktemp)"; cat > "$rules"\n'
            f'    {shutil.which("nft")} -f "$rules"; status=$?; rm -f "$rules"; exit $status\n'
            "fi\n"
            f'exec {shutil.which("nft")} "$@"\n'
        )
    for name, text in extra.items():
        (bindir / name).write_text(text)
        (bindir / name).chmod(0o755)
    return bindir


def group_harden():
    if not netns_usable():
        print("SKIP harden: needs root and unshare -mn")
        return
    script = REPO / "network/harden-bridge"
    with tempfile.TemporaryDirectory(prefix="ab-harden-") as td:
        td = pathlib.Path(td)
        bindir = stubs(td)
        env = dict(os.environ, PATH=f"{bindir}:{os.environ['PATH']}")
        names = ("br-dev", "lan0", "dmz0")
        steps = "\n".join(f"ip link add {n} type bridge" for n in names)
        steps += "\n" + "\n".join(f"{script} {n} || echo harden-failed-{n}" for n in names)
        steps += "\nnft list set inet qubes-bridge-forward bridges"
        steps += "\necho isolation-drops=$(nft list table bridge qubes-isolation | grep -c drop)"
        steps += f"\n{script} lan0; echo second-run-rc=$?"
        steps += "\necho isolation-drops=$(nft list table bridge qubes-isolation | grep -c drop)"
        steps += "\necho forward-drops=$(nft list chain inet qubes-bridge-forward forward | grep -c drop)"
        out = in_netns(steps, env=env).stdout
        listed = out.split("elements = {")[-1].split("}")[0] if "elements = {" in out else ""
        case("harden-bridge: br-dev, lan0 and dmz0 are all in the forward set",
             all(re.search(rf"\b{n}\b", listed) for n in names))
        case("harden-bridge: a second run exits zero", "second-run-rc=0" in out)
        drops = re.findall(r"isolation-drops=(\d+)", out)
        case("harden-bridge: a second run adds no rule",
             len(drops) == 2 and drops[0] == drops[1] and "forward-drops=1" in out)
    with tempfile.TemporaryDirectory(prefix="ab-harden2-") as td:
        td = pathlib.Path(td)
        real_ip = shutil.which("ip")
        bindir = stubs(td, {"ip": f'#!/bin/sh\ncase "$*" in *stp_state*) exit 1;; esac\nexec {real_ip} "$@"\n'})
        env = dict(os.environ, PATH=f"{bindir}:{os.environ['PATH']}")
        p = in_netns(f"ip link add lan0 type bridge\n{script} lan0\necho rc=$?\nnft list tables", env=env)
        case("harden-bridge: a failed ip command makes it exit non-zero", "rc=0" not in p.stdout and "rc=" in p.stdout)
        case("harden-bridge: nothing is set up after a failed ip command", "qubes-isolation" not in p.stdout)


# ---------------------------------------------------------------- publish

def group_publish():
    if not netns_usable():
        print("SKIP publish: needs root and unshare -mn")
        return
    with tempfile.TemporaryDirectory(prefix="ab-publish-") as td:
        td = pathlib.Path(td)
        log = td / "qubesdb.log"
        qdb = f'#!/bin/sh\necho "$(basename "$0") $*" >> {log}\n'
        bindir = stubs(td, {"qubesdb-write": qdb, "qubesdb-rm": qdb})
        env = dict(os.environ, PATH=f"{bindir}:{os.environ['PATH']}")
        publish = td / "publish-bridge"
        # the path of harden-bridge is a variable of the script
        publish.write_text(
            (REPO / "network/publish-bridge").read_text().replace("HARDEN=/usr/lib/qubes/harden-bridge", f"HARDEN={td}/harden")
        )
        publish.chmod(0o755)
        runs = (
            ("hardening fails", "#!/bin/sh\nexit 1\n", "--all", False),
            ("hardening is missing", None, "--all", False),
            ("hardening fails on an up event", "#!/bin/sh\nexit 1\n", "lan0 up", False),
            ("hardening works", "#!/bin/sh\nexit 0\n", "--all", True),
            ("hardening works on an up event", "#!/bin/sh\nexit 0\n", "lan0 up", True),
        )
        for label, harden, args, published in runs:
            log.write_text("")
            for old in td.glob("harden"):
                old.unlink()
            if harden is not None:
                (td / "harden").write_text(harden)
                (td / "harden").chmod(0o755)
            p = in_netns(f"ip link add lan0 type bridge\n{publish} {args}\necho rc=$?", env=env)
            calls = log.read_text()
            wrote = "qubesdb-write /qubes-bridge-devices/lan0/desc" in calls
            case(f"publish-bridge: when {label}, lan0 is {'published' if published else 'not published'}", wrote == published)
        # the boot-time call reports the failure
        (td / "harden").write_text("#!/bin/sh\nexit 1\n")
        (td / "harden").chmod(0o755)
        p = in_netns(f"ip link add lan0 type bridge\n{publish} --all\necho rc=$?", env=env)
        case("publish-bridge: --all exits non-zero when a bridge was not hardened", "rc=1" in p.stdout)


# -------------------------------------------------------------- packaging

def group_packaging():
    with tempfile.TemporaryDirectory(prefix="ab-pkg-") as td:
        td = pathlib.Path(td)
        # make install-vm into a directory
        dest = td / "root"
        run("make", "-C", str(REPO), "install-vm", f"DESTDIR={dest}", check=True)
        link = dest / "etc/NetworkManager/dispatcher.d/pre-up.d/qubes-bridge-harden"
        case("make install: harden-bridge is linked into pre-up.d", link.is_symlink() and os.readlink(link) == "/usr/lib/qubes/harden-bridge")

        # RPM
        for d in ("BUILD", "RPMS", "SOURCES", "SPECS", "SRPMS"):
            (td / d).mkdir()
        version = (REPO / "version").read_text().strip()
        spec = (REPO / "rpm_spec/qubes-core-agent-linux-bridge-device.spec.in").read_text()
        spec = spec.replace("@VERSION@", version).replace("@CHANGELOG@", "* Thu Dec 31 2026 Audit - 1\n- audit")
        (td / "SPECS/b.spec").write_text(spec)
        src = td / f"qubes-core-agent-bridge-device-{version}"
        shutil.copytree(REPO, src, ignore=shutil.ignore_patterns(".git"))
        run("tar", "-czf", str(td / f"SOURCES/qubes-core-agent-bridge-device-{version}.tar.gz"), "-C", str(td), src.name, check=True)
        # %_unitdir comes from systemd-rpm-macros, which this host may lack
        build = run("rpmbuild", "--nodeps", "--define", f"_topdir {td}", "--define", "_unitdir /usr/lib/systemd/system",
                    "-bb", str(td / "SPECS/b.spec"))
        if build.returncode != 0:
            print(build.stderr[-500:])
        rpms = {p.name.split("-" + version)[0]: p for p in (td / "RPMS").rglob("*.rpm")}
        main = rpms.get("qubes-core-agent-bridge-device")
        nm = rpms.get("qubes-core-agent-bridge-device-network-manager")
        requires = run("rpm", "-qpR", str(main)).stdout.split() if main else []
        case("rpm: the package requires nftables and iproute", "nftables" in requires and "iproute" in requires)
        files = run("rpm", "-qpl", str(nm)).stdout.split() if nm else []
        case("rpm: network-manager ships the pre-up.d hook",
             "/etc/NetworkManager/dispatcher.d/pre-up.d/qubes-bridge-harden" in files)

        # Debian
        if shutil.which("dpkg-buildpackage") is None:
            print("SKIP deb: needs dpkg-buildpackage and debhelper")
            return
        deb = td / "deb"
        deb.mkdir()
        shutil.copytree(REPO, deb / "src", ignore=shutil.ignore_patterns(".git"))
        run("dpkg-buildpackage", "-us", "-uc", "-b", "-d", cwd=deb / "src")
        debs = {p.name.split("_")[0]: p for p in deb.glob("*.deb")}
        depends = run("dpkg-deb", "-f", str(debs["qubes-core-agent-bridge-device"]), "Depends").stdout
        case("deb: the package depends on nftables and iproute2", "nftables" in depends and "iproute2" in depends)
        listing = run("dpkg-deb", "-c", str(debs["qubes-core-agent-bridge-device-network-manager"])).stdout
        case("deb: network-manager ships the pre-up.d hook", "pre-up.d/qubes-bridge-harden" in listing)
        ctl = deb / "ctl"
        run("dpkg-deb", "-e", str(debs["qubes-core-agent-bridge-device-systemd"]), str(ctl))
        postinst = (ctl / "postinst").read_text() if (ctl / "postinst").exists() else ""
        case("deb: the systemd package enables qubes-publish-bridges.service",
             "deb-systemd-helper enable 'qubes-publish-bridges.service'" in postinst)


for group in GROUPS:
    globals()["group_" + group]()
sys.exit(0 if all(RESULTS) else 1)
