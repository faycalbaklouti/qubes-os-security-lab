#!/usr/bin/env python3
"""Real Linux kernel netns packet verification for Advisory 49 patches 01 & 02.

Run inside an isolated mount namespace:
    sudo unshare -m --propagation private python3 verify_adv49_netns.py
"""

import ctypes
import os
import shutil
import socket
import subprocess
import tempfile
import threading
import time

WORKDIR = "/srv/qubes-lab/runs/master-completion-20261211/sub-p3-core-agent-linux-adv49"
REPO = os.path.join(WORKDIR, "repo")
CLONE_NEWNET = 0x40000000
LIBC = ctypes.CDLL("libc.so.6", use_errno=True)


def sh(cmd, check=True, input_text=None):
    return subprocess.run(
        cmd,
        shell=isinstance(cmd, str),
        check=check,
        text=True,
        input=input_text,
        capture_output=True,
    )


def git_extract_tree(rev, dst):
    os.makedirs(dst, exist_ok=True)
    p1 = subprocess.Popen(
        ["git", "archive", rev], cwd=REPO, stdout=subprocess.PIPE
    )
    p2 = subprocess.Popen(["tar", "-x", "-C", dst], stdin=p1.stdout)
    p1.stdout.close()
    assert p1.wait() == 0 and p2.wait() == 0


def run_patch01_netns_test(label, tree_dir):
    print(f"\n=== PATCH 01 NETNS TEST [{label}] ===")
    with tempfile.TemporaryDirectory() as tmp:
        netns_dir = "/run/netns"
        os.makedirs(netns_dir, exist_ok=True)
        sh(["mount", "-t", "tmpfs", "tmpfs", netns_dir])
        try:
            for ns in ("qube", "uplink", "tunpeer"):
                sh(["ip", "netns", "add", ns])
                sh(["ip", "-n", ns, "link", "set", "lo", "up"])

            # Uplink <-> Qube (eth0)
            sh(["ip", "link", "add", "v_up", "type", "veth", "peer", "name", "eth0", "netns", "qube"])
            sh(["ip", "link", "set", "v_up", "netns", "uplink"])
            sh(["ip", "-n", "uplink", "addr", "add", "fd00:10::1/64", "dev", "v_up", "nodad"])
            sh(["ip", "-n", "qube", "addr", "add", "fd00:10::2/64", "dev", "eth0", "nodad"])
            sh(["ip", "-n", "uplink", "link", "set", "v_up", "up"])
            sh(["ip", "-n", "qube", "link", "set", "eth0", "up"])

            # Qube (tun0) <-> Tunpeer (static neighbors to model L3 VPN tunnel without NDP)
            sh(["ip", "link", "add", "v_tp", "type", "veth", "peer", "name", "tun0", "netns", "qube"])
            sh(["ip", "link", "set", "v_tp", "netns", "tunpeer"])
            sh(["ip", "-n", "tunpeer", "addr", "add", "fd00:99::2/64", "dev", "v_tp", "nodad"])
            sh(["ip", "-n", "qube", "addr", "add", "fd00:99::1/64", "dev", "tun0", "nodad"])
            sh(["ip", "-n", "tunpeer", "link", "set", "v_tp", "up"])
            sh(["ip", "-n", "qube", "link", "set", "tun0", "up"])
            mac_tp = sh(["ip", "-n", "tunpeer", "-br", "link", "show", "v_tp"]).stdout.split()[2]
            mac_q = sh(["ip", "-n", "qube", "-br", "link", "show", "tun0"]).stdout.split()[2]
            sh(["ip", "-n", "qube", "-6", "neigh", "replace", "fd00:99::2", "lladdr", mac_tp, "dev", "tun0", "nud", "permanent"])
            sh(["ip", "-n", "tunpeer", "-6", "neigh", "replace", "fd00:99::1", "lladdr", mac_q, "dev", "v_tp", "nud", "permanent"])

            etc_q = os.path.join(tmp, "etc_qubes")
            bin_q = os.path.join(tmp, "bin")
            os.makedirs(etc_q)
            os.makedirs(bin_q)
            for fn in ("qubes-ipv4.nft", "qubes-ipv6.nft", "qubes-ipv6-disabled.nft"):
                shutil.copy2(os.path.join(tree_dir, "network", fn), os.path.join(etc_q, fn))

            qdb_mode_file = os.path.join(tmp, "qdb_exit")
            with open(qdb_mode_file, "w") as f:
                f.write("2\n")
            qdb_stub = os.path.join(bin_q, "qubesdb-read")
            with open(qdb_stub, "w") as f:
                f.write(f"#!/bin/sh\nexit $(cat {qdb_mode_file})\n")
            os.chmod(qdb_stub, 0o755)

            nft_bin = shutil.which("nft")
            with open(os.path.join(tree_dir, "network", "qubes-iptables")) as f:
                ipt_src = f.read()
            ipt_test = os.path.join(tmp, "qubes-iptables")
            with open(ipt_test, "w") as f:
                f.write(
                    ipt_src.replace("IPTABLES_DATA_DIR=/etc/qubes", f"IPTABLES_DATA_DIR={etc_q}")
                    .replace("/sbin/$IPTABLES", nft_bin)
                )
            os.chmod(ipt_test, 0o755)

            sh(["ip", "netns", "exec", "qube", nft_bin, "-f", os.path.join(tree_dir, "network", "qubes-antispoof.nft")])
            env_cmd = f"PATH={bin_q}:$PATH bash {ipt_test} start"
            r_start = sh(["ip", "netns", "exec", "qube", "sh", "-c", env_cmd])
            assert r_start.returncode == 0, r_start.stderr

            tables = sh(["ip", "netns", "exec", "qube", nft_bin, "list", "tables"]).stdout.strip().splitlines()
            print("  loaded nft tables (IPv6 disabled):", tables)

            ping_up = sh(["ip", "netns", "exec", "uplink", "ping", "-6", "-c", "1", "-W", "1", "fd00:10::2"], check=False)
            up_ok = ping_up.returncode == 0
            up_msg = "ANSWERED (unsolicited IPv6 accepted)" if up_ok else "DROPPED (0 received)"
            print(f"  uplink -> qube unsolicited ping6 fd00:10::2: {up_msg}")

            custom_fwd = sh(
                ["ip", "netns", "exec", "qube", nft_bin, "add", "rule", "ip6", "qubes", "custom-forward", "oifname", "eth0", "counter", "drop"],
                check=False,
            )
            print(f"  nft add rule ip6 qubes custom-forward ...: rc={custom_fwd.returncode}")

            ping_tun_out = sh(["ip", "netns", "exec", "qube", "ping", "-6", "-c", "1", "-W", "1", "fd00:99::2"], check=False)
            ping_tun_in = sh(["ip", "netns", "exec", "tunpeer", "ping", "-6", "-c", "1", "-W", "1", "fd00:99::1"], check=False)
            print(f"  qube -> tunpeer outbound ping6: rc={ping_tun_out.returncode}; tunpeer -> qube unsolicited ping6: rc={ping_tun_in.returncode}")

            with open(qdb_mode_file, "w") as f:
                f.write("0\n")
            sh(["ip", "netns", "exec", "qube", "sh", "-c", env_cmd])
            tables_after_enable = sh(["ip", "netns", "exec", "qube", nft_bin, "list", "tables"]).stdout.strip().splitlines()
            print("  loaded nft tables after enabling IPv6:", tables_after_enable)

            return {
                "has_qbs_filter_when_disabled": "table ip6 qbs-filter" in tables,
                "uplink_ping_answered": up_ok,
                "custom_forward_rc": custom_fwd.returncode,
                "tun_out_ok": ping_tun_out.returncode == 0,
                "tun_in_answered": ping_tun_in.returncode == 0,
                "qbs_filter_removed_on_enable": "table ip6 qbs-filter" not in tables_after_enable,
            }
        finally:
            sh(["umount", "-l", netns_dir], check=False)


def start_dns_responders_in_uplink(ns_name, counts, stop_evt):
    orig_ns = open("/proc/self/ns/net", "rb")
    target_ns = open(f"/run/netns/{ns_name}", "rb")
    sockets = []
    try:
        assert LIBC.setns(target_ns.fileno(), CLONE_NEWNET) == 0
        for tag, ip in (("old", "198.51.100.1"), ("new", "203.0.113.2")):
            us = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
            us.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            us.bind((ip, 53))
            us.settimeout(0.2)
            sockets.append(("udp", tag, us))

            ts = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
            ts.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
            ts.bind((ip, 53))
            ts.listen(8)
            ts.settimeout(0.2)
            sockets.append(("tcp", tag, ts))
    finally:
        assert LIBC.setns(orig_ns.fileno(), CLONE_NEWNET) == 0
        orig_ns.close()
        target_ns.close()

    def udp_loop(tag, sock_obj):
        while not stop_evt.is_set():
            try:
                data, addr = sock_obj.recvfrom(512)
            except socket.timeout:
                continue
            except OSError:
                break
            counts[f"udp_{tag}"] += 1
            sock_obj.sendto(f"ANS_{tag.upper()}:".encode() + data, addr)

    def tcp_client_loop(tag, conn):
        conn.settimeout(0.2)
        try:
            while not stop_evt.is_set():
                try:
                    data = conn.recv(512)
                except socket.timeout:
                    continue
                if not data:
                    break
                counts[f"tcp_{tag}"] += 1
                conn.sendall(f"ANS_{tag.upper()}:".encode() + data)
        except OSError:
            pass
        finally:
            conn.close()

    def tcp_accept_loop(tag, sock_obj):
        while not stop_evt.is_set():
            try:
                conn, _ = sock_obj.accept()
            except socket.timeout:
                continue
            except OSError:
                break
            threading.Thread(target=tcp_client_loop, args=(tag, conn), daemon=True).start()

    for proto, tag, s in sockets:
        fn = udp_loop if proto == "udp" else tcp_accept_loop
        threading.Thread(target=fn, args=(tag, s), daemon=True).start()

    return sockets


def open_socket_in_ns(ns_name, sock_type):
    orig_ns = open("/proc/self/ns/net", "rb")
    target_ns = open(f"/run/netns/{ns_name}", "rb")
    try:
        assert LIBC.setns(target_ns.fileno(), CLONE_NEWNET) == 0
        return socket.socket(socket.AF_INET, sock_type)
    finally:
        assert LIBC.setns(orig_ns.fileno(), CLONE_NEWNET) == 0
        orig_ns.close()
        target_ns.close()


def run_patch02_netns_test(label, tree_dir):
    print(f"\n=== PATCH 02 NETNS TEST (WITH FLOWTABLE [OFFLOAD]) [{label}] ===")
    with tempfile.TemporaryDirectory() as tmp:
        netns_dir = "/run/netns"
        os.makedirs(netns_dir, exist_ok=True)
        sh(["mount", "-t", "tmpfs", "tmpfs", netns_dir])
        stop_evt = threading.Event()
        srv_sockets = []
        try:
            for ns in ("appvm", "netvm", "uplink"):
                sh(["ip", "netns", "add", ns])
                sh(["ip", "-n", ns, "link", "set", "lo", "up"])

            sh(["ip", "link", "add", "eth0", "netns", "appvm", "type", "veth", "peer", "name", "vif1.0", "netns", "netvm"])
            sh(["ip", "-n", "netvm", "link", "set", "dev", "vif1.0", "group", "2", "up"])
            sh(["ip", "-n", "netvm", "addr", "add", "10.138.1.1/32", "dev", "vif1.0"])
            sh(["ip", "-n", "netvm", "route", "add", "10.137.0.2/32", "dev", "vif1.0"])
            sh(["ip", "-n", "appvm", "link", "set", "dev", "eth0", "up"])
            sh(["ip", "-n", "appvm", "addr", "add", "10.137.0.2/32", "dev", "eth0"])
            sh(["ip", "-n", "appvm", "route", "add", "10.138.1.1/32", "dev", "eth0"])
            sh(["ip", "-n", "appvm", "route", "add", "default", "via", "10.138.1.1", "dev", "eth0"])

            sh(["ip", "link", "add", "eth0", "netns", "netvm", "type", "veth", "peer", "name", "eth0", "netns", "uplink"])
            sh(["ip", "-n", "netvm", "link", "set", "dev", "eth0", "group", "1", "up"])
            sh(["ip", "-n", "netvm", "addr", "add", "192.0.2.2/24", "dev", "eth0"])
            sh(["ip", "-n", "netvm", "route", "add", "default", "via", "192.0.2.1", "dev", "eth0"])
            sh(["ip", "-n", "uplink", "link", "set", "dev", "eth0", "up"])
            sh(["ip", "-n", "uplink", "addr", "add", "192.0.2.1/24", "dev", "eth0"])
            sh(["ip", "-n", "uplink", "addr", "add", "198.51.100.1/32", "dev", "lo"])
            sh(["ip", "-n", "uplink", "addr", "add", "203.0.113.2/32", "dev", "lo"])

            sh(["ip", "netns", "exec", "netvm", "sysctl", "-qw", "net.ipv4.ip_forward=1"])
            sh(["ip", "netns", "exec", "netvm", "sysctl", "-qw", "net.ipv4.conf.vif1/0.proxy_arp=1"])

            nft_bin = shutil.which("nft")
            sh(["ip", "netns", "exec", "netvm", nft_bin, "-f", os.path.join(tree_dir, "network", "qubes-antispoof.nft")])
            sh(["ip", "netns", "exec", "netvm", nft_bin, "add", "element", "ip", "qubes", "downstream", "{ 10.137.0.2 }"])
            sh(["ip", "netns", "exec", "netvm", nft_bin, "add", "element", "ip", "qubes", "allowed", "{ \"vif1.0\" . 10.137.0.2 }"])
            sh(["ip", "netns", "exec", "netvm", nft_bin, "-f", os.path.join(tree_dir, "network", "qubes-ipv4.nft")])
            accel_rules = """
table inet qubes-nat-accel {
   flowtable qubes-accel {
      hook ingress priority filter
      devices = { eth0, vif1.0 }
   }
   chain qubes-accel {
      type filter hook forward priority filter + 5; policy accept;
      meta l4proto { tcp, udp } iifgroup 2 oifgroup 1 flow add @qubes-accel
      counter
   }
}
"""
            sh(["ip", "netns", "exec", "netvm", nft_bin, "-f", "-"], input_text=accel_rules)

            pymod = os.path.join(tmp, "pymod")
            os.makedirs(pymod)
            with open(os.path.join(pymod, "qubesdb.py"), "w") as f:
                f.write(
                    "class QubesDB:\n"
                    "    def read(self, k):\n"
                    "        return {'/qubes-netvm-primary-dns': b'10.139.1.1',\n"
                    "                '/qubes-netvm-secondary-dns': b'10.139.1.2'}.get(k)\n"
                )
            with open(os.path.join(pymod, "dbus.py"), "w") as f:
                f.write(
                    "class _E(Exception):\n"
                    "    def get_dbus_name(self):\n"
                    "        return 'org.freedesktop.DBus.Error.NoReply'\n"
                    "class exceptions:\n"
                    "    DBusException = _E\n"
                    "def SystemBus():\n"
                    "    raise _E()\n"
                )

            resolv_file = os.path.join(tmp, "resolv.conf")
            dnat_script = os.path.join(tree_dir, "network", "qubes-setup-dnat-to-ns")

            def run_dnat(resolv_contents):
                with open(resolv_file, "w") as rf:
                    rf.write(resolv_contents)
                cmd = (
                    f"unshare -m sh -c 'mount --bind {resolv_file} /etc/resolv.conf && "
                    f"PYTHONPATH={pymod} python3 {dnat_script}'"
                )
                return sh(["ip", "netns", "exec", "netvm", "sh", "-c", cmd], check=False)

            counts = {"udp_old": 0, "udp_new": 0, "tcp_old": 0, "tcp_new": 0}
            srv_sockets = start_dns_responders_in_uplink("uplink", counts, stop_evt)

            r1 = run_dnat("nameserver 198.51.100.1\n")
            assert r1.returncode == 0, r1.stderr

            udp_sock = open_socket_in_ns("appvm", socket.SOCK_DGRAM)
            udp_sock.settimeout(0.5)
            udp_sock.connect(("10.139.1.1", 53))

            tcp_sock = open_socket_in_ns("appvm", socket.SOCK_STREAM)
            tcp_sock.settimeout(0.5)
            tcp_sock.connect(("10.139.1.1", 53))

            for i in range(3):
                udp_sock.send(f"q_warm_{i}".encode())
                ans = udp_sock.recv(256).decode()
                assert ans.startswith("ANS_OLD:"), ans
            tcp_sock.sendall(b"tcp_warm_1")
            assert tcp_sock.recv(256).decode().startswith("ANS_OLD:")

            ct_before = sh(["ip", "netns", "exec", "netvm", "conntrack", "-L"]).stdout.strip()
            print("  conntrack -L before DNS switch:")
            for line in ct_before.splitlines():
                print("    " + line)

            for k in counts:
                counts[k] = 0
            r2 = run_dnat("nameserver 203.0.113.2\n")
            assert r2.returncode == 0, r2.stderr

            ct_after_switch = sh(["ip", "netns", "exec", "netvm", "conntrack", "-L"]).stdout.strip()
            print("  conntrack -L immediately after DNS switch:")
            print("    " + (ct_after_switch.replace("\n", "\n    ") if ct_after_switch else "(empty - 0 stale entries)"))

            udp_replies_after_switch = []
            for i in range(2):
                udp_sock.send(f"q_after_switch_{i}".encode())
                udp_replies_after_switch.append(udp_sock.recv(256).decode())

            tcp_old_alive = False
            try:
                tcp_sock.sendall(b"tcp_after_switch")
                t_rep = tcp_sock.recv(256).decode()
                if t_rep.startswith("ANS_OLD:"):
                    tcp_old_alive = True
            except (socket.timeout, OSError):
                tcp_old_alive = False

            snap_switch = dict(counts)
            print(f"  after switch -> persistent UDP replies={udp_replies_after_switch}, counts={snap_switch}, tcp_old_alive={tcp_old_alive}")

            for k in counts:
                counts[k] = 0
            r3 = run_dnat("# empty resolv.conf -> drop\n")
            assert r3.returncode == 0, r3.stderr

            dropped_answers = 0
            for i in range(2):
                try:
                    udp_sock.send(f"q_after_drop_{i}".encode())
                    _ = udp_sock.recv(256)
                    dropped_answers += 1
                except (socket.timeout, OSError):
                    pass
            snap_drop = dict(counts)
            print(f"  after switch to drop -> persistent UDP answers_received={dropped_answers}, counts={snap_drop}")

            udp_sock.close()
            tcp_sock.close()
            return {
                "had_offload": "[OFFLOAD]" in ct_before,
                "switch_counts": snap_switch,
                "tcp_old_alive": tcp_old_alive,
                "drop_counts": snap_drop,
                "drop_answers": dropped_answers,
            }
        finally:
            stop_evt.set()
            for _, _, s in srv_sockets:
                s.close()
            time.sleep(0.05)
            sh(["umount", "-l", netns_dir], check=False)


def main():
    with tempfile.TemporaryDirectory() as trees:
        t_main = os.path.join(trees, "main")
        t_pr01 = os.path.join(trees, "pr01")
        t_pr02 = os.path.join(trees, "pr02")
        git_extract_tree("origin/main", t_main)
        git_extract_tree("pr-01-ipv6-disabled", t_pr01)
        git_extract_tree("pr-02-dnat-conntrack", t_pr02)

        p1_pre = run_patch01_netns_test("PRE-FIX (origin/main)", t_main)
        p1_post = run_patch01_netns_test("POST-FIX (pr-01-ipv6-disabled)", t_pr01)

        assert not p1_pre["has_qbs_filter_when_disabled"] and p1_pre["uplink_ping_answered"], p1_pre
        assert (
            p1_post["has_qbs_filter_when_disabled"]
            and not p1_post["uplink_ping_answered"]
            and p1_post["custom_forward_rc"] == 0
            and p1_post["tun_out_ok"]
            and not p1_post["tun_in_answered"]
            and p1_post["qbs_filter_removed_on_enable"]
        ), p1_post
        print("\n>>> PATCH 01 NETNS VERDICT: PRE-FIX FAIL -> POST-FIX PASS CONFIRMED <<<")

        p2_pre = run_patch02_netns_test("PRE-FIX (origin/main)", t_main)
        p2_post = run_patch02_netns_test("POST-FIX (pr-02-dnat-conntrack)", t_pr02)

        assert p2_pre["had_offload"], "Expected [OFFLOAD] flow before switch"
        assert p2_pre["switch_counts"]["udp_old"] == 2 and p2_pre["switch_counts"]["udp_new"] == 0, p2_pre
        assert p2_pre["tcp_old_alive"], p2_pre
        assert p2_pre["drop_counts"]["udp_old"] == 2, p2_pre

        assert p2_post["had_offload"], "Expected [OFFLOAD] flow before switch"
        assert p2_post["switch_counts"]["udp_old"] == 0 and p2_post["switch_counts"]["udp_new"] == 2, p2_post
        assert not p2_post["tcp_old_alive"] and p2_post["switch_counts"]["tcp_old"] == 0, p2_post
        assert p2_post["drop_counts"]["udp_old"] == 0 and p2_post["drop_counts"]["udp_new"] == 0 and p2_post["drop_answers"] == 0, p2_post
        print("\n>>> PATCH 02 NETNS VERDICT: PRE-FIX FAIL -> POST-FIX PASS CONFIRMED <<<")


if __name__ == "__main__":
    main()
