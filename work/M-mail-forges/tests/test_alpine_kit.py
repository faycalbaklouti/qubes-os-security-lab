import crypt
import importlib.machinery
import importlib.util
import io
import json
import os
import re
import shutil
import stat
import subprocess
import sys
import types
from pathlib import Path

import pytest
import yaml

BASE = Path("/srv/qubes-lab/runs/master-completion-20261211/sub-p6b-sibling-and-dependents-carbon")
MODE = os.environ.get("TARGET_MODE", "postfix")
assert MODE in ("prefix", "postfix")
TREE = Path(os.environ["KIT_TREE"])


def load_module_from_path(mod_name: str, file_path: Path):
    loader = importlib.machinery.SourceFileLoader(mod_name, str(file_path))
    spec = importlib.util.spec_from_loader(mod_name, loader)
    assert spec is not None
    mod = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = mod
    loader.exec_module(mod)
    return mod


# ===========================================================================
# 1. ALPINE SIBLING TESTS (ALP-01 .. ALP-04)
# ===========================================================================

def test_alp01_git_remote_qubes_enforces_qrexec_service_argument(tmp_path):
    """Verify git-remote-qubes honors trusted QREXEC_SERVICE_ARGUMENT over untrusted stdin repo path."""
    src_up = BASE / "src" / "qports-upstreams" / "git-remote-qubes-0.1.1"
    work_copy = tmp_path / "git-remote-qubes"
    shutil.copytree(src_up, work_copy)
    patch_path = TREE / "alpine" / "qports" / "git-remote-qubes" / "do-not-use-systemd.patch"
    subprocess.run(["patch", "-p1", "-i", str(patch_path)], cwd=work_copy, check=True, capture_output=True)

    sys.path.insert(0, str(work_copy / "src"))
    try:
        server = load_module_from_path(
            f"gitremotequbes_server_{MODE}",
            work_copy / "src" / "gitremotequbes" / "server.py",
        )
        client = load_module_from_path(
            f"gitremotequbes_client_{MODE}",
            work_copy / "src" / "gitremotequbes" / "client.py",
        )

        # Verify pure-Python escape/unescape matches /usr/bin/systemd-escape if present
        if hasattr(client, "systemd_escape") and hasattr(server, "systemd_unescape"):
            for sample in ("/srv/git/allowed_repo", "/home/user/my-repo.git", "/srv/.hidden/repo"):
                sysd_esc = subprocess.check_output(
                    ["systemd-escape", "--", sample], text=True
                ).rstrip("\n")
                assert client.systemd_escape(sample) == sysd_esc
                assert server.systemd_unescape(sysd_esc) == sample

        # Simulate dom0 enforcing QREXEC_SERVICE_ARGUMENT="-srv-git-allowed"
        # while untrusted client VM requests "/srv/git/other_repo" on stdin
        untrusted_payload = "origin /srv/git/other_repo"
        fake_stdin = io.StringIO(f"{len(untrusted_payload)}\n{untrusted_payload}connect git-upload-pack\n")
        fake_stdout = io.StringIO()
        exec_calls = []

        orig_stdin, orig_stdout = sys.stdin, sys.stdout
        orig_execvp = os.execvp
        orig_copier_b = server.gitremotequbes.copier.b
        old_env = os.environ.get("QREXEC_SERVICE_ARGUMENT")
        try:
            os.environ["QREXEC_SERVICE_ARGUMENT"] = "-srv-git-allowed"
            sys.stdin = fake_stdin
            sys.stdout = fake_stdout
            server.gitremotequbes.copier.b = lambda _f: None

            def fake_execvp(prog, argv):
                exec_calls.append((prog, argv))
                raise SystemExit(0)

            os.execvp = fake_execvp
            with pytest.raises(SystemExit):
                server.main()
        finally:
            sys.stdin, sys.stdout = orig_stdin, orig_stdout
            os.execvp = orig_execvp
            server.gitremotequbes.copier.b = orig_copier_b
            if old_env is None:
                os.environ.pop("QREXEC_SERVICE_ARGUMENT", None)
            else:
                os.environ["QREXEC_SERVICE_ARGUMENT"] = old_env

        assert len(exec_calls) == 1
        assert exec_calls[0][1][2] == "/srv/git/allowed", (
            f"QREXEC_SERVICE_ARGUMENT ignored! Executed git against {exec_calls[0][1][2]!r}"
        )
    finally:
        sys.path.pop(0)


def test_alp02_alpine_builder_https_verified_bootstrap_and_fstab_nosuid():
    """Verify Alpine bootstrap uses HTTPS without --allow-untrusted and /rw has nosuid,nodev."""
    qba = TREE / "alpine" / "qubes-builder-alpine"
    qp = TREE / "alpine" / "qports"

    prep = (qba / "prepare-chroot-base").read_text()
    assert "http://dl-cdn.alpinelinux.org" not in prep, "Plain-HTTP mirror used in prepare-chroot-base"
    assert "--allow-untrusted" not in prep, "apk.static called with --allow-untrusted"
    assert "https://dl-cdn.alpinelinux.org/alpine" in prep

    ci_build = (qp / ".forgejo" / "bin" / "build.sh").read_text()
    assert "http://dl-cdn.alpinelinux.org" not in ci_build, "Plain-HTTP mirror in qports CI build.sh"

    iq = (qba / "scripts" / "04_install_qubes.sh").read_text()
    for mnt_point in ("/rw\t", "/home ", "/dev/shm "):
        matching = [ln for ln in iq.splitlines() if mnt_point.strip() in ln.split()]
        assert matching, f"Missing fstab line for {mnt_point}"
        opts = matching[0].split()[3]
        assert "nosuid" in opts and "nodev" in opts, (
            f"Mount {mnt_point.strip()} missing nosuid,nodev in fstab: {matching[0]}"
        )


def test_alp03_alpine_vm_core_firewall_dnat_and_updates_proxy(tmp_path):
    """Verify Alpine OpenRC firewall dependencies, dnat-to-ns without systemctl crash, and port 8082 gating."""
    vm_core = TREE / "alpine" / "qports" / "qubes-vm-core"

    ipt_rc = (vm_core / "qubes-iptables.openrc").read_text()
    assert ipt_rc.startswith("#!/sbin/openrc-run"), "qubes-iptables.openrc is not an OpenRC service"
    assert "qubes-ipv4.nft" in ipt_rc or "/usr/lib/qubes/init/qubes-iptables" in ipt_rc

    fw_rc = (vm_core / "qubes-firewall.openrc").read_text()
    assert ". /usr/lib/qubes/init/functions" in fw_rc, "qubes-firewall.openrc fails to source init/functions"
    assert "need qubes-sysinit" in fw_rc and "need qubes-iptables" in fw_rc, (
        "qubes-firewall.openrc missing need qubes-sysinit / qubes-iptables (fail-open)"
    )

    fwd_rc = (vm_core / "qubes-updates-proxy-forwarder.openrc").read_text()
    assert "need qubes-sysinit" in fwd_rc
    active_lines = [ln.strip() for ln in fwd_rc.splitlines() if not ln.strip().startswith("#")]
    assert any("qsvc qubes-updates-proxy" in ln for ln in active_lines), (
        "qubes-updates-proxy-forwarder does not abort when qubes-updates-proxy is active"
    )
    assert any("qsvc updates-proxy-setup" in ln for ln in active_lines), (
        "qubes-updates-proxy-forwarder runs unconditionally without updates-proxy-setup"
    )

    up_rc = (vm_core / "qubes-updates-proxy.openrc").read_text()
    assert up_rc.startswith("#!/sbin/openrc-run")
    assert "if ! qsvc qubes-updates-proxy" in up_rc

    # Test qubes-setup-dnat-to-ns in an environment without systemctl (like Alpine)
    dnat_src = BASE / "src" / "qports-upstreams" / "core-agent-4.3.48" / "network" / "qubes-setup-dnat-to-ns"
    dnat_copy = tmp_path / "network" / "qubes-setup-dnat-to-ns"
    dnat_copy.parent.mkdir(parents=True)
    shutil.copy2(dnat_src, dnat_copy)
    dnat_patch = vm_core / "dnat-to-ns-use-openrc.patch"
    if dnat_patch.exists():
        subprocess.run(["patch", "-p1", "-i", str(dnat_patch)], cwd=tmp_path, check=True, capture_output=True)

    stub_qdb = types.ModuleType("qubesdb")

    class FakeQDB:
        def read(self, key):
            if key == "/qubes-netvm-primary-dns":
                return b"10.139.1.1"
            if key == "/qubes-netvm-secondary-dns":
                return b"10.139.1.2"
            return None

    stub_qdb.QubesDB = FakeQDB
    sys.modules["qubesdb"] = stub_qdb

    mod = load_module_from_path(f"dnat_ns_{MODE}", dnat_copy)
    mod.get_dns_resolved = lambda: []
    nft_calls = []
    orig_exists = os.path.exists
    orig_check_output = subprocess.check_output
    orig_call = subprocess.call
    orig_execvp = os.execvp
    try:
        os.path.exists = lambda p: True if p == "/run/qubes-service/qubes-firewall" else orig_exists(p)

        def fake_check_output(cmd, *a, **kw):
            raise subprocess.CalledProcessError(1, cmd)

        def fake_call(cmd, *a, **kw):
            raise FileNotFoundError(2, "No such file or directory", cmd[0])

        os.execvp = lambda prog, argv: nft_calls.append((prog, argv))
        subprocess.check_output = fake_check_output
        subprocess.call = fake_call
        mod.install_firewall_rules([])
    finally:
        os.path.exists = orig_exists
        subprocess.check_output = orig_check_output
        subprocess.call = orig_call
        os.execvp = orig_execvp

    assert len(nft_calls) == 1 and nft_calls[0][0] == "nft", "nft was never reached!"
    nft_ruleset = nft_calls[0][1][2]
    table_only = nft_ruleset.split("table ip qubes {", 1)[1]
    subprocess.run(
        ["sudo", "/usr/sbin/nft", "-c", "-f", "-"],
        input="table ip qubes {" + table_only,
        text=True,
        check=True,
    )


def test_alp04_alpine_input_proxy_busybox_ash_and_combo_routing(tmp_path):
    """Execute qubes-input-sender.openrc variable expansion inside real Alpine BusyBox sh/sed container."""
    ip_dir = TREE / "alpine" / "qports" / "qubes-input-proxy"
    sender_rc = ip_dir / "qubes-input-sender.openrc"

    res = subprocess.run(
        [
            "podman",
            "run",
            "--rm",
            "-v",
            f"{sender_rc}:/tmp/sender.openrc:ro",
            "alpine:latest",
            "/bin/sh",
            "-c",
            (
                "mkdir -p /usr/lib/qubes /run/qubes-input-proxy-env && "
                "printf '#!/bin/sh\\necho QREXEC_ARG=+1-1+046d-c52b > \"$2\"\\n' > /usr/lib/qubes/input-proxy-arg && "
                "chmod +x /usr/lib/qubes/input-proxy-arg && "
                "RC_SVCNAME=qubes-input-sender.mouse.event0 && "
                "eval \"$(sed '1d; /^start_pre/,$d; /^depend/,$d' /tmp/sender.openrc)\" && "
                "printf '%s\\n' \"$command_args\""
            ),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    out = res.stdout.strip()
    assert "qubes.Inputumouse" not in out, f"BusyBox sed \\u bug corrupted RPC name: {out}"
    assert "qubes.InputMouse+1-1+046d-c52b" in out, f"Missing QREXEC_ARG or wrong RPC name: {out}"

    up_trig = BASE / "src" / "qports-upstreams" / "input-proxy-1.0.47" / "qubes-rpc" / "qubes-input-trigger"
    trig_work = tmp_path / "qubes-rpc" / "qubes-input-trigger"
    trig_work.parent.mkdir(parents=True)
    shutil.copy2(up_trig, trig_work)
    subprocess.run(
        ["patch", "-p1", "-i", str(ip_dir / "qubes-input-trigger_use-openrc.patch")],
        cwd=tmp_path,
        check=True,
        capture_output=True,
    )
    trig_txt = trig_work.read_text()
    assert "qubes-input-sender.keyboard-mouse" in trig_txt


# ===========================================================================
# 2. KICKSECURE / WHONIX SIBLING TESTS (KS-01 .. KS-03)
# ===========================================================================

def test_ks01_onion_grater_regex_precedence_client_isolation_and_merger(tmp_path):
    """Verify onion-grater top-level '|' anchor, cross-VM onion isolation, 40_bisq DisableNetwork, and merger."""
    for mod_name in ("psutil", "stem", "stem.connection", "stem.control", "stem.response", "stem.response.events"):
        if mod_name not in sys.modules:
            sys.modules[mod_name] = types.ModuleType(mod_name)
    sys.modules["stem"].SocketClosed = type("SocketClosed", (Exception,), {})
    sys.modules["stem"].SocketError = type("SocketError", (Exception,), {})
    sys.modules["stem"].StreamStatus = types.SimpleNamespace(NEW="NEW", NEWRESOLVE="NEWRESOLVE", FAILED="FAILED", CLOSED="CLOSED")
    sys.modules["stem"].CircStatus = types.SimpleNamespace(CLOSED="CLOSED")
    sys.modules["stem"].response = sys.modules["stem.response"]
    sys.modules["stem.response"].events = sys.modules["stem.response.events"]
    sys.modules["stem.response.events"].StreamEvent = type("StreamEvent", (), {})
    sys.modules["stem.response.events"].CircuitEvent = type("CircuitEvent", (), {})

    og_dir = TREE / "kicksecure" / "onion-grater"
    og_mod = load_module_from_path(f"onion_grater_{MODE}", og_dir / "usr" / "lib" / "onion-grater")
    og_mod.GLOBAL_ARGS = types.SimpleNamespace(
        disable_filtering=False, print_requests=False, print_responses=False, debug=False
    )

    class FakeController:
        def __init__(self):
            self.sent = []

        def msg(self, text):
            self.sent.append(text)
            if text.startswith("ADD_ONION"):
                body = "250-ServiceID=aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\r\n250 OK\r\n"
            elif text == "GETINFO onions/current":
                body = (
                    "250+onions/current=\r\n"
                    "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\r\n"
                    "bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb\r\n"
                    ".\r\n250 OK\r\n"
                )
            else:
                body = "250 OK\r\n"
            return types.SimpleNamespace(raw_content=lambda: body)

    def make_session(ip_addr, allowed_commands, allowed_events=None):
        ctrl = FakeController()
        wbuf = io.BytesIO()
        handler = types.SimpleNamespace(
            allowed_commands=allowed_commands,
            allowed_events=allowed_events or {},
            client_address=(ip_addr, 45000),
            client_pid=None,
            controller=ctrl,
            debug_log=lambda *a, **kw: None,
            filter_name="test",
            connect_to_real_control_port=lambda: ctrl,
            tor_browser_mode=False,
            request=None,
            server_address=("10.137.0.1", 9051),
            wfile=wbuf,
        )
        return og_mod.FilteredControlPortProxySession(handler), ctrl, wbuf

    # (a) Top-level '|' alternation anchor check
    sess_re, _, _ = make_session("10.137.0.11", {"GETINFO": [{"pattern": "version|status/circuit-established"}]})
    assert sess_re.get_rule("GETINFO", "version") is not None
    assert sess_re.get_rule("GETINFO", "version config-text") is None, (
        "Top-level '|' alternation bypassed '$' anchor in get_rule()!"
    )

    # (b) 40_bisq.yml must not permit SETCONF DisableNetwork=1
    bisq_data = yaml.safe_load(
        (og_dir / "usr" / "share" / "doc" / "onion-grater-merger" / "examples" / "40_bisq.yml").read_text()
    )[0]
    h = og_mod.FilteredControlPortProxyHandler.__new__(og_mod.FilteredControlPortProxyHandler)
    h.allowed_commands = {}
    h.add_allowed_commands(bisq_data.get("commands", {}))
    sess_bisq, _, _ = make_session("10.137.0.11", h.allowed_commands)
    assert sess_bisq.get_rule("SETCONF", "DisableNetwork=1") is None, (
        "40_bisq.yml allows any AppVM to shut down sys-whonix Tor via SETCONF DisableNetwork=1!"
    )

    # (c) Cross-qube ADD_ONION / DEL_ONION / GETINFO onions/current / HS_DESC isolation
    cmds = {
        "ADD_ONION": [{"pattern": r"NEW:ED25519-V3 Port=80,17600", "replacement": "NEW:ED25519-V3 Port=80,{client-address}:17600"}],
        "DEL_ONION": [{"pattern": r"\S+"}],
        "GETINFO": [{"pattern": "onions/current"}],
    }
    sess_a, ctrl_a, _ = make_session("10.137.0.11", cmds)
    sess_b, ctrl_b, wbuf_b = make_session("10.137.0.12", cmds)

    reqs_a = [b"ADD_ONION NEW:ED25519-V3 Port=80,17600\r\n", b""]
    sess_a.get_client_request = lambda: reqs_a.pop(0)
    sess_a.handle()
    assert any("ADD_ONION" in s for s in ctrl_a.sent)

    reqs_b = [
        b"GETINFO onions/current\r\n",
        b"DEL_ONION aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa\r\n",
        b"",
    ]
    sess_b.get_client_request = lambda: reqs_b.pop(0)
    sess_b.handle()
    resp_b = wbuf_b.getvalue().decode("ascii")
    assert "aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa" not in resp_b, (
        f"AppVM B leaked AppVM A's hosted onion via GETINFO onions/current: {resp_b!r}"
    )
    assert not any(s.startswith("DEL_ONION") for s in ctrl_b.sent), (
        "AppVM B was allowed to DEL_ONION AppVM A's hidden service!"
    )

    wbuf_b.seek(0)
    wbuf_b.truncate(0)
    fake_hs_event = types.SimpleNamespace(
        type="HS_DESC",
        address="bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb",
        raw_content=lambda: "650 HS_DESC REQUESTED bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb NO_AUTH\r\n",
    )
    sess_b.event_cb(fake_hs_event)
    assert b"bbbbbbbb" not in wbuf_b.getvalue(), "HS_DESC event leaked non-owned .onion address to AppVM B!"

    # (d) onion-grater-merger must not crash when merging 40_wahay.yml (None event)
    merger_mod = load_module_from_path(f"onion_grater_merger_{MODE}", og_dir / "usr" / "lib" / "onion-grater-merger")
    whonix_def = yaml.safe_load(
        (TREE / "kicksecure" / "anon-gw-anonymizer-config" / "etc" / "onion-grater-merger.d" / "30_whonix-default.yml").read_text()
    )[0]
    wahay_def = yaml.safe_load(
        (og_dir / "usr" / "share" / "doc" / "onion-grater-merger" / "examples" / "40_wahay.yml").read_text()
    )[0]
    merged = merger_mod.merge_yml(whonix_def, wahay_def)
    assert isinstance(merged, dict)
    assert "apparmor-profiles" in whonix_def, "30_whonix-default.yml missing apparmor-profiles qualifier"


def test_ks02_whonix_workstation_firewall_blocks_ipv6_udp_egress(tmp_path):
    """Verify whonix-workstation-firewall rejects non-TCP IPv6 (e.g. IPv6 UDP) and validates via nft -c."""
    wf_repo = TREE / "kicksecure" / "whonix-firewall"
    fw_dir = tmp_path / "wf"
    fw_dir.mkdir()
    ws_script = (wf_repo / "usr" / "bin" / "whonix-workstation-firewall").read_text()

    common_copy = tmp_path / "firewall-common"
    common_txt = (wf_repo / "usr" / "libexec" / "whonix-firewall" / "firewall-common").read_text()
    common_txt = common_txt.replace('firewall_dir="/var/lib/whonix-firewall"', f'firewall_dir="{fw_dir}"')
    common_txt = common_txt.replace("/etc/whonix_firewall.d/*.conf", f"{wf_repo}/etc/whonix_firewall.d/*.conf")
    common_copy.write_text(common_txt)

    runner = tmp_path / "run_ws_fw.sh"
    runner.write_text(
        ws_script.replace(
            "source /usr/libexec/whonix-firewall/firewall-common",
            f"source {common_copy}",
        )
    )
    runner.chmod(0o755)

    fake_bin = tmp_path / "bin"
    fake_bin.mkdir()
    safe_rm = fake_bin / "safe-rm"
    safe_rm.write_text("#!/bin/sh\nexec /bin/rm \"$@\"\n")
    safe_rm.chmod(0o755)
    env = os.environ.copy()
    env["HELPER_SCRIPTS_PATH"] = "/srv/qubes-lab/repos/helper-scripts"
    env["PATH"] = f"{fake_bin}:/srv/qubes-lab/repos/helper-scripts/usr/bin:{env['PATH']}"

    subprocess.run(["bash", str(runner), "-n"], env=env, check=True, capture_output=True)
    nft_out = (fw_dir / "firewall.nft").read_text()

    subprocess.run(["sudo", "/usr/sbin/nft", "-c", "-f", str(fw_dir / "firewall.nft")], check=True)

    # Live netns packet proof: load firewall.nft in an isolated network namespace
    # and attempt to send an IPv6 UDP packet as user 'nobody' (uid 65534, non-excluded).
    probe_py = tmp_path / "probe_ipv6.py"
    probe_py.write_text(
        "import os, socket\n"
        "os.setgid(65534); os.setuid(65534)\n"
        "s = socket.socket(socket.AF_INET6, socket.SOCK_DGRAM)\n"
        "try:\n"
        "    s.sendto(b'LEAK_PROBE', ('2001:db8:9::53', 53))\n"
        "    print('IPV6_UDP_LEAKED')\n"
        "except OSError as e:\n"
        "    print('IPV6_UDP_BLOCKED:' + type(e).__name__)\n"
    )
    tmp_path.chmod(0o755)
    probe_py.chmod(0o644)
    live_probe = subprocess.run(
        [
            "sudo",
            "unshare",
            "-n",
            "bash",
            "-c",
            (
                f"set -e; "
                f"ip link set lo up; "
                f"ip link add eth0 type dummy; "
                f"ip link set eth0 up; "
                f"ip -6 addr add 2001:db8:1::2/64 dev eth0 nodad; "
                f"ip -6 route add default dev eth0; "
                f"/usr/sbin/nft -f {fw_dir / 'firewall.nft'}; "
                f"python3 {probe_py}"
            ),
        ],
        capture_output=True,
        text=True,
        check=True,
    )
    assert "IPV6_UDP_BLOCKED" in live_probe.stdout, (
        f"Live netns test: IPv6 UDP egress packet LEAKED past whonix-workstation-firewall! stdout={live_probe.stdout!r}"
    )
    assert "meta l4proto != tcp counter reject" in nft_out


def test_ks03_privleap_stream_stdin_does_not_bleed_across_actions(tmp_path):
    """Verify StreamStdin=true on one action does not leak into subsequent actions in the same conf file."""
    pl_dir = TREE / "kicksecure" / "privleap" / "usr" / "lib" / "python3" / "dist-packages"
    sys.path.insert(0, str(pl_dir))
    try:
        for k in list(sys.modules):
            if k == "privleap" or k.startswith("privleap."):
                sys.modules.pop(k, None)
        from privleap.privleap import PrivleapCommon

        conf = tmp_path / "test.conf"
        conf.write_text(
            "[action:first-with-stdin]\n"
            "Command=/usr/bin/true\n"
            "AuthorizedUsers=root\n"
            "StreamStdin=true\n\n"
            "[action:second-no-stdin]\n"
            "Command=/usr/bin/true\n"
            "AuthorizedUsers=root\n"
        )
        orig_check = PrivleapCommon.check_secure_file_permissions
        PrivleapCommon.check_secure_file_permissions = staticmethod(lambda _fd: True)
        try:
            parsed = PrivleapCommon.parse_config_file(conf)
            assert not isinstance(parsed, str), f"Unexpected parse error: {parsed}"
            actions = parsed[0]
            assert len(actions) == 2
            assert actions[0].stream_stdin is True
            assert actions[1].stream_stdin is False, (
                "StreamStdin=true bled into subsequent action [action:second-no-stdin]!"
            )

            dup_conf = tmp_path / "dup.conf"
            dup_conf.write_text(
                "[action:dup-stdin]\n"
                "Command=/usr/bin/true\n"
                "AuthorizedUsers=root\n"
                "StreamStdin=true\n"
                "StreamStdin=false\n"
            )
            dup_res = PrivleapCommon.parse_config_file(dup_conf)
            assert isinstance(dup_res, str) and "Multiple 'StreamStdin'" in dup_res
        finally:
            PrivleapCommon.check_secure_file_permissions = orig_check
    finally:
        sys.path.pop(0)


# ===========================================================================
# 3. QUBES DEPENDENTS TESTS (DEP-01 .. DEP-04)
# ===========================================================================

def test_dep01_builderv2_rejects_buildinfo_traversal_and_inrelease_forgery(tmp_path):
    """Verify update-rpmbuildinfo and sign_deb reject path traversal and injected APT InRelease headers."""
    qb_dir = TREE / "dependents" / "qubes-builderv2"
    urb = qb_dir / "qubesbuilder" / "plugins" / "sign_rpm" / "scripts" / "update-rpmbuildinfo"

    secret_outside = tmp_path / "outside_secret.txt"
    secret_outside.write_text("BUILDER_HOST_SECRET_CONTENT\n")

    rpm_dir = tmp_path / "rpm"
    rpm_dir.mkdir()
    (rpm_dir / "demo-1.0-1.fc41.x86_64.rpm").write_bytes(b"FAKE_RPM")

    fake_gpg = tmp_path / "fake-gpg"
    fake_gpg.write_text("#!/bin/sh\ncat\n")
    fake_gpg.chmod(0o755)

    mal_bi = rpm_dir / "demo.buildinfo"
    mal_bi.write_text(
        "Format: 0.2-rpm\n"
        "Suite: bookworm\n"
        "Codename: bookworm\n"
        "Components: main\n"
        "Checksums-Sha256:\n"
        " 0000000000000000000000000000000000000000000000000000000000000000 10 ../outside_secret.txt\n"
    )
    proc = subprocess.run([str(urb), str(mal_bi), str(fake_gpg), "DEAD"], capture_output=True, text=True)
    assert proc.returncode != 0, (
        f"update-rpmbuildinfo signed path-traversal + InRelease forgery! Output:\n{mal_bi.read_text()}"
    )

    good_bi = rpm_dir / "good.buildinfo"
    good_bi.write_text(
        "Format: 0.2-rpm\n"
        "Source: demo\n"
        "Version: 1.0-1.fc41\n"
        "Architecture: x86_64\n"
        "Checksums-Sha256:\n"
        " 0000000000000000000000000000000000000000000000000000000000000000 8 demo-1.0-1.fc41.x86_64.rpm\n"
    )
    subprocess.run([str(urb), str(good_bi), str(fake_gpg), "DEAD"], check=True, capture_output=True, text=True)
    assert "Signed-Checksums-Sha256:" in good_bi.read_text()

    sys.path.insert(0, str(qb_dir))
    try:
        for k in list(sys.modules):
            if k == "qubesbuilder" or k.startswith("qubesbuilder."):
                sys.modules.pop(k, None)
        import qubesbuilder.plugins.sign_deb as sdeb_mod
        assert hasattr(sdeb_mod, "validate_untrusted_deb_control_files"), (
            "sign_deb lacks untrusted .changes/.buildinfo validation before debsign!"
        )
        deb_dir = tmp_path / "deb"
        deb_dir.mkdir()
        (deb_dir / "pkg_1.0_amd64.deb").write_bytes(b"DEB")
        (deb_dir / "pkg_1.0.dsc").write_text("Format: 3.0 (native)\n")
        (deb_dir / "pkg_1.0_amd64.buildinfo").write_text(
            "Format: 1.0\nSuite: bookworm\nCodename: bookworm\nComponents: main\n"
        )
        (deb_dir / "pkg_1.0_amd64.changes").write_text(
            "Format: 1.8\nFiles:\n d41d8cd98f00b204e9800998ecf8427e 3 main optional pkg_1.0_amd64.deb\n"
        )
        binfo = {
            "packages": ["pkg_1.0_amd64.deb"],
            "dsc": "pkg_1.0.dsc",
            "debian": "pkg_1.0.tar.xz",
            "buildinfo": "pkg_1.0_amd64.buildinfo",
            "changes": "pkg_1.0_amd64.changes",
        }
        with pytest.raises(sdeb_mod.SignError):
            sdeb_mod.validate_untrusted_deb_control_files(deb_dir, binfo)
    finally:
        sys.path.pop(0)


def test_dep02_antievilmaid_label_traversal_symlink_mount_and_secret_perms(tmp_path):
    """Verify qubes-antievilmaid rejects LABEL traversal, symlinked /aem, 0644 secrets, and slot 0 overwrite."""
    aem_dir = TREE / "dependents" / "qubes-antievilmaid"
    lib_path = aem_dir / "sbin" / "anti-evil-maid-lib"
    unseal_txt = (aem_dir / "90anti-evil-maid" / "anti-evil-maid-unseal").read_text()
    seal_txt = (aem_dir / "sbin" / "anti-evil-maid-seal").read_text()
    tpm2_txt = (aem_dir / "sbin" / "anti-evil-maid-lib-tpm2").read_text()
    spec_txt = (aem_dir / "anti-evil-maid.spec.in").read_text()

    assert "umask 077" in unseal_txt and "umask 077" in seal_txt, "Missing umask 077 in AEM unseal/seal"
    assert "%attr(0700,root,root) %dir /var/lib/anti-evil-maid" in spec_txt
    assert 'str:$(cat "$SRK_PASSWORD_CACHE")' not in tpm2_txt, "SRK password exposed on process argv"
    assert "nosuid,nodev,noexec" in unseal_txt and "nosuid,nodev,noexec" in seal_txt

    res = subprocess.run(
        [
            "bash",
            "-c",
            f"""
            set -e
            source {lib_path}
            AEM_DIR="{tmp_path}/aem_state"
            TPMS_DIR="{tmp_path}/tpms"
            mkdir -p "$AEM_DIR" "$TPMS_DIR/tpm0/aem.usb"
            echo "data" > "$TPMS_DIR/tpm0/aem.usb/secret.txt.sealed2"

            if validatelabel "aem/../../qubes"; then
                echo "FAIL_LABEL_TRAVERSAL"
                exit 1
            fi
            validatelabel "aem.usb"

            assignslottosuffix ".one"
            assignslottosuffix ".two"
            s1=$(suffixtoslot ".one")
            s2=$(suffixtoslot ".two")
            if [ "$s1" = "$s2" ]; then
                echo "FAIL_SLOT_COLLISION:$s1:$s2"
                exit 1
            fi

            mkdir -p "{tmp_path}/mnt" "{tmp_path}/victim/tpms"
            touch "{tmp_path}/victim/tpms/keep_me"
            ln -s "{tmp_path}/victim" "{tmp_path}/mnt/aem"
            if synctpms "aem.usb" "{tmp_path}/mnt" 2>/dev/null; then
                echo "FAIL_SYMLINK_SYNC"
                exit 1
            fi
            test -f "{tmp_path}/victim/tpms/keep_me"
            """,
        ],
        capture_output=True,
        text=True,
    )
    assert res.returncode == 0, f"AEM security test failed: {res.stdout} {res.stderr}"


def test_dep03_salt_sys_gui_no_hardcoded_123456_and_no_world_readable_rclocal():
    """Verify sys-gui-gpu & sys-gui-vnc do not set password '123456' or expose hash in 0755 rc.local."""
    salt_dir = TREE / "dependents" / "qubes-mgmt-salt-dom0-virtual-machines"
    weak_hash = "$1$eByLDWM4$RgCTKI9aKAsNSbKopFSZ11"
    assert crypt.crypt("123456", "$1$eByLDWM4$") == weak_hash

    for rel in ("pillar/qvm/sys-gui-gpu.sls", "pillar/qvm/sys-gui-vnc.sls"):
        txt = (salt_dir / rel).read_text()
        assert weak_hash not in txt, f"{rel} still hardcodes MD5 password '123456' ({weak_hash})!"

    for rel in ("qvm/sys-gui-gpu-vm.sls", "qvm/sys-gui-vnc-vm.sls"):
        txt = (salt_dir / rel).read_text()
        assert "/rw/config/rc.local:" not in txt, f"{rel} writes dom0 shadow hash into world-readable /rw/config/rc.local!"
        assert "mode: '0700'" in txt


def test_dep04_securedrop_workstation_private_key_perms_and_usb_export(tmp_path):
    """Verify tails_import never writes 0644 sd-journalist.sec to /tmp and copy_pub_key_to_usb blocks traversal/root."""
    sdw_dir = TREE / "dependents" / "securedrop-workstation"

    stub_qa = types.ModuleType("qubesadmin")
    stub_qa.Qubes = lambda: None
    stub_qa_exc = types.ModuleType("qubesadmin.exc")
    stub_qa_exc.QubesException = Exception
    stub_qa_vm = types.ModuleType("qubesadmin.vm")
    stub_qa_vm.QubesVM = object
    stub_qa.exc = stub_qa_exc
    stub_qa.vm = stub_qa_vm
    sys.modules["qubesadmin"] = stub_qa
    sys.modules["qubesadmin.exc"] = stub_qa_exc
    sys.modules["qubesadmin.vm"] = stub_qa_vm

    sys.path.insert(0, str(sdw_dir))
    try:
        for k in list(sys.modules):
            if k == "securedrop_manage" or k.startswith("securedrop_manage."):
                sys.modules.pop(k, None)
        import securedrop_manage.tails_import as ti

        cfg_dir = tmp_path / "sd-config"
        cfg_dir.mkdir()
        ti.CONFIG_PATH = cfg_dir
        ti.SUBMISSION_KEY_FILENAME = f"sd-test-{os.getpid()}.sec"
        leak_tmp = Path("/tmp") / ti.SUBMISSION_KEY_FILENAME
        leak_tmp.unlink(missing_ok=True)

        valid_fpr = "A" * 40
        orig_co = subprocess.check_output
        try:
            def fake_co(cmd, *a, **kw):
                if "-K" in cmd[-1]:
                    return f"sec:u:4096:1:1234:1:0::u:::\nfpr:::::::::{valid_fpr}:\n"
                return "-----BEGIN PGP PRIVATE KEY BLOCK-----\nSECRET\n-----END PGP PRIVATE KEY BLOCK-----\n"

            subprocess.check_output = fake_co
            old_umask = os.umask(0o022)
            try:
                ti.import_submission_key()
            finally:
                os.umask(old_umask)

            existed_in_tmp = leak_tmp.exists()
            leak_tmp.unlink(missing_ok=True)
            assert not existed_in_tmp, "Unencrypted sd-journalist.sec was left behind in world-readable /tmp!"

            written_key = cfg_dir / ti.SUBMISSION_KEY_FILENAME
            mode = stat.S_IMODE(written_key.stat().st_mode)
            assert mode == 0o600, f"sd-journalist.sec created with insecure mode {oct(mode)} instead of 0o600!"
        finally:
            subprocess.check_output = orig_co

        sk_mod = load_module_from_path(
            f"sd_sub_key_{MODE}",
            sdw_dir / "files" / "securedrop-submission-key.py",
        )
        pub_file = tmp_path / "sd-journalist.pub"
        pub_file.write_text("-----BEGIN PGP PUBLIC KEY BLOCK-----\nPUB\n-----END PGP PUBLIC KEY BLOCK-----\n")
        sk_mod.DOM0_PUB_KEY_PATH = pub_file

        class FakeVaultVM:
            name = "vault"

            def __init__(self, responses):
                self.responses = list(responses)
                self.run_calls = []

            def run_service_for_stdio(self, svc):
                assert svc == "qubes.SelectDirectory"
                return (self.responses.pop(0), b"")

            def run(self, cmd, input=None, **kwargs):
                self.run_calls.append((cmd, kwargs))

        orig_sub_run = subprocess.run
        try:
            subprocess.run = lambda *a, **kw: types.SimpleNamespace(returncode=0)

            inputs = iter(["y"])
            orig_input = __builtins__["input"] if isinstance(__builtins__, dict) else __builtins__.input
            if isinstance(__builtins__, dict):
                __builtins__["input"] = lambda _p="": next(inputs)
            else:
                __builtins__.input = lambda _p="": next(inputs)
            try:
                vm = FakeVaultVM([b"/media/user/../../etc/cron.d\n", b"/media/user/USB DISK\n"])
                sk_mod.copy_pub_key_to_usb(vm, overwrite=True)
            finally:
                if isinstance(__builtins__, dict):
                    __builtins__["input"] = orig_input
                else:
                    __builtins__.input = orig_input

            for cmd, kw in vm.run_calls:
                assert "cron.d" not in cmd, f"Path traversal accepted by copy_pub_key_to_usb: {cmd}"
                assert kw.get("user") != "root", f"USB write executed as root inside vault: {cmd} {kw}"
            assert any("USB DISK" in cmd for cmd, _ in vm.run_calls), "USB drive with space in volume label failed!"
        finally:
            subprocess.run = orig_sub_run
    finally:
        sys.path.pop(0)
