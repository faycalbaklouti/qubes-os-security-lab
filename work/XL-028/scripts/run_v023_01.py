import os
import re
import subprocess
import sys
import time


def sh(cmd, check=True, timeout=180):
    t0 = time.monotonic()
    p = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    dt = time.monotonic() - t0
    if check and p.returncode != 0:
        raise RuntimeError(
            f"CMD FAILED ({p.returncode}, {dt:.2f}s): {cmd}\nSTDOUT:\n{p.stdout}\nSTDERR:\n{p.stderr}"
        )
    return p.returncode, p.stdout, p.stderr, dt


def domid_of(name):
    rc, out, _, _ = sh(f"xl domid {name}", check=False)
    if rc != 0:
        return None
    return int(out.strip())


def wait_guest_ready(name, timeout=45):
    t0 = time.monotonic()
    while time.monotonic() - t0 < timeout:
        did = domid_of(name)
        if did is not None:
            rc, out, _, _ = sh(f"xenstore-read /local/domain/{did}/data/ready", check=False)
            if rc == 0 and out.strip() == "1":
                return did
        time.sleep(0.2)
    log_path = f"/var/log/xen/console/guest-{name}.log"
    tail = open(log_path, errors="replace").read()[-2000:] if os.path.exists(log_path) else "(no console log)"
    raise RuntimeError(f"Guest {name} did not become ready within {timeout}s.\nConsole tail:\n{tail}")


_seq = 0


def strip_ts(text):
    return "\n".join(re.sub(r"^\[\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\] ", "", l) for l in text.splitlines())


def guest_exec(name, did, cmd, timeout=45):
    global _seq
    _seq += 1
    seq = str(_seq)
    log_path = f"/var/log/xen/console/guest-{name}.log"
    payload = f"{seq}:{cmd}"
    subprocess.run(
        ["xenstore-write", f"/local/domain/{did}/data/req", payload],
        text=True,
        capture_output=True,
        check=True,
    )
    t0 = time.monotonic()
    done_val = None
    while time.monotonic() - t0 < timeout:
        rc, out, _, _ = sh(f"xenstore-read /local/domain/{did}/data/done", check=False)
        if rc == 0 and out.strip().startswith(f"{seq}:"):
            done_val = out.strip()
            break
        time.sleep(0.1)
    if done_val is None:
        tail = open(log_path, errors="replace").read()[-2000:] if os.path.exists(log_path) else "(no console log)"
        raise RuntimeError(f"guest_exec timed out for {name} seq={seq} cmd={cmd}\nConsole tail:\n{tail}")
    time.sleep(0.25)
    raw = strip_ts(open(log_path, errors="replace").read().replace("\r", ""))
    m = re.search(rf"===CMD_BEGIN {seq}===\n(.*?)===CMD_END {seq} rc=(-?\d+)===", raw, re.S)
    if not m:
        return int(done_val.split(":", 1)[1]), raw[-2000:]
    return int(m.group(2)), m.group(1)


def write_cfg(path, lines):
    with open(path, "w") as f:
        f.write("\n".join(lines) + "\n")


def main():
    kver = os.uname().release
    print("=== DOM0 ENVIRONMENT ===")
    for c in [
        "date -u",
        "hostname",
        "cat /proc/sys/kernel/random/boot_id",
        "cat /sys/kernel/mm/ksm/run 2>/dev/null || echo N/A",
        "uname -a",
        "xl info | grep -E 'xen_version|xen_extra|xen_scheduler|virt_caps|cc_compiler|total_memory|nr_cpus'",
        "ls -la /usr/lib/libxenlight.so* /usr/sbin/xl",
        "valgrind --version",
        "nft --version",
    ]:
        _, out, err, _ = sh(c, check=False)
        print(f"$ {c}\n{(out + err).strip()}")

    sh(
        "nft -f - <<'NFT'\n"
        "flush ruleset\n"
        "table ip qubes {\n"
        "  set downstream { type ipv4_addr; }\n"
        "  set allowed { type ifname . ipv4_addr; }\n"
        "}\n"
        "NFT",
        check=True,
    )
    sh("mkdir -p /run/xen-hotplug && rm -f /var/log/xen/vif-xl028.log /var/log/xen/console/guest-*.log", check=False)

    for nm in ["client-ctrl", "client1", "client2", "client3", "client4", "drvdom"]:
        sh(f"xl destroy {nm}", check=False)

    print("\n=== CHECK 0: DOM0-BACKED VIF CONTROL (NORMAL-USE + DETACH) ===")
    write_cfg(
        "/root/client-ctrl.cfg",
        [
            'type = "pvh"',
            'name = "client-ctrl"',
            "memory = 256",
            "vcpus = 1",
            f'kernel = "/boot/vmlinuz-{kver}"',
            f'ramdisk = "/boot/initrd.img-{kver}"',
            'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
            'disk = [ "file:/root/client.img,xvda,rw" ]',
            'vif = [ "ip=10.137.0.20,script=vif-xl028" ]',
        ],
    )
    sh("xl create -e /root/client-ctrl.cfg")
    ctrl_id = wait_guest_ready("client-ctrl")
    print(f"client-ctrl domid={ctrl_id}")
    rc, out = guest_exec(
        "client-ctrl",
        ctrl_id,
        "ip link set eth0 up && ip addr replace 10.137.0.20/32 dev eth0 && ip route replace 10.137.0.1/32 dev eth0 && ping -c 2 -W 2 10.137.0.1",
    )
    print(f"[client-ctrl ping rc={rc}]\n{out.strip()}")
    _, out, _, _ = sh("nft list set ip qubes allowed; nft list set ip qubes downstream")
    print(f"[dom0 nft BEFORE detach]\n{out.strip()}")

    rc, out, err, dt = sh("xl -vvv network-detach client-ctrl 0", check=False)
    print(f"[dom0 xl -vvv network-detach client-ctrl 0: rc={rc}, elapsed={dt:.2f}s]")
    for line in (out + err).splitlines():
        if any(k in line.lower() for k in ["error", "timed out", "calling hotplug", "vif-xl028", "offline"]):
            print("  " + line)
    _, out, _, _ = sh("cat /var/log/xen/vif-xl028.log; nft list set ip qubes allowed; nft list set ip qubes downstream; xenstore-ls /local/domain/0/backend/vif 2>&1 || true", check=False)
    print(f"[dom0 state AFTER detach]\n{out.strip()}")
    sh("xl destroy client-ctrl", check=False)

    print("\n=== BOOT DRIVER DOMAIN drvdom (driver_domain = 1) ===")
    write_cfg(
        "/root/drvdom.cfg",
        [
            'type = "pvh"',
            'name = "drvdom"',
            "memory = 512",
            "vcpus = 1",
            "driver_domain = 1",
            f'kernel = "/boot/vmlinuz-{kver}"',
            f'ramdisk = "/boot/initrd.img-{kver}"',
            'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
            'disk = [ "file:/root/drvdom.img,xvda,rw" ]',
        ],
    )
    sh("xl create -e /root/drvdom.cfg")
    drv_id = wait_guest_ready("drvdom")
    print(f"drvdom domid={drv_id}")

    rc, out = guest_exec(
        "drvdom",
        drv_id,
        "rm -f /var/log/xen/xldevd.log /var/log/xen/vif-xl028.log; "
        "xenstore-read /libxl 2>&1 || true; "
        "/usr/sbin/xl devd; sleep 1; ps -ef | grep '[x]l devd'",
    )
    print(f"[drvdom init rc={rc}]\n{out.strip()}")

    print("\n=== RUN 1: DRIVER-DOMAIN VIF NORMAL-USE + NON-FORCED xl network-detach ===")
    write_cfg(
        "/root/client1.cfg",
        [
            'type = "pvh"',
            'name = "client1"',
            "memory = 256",
            "vcpus = 1",
            f'kernel = "/boot/vmlinuz-{kver}"',
            f'ramdisk = "/boot/initrd.img-{kver}"',
            'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
            'disk = [ "file:/root/client.img,xvda,rw" ]',
            'vif = [ "backend=drvdom,ip=10.137.0.14,script=vif-xl028" ]',
        ],
    )
    sh("xl create -e /root/client1.cfg")
    c1_id = wait_guest_ready("client1")
    print(f"client1 domid={c1_id}")
    rc, out = guest_exec(
        "client1",
        c1_id,
        "ip link set eth0 up && ip addr replace 10.137.0.14/32 dev eth0 && ip route replace 10.137.0.1/32 dev eth0 && ping -c 2 -W 2 10.137.0.1",
    )
    print(f"[RUN 1 normal-use ping rc={rc}]\n{out.strip()}")
    _, out = guest_exec(
        "drvdom",
        drv_id,
        "cat /var/log/xen/vif-xl028.log; nft list set ip qubes allowed; nft list set ip qubes downstream",
    )
    print(f"[RUN 1 drvdom BEFORE detach]\n{out.strip()}")

    rc, out, err, dt = sh("xl -vvv network-detach client1 0", check=False)
    print(f"[RUN 1 dom0 xl -vvv network-detach client1 0: rc={rc}, elapsed={dt:.2f}s]")
    for line in (out + err).splitlines():
        if any(k in line.lower() for k in ["error", "timed out", "failed", "assuming driver", "xswait timeout"]):
            print("  " + line)

    _, out = guest_exec(
        "drvdom",
        drv_id,
        "echo '--- xldevd.log ---'; cat /var/log/xen/xldevd.log; "
        "echo '--- vif-xl028.log ---'; cat /var/log/xen/vif-xl028.log; "
        "echo '--- nft allowed ---'; nft list set ip qubes allowed; "
        "echo '--- nft downstream ---'; nft list set ip qubes downstream",
    )
    print(f"[RUN 1 drvdom AFTER network-detach]\n{out.strip()}")
    _, xs_out, xs_err, _ = sh(f"xenstore-ls /local/domain/{drv_id}/backend/vif/{c1_id}/0 2>&1 | head -n 10 || true", check=False)
    print(f"[RUN 1 dom0 xenstore backend/vif/{c1_id}/0 AFTER network-detach]\n{(xs_out + xs_err).strip()}")
    sh("xl destroy client1", check=False)

    print("\n=== RUN 2: DRIVER-DOMAIN VIF CLIENT DESTROY (xl -vvv destroy) ===")
    write_cfg(
        "/root/client2.cfg",
        [
            'type = "pvh"',
            'name = "client2"',
            "memory = 256",
            "vcpus = 1",
            f'kernel = "/boot/vmlinuz-{kver}"',
            f'ramdisk = "/boot/initrd.img-{kver}"',
            'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
            'disk = [ "file:/root/client.img,xvda,rw" ]',
            'vif = [ "backend=drvdom,ip=10.137.0.15,script=vif-xl028" ]',
        ],
    )
    sh("xl create -e /root/client2.cfg")
    c2_id = wait_guest_ready("client2")
    print(f"client2 domid={c2_id}")
    rc, out = guest_exec(
        "client2",
        c2_id,
        "ip link set eth0 up && ip addr replace 10.137.0.15/32 dev eth0 && ip route replace 10.137.0.1/32 dev eth0 && ping -c 2 -W 2 10.137.0.1",
    )
    print(f"[RUN 2 normal-use ping rc={rc}]\n{out.strip()}")
    rc, out, err, dt = sh("xl -vvv destroy client2", check=False)
    print(f"[RUN 2 dom0 xl -vvv destroy client2: rc={rc}, elapsed={dt:.2f}s]")
    for line in (out + err).splitlines():
        if any(k in line.lower() for k in ["error", "timed out", "failed", "assuming driver", "xswait timeout", "force"]):
            print("  " + line)
    _, out = guest_exec(
        "drvdom",
        drv_id,
        "echo '--- xldevd.log ---'; cat /var/log/xen/xldevd.log; "
        "echo '--- vif-xl028.log ---'; cat /var/log/xen/vif-xl028.log; "
        "echo '--- nft allowed ---'; nft list set ip qubes allowed; "
        "echo '--- nft downstream ---'; nft list set ip qubes downstream",
    )
    print(f"[RUN 2 drvdom AFTER destroy]\n{out.strip()}")
    _, xs_out, xs_err, _ = sh(f"xenstore-ls /local/domain/{drv_id}/backend/vif/{c2_id} 2>&1 || true", check=False)
    print(f"[RUN 2 dom0 xenstore backend/vif/{c2_id} AFTER destroy]\n{(xs_out + xs_err).strip()}")

    print("\n=== RUN 3: DRIVER-DOMAIN BLOCK DETACH (vbd) + 3RD VIF DETACH ===")
    rc, loop_out = guest_exec("drvdom", drv_id, "truncate -s 4M /tmp/blk3.img && losetup --find --show /tmp/blk3.img")
    loopdev = loop_out.strip().splitlines()[-1].strip()
    print(f"drvdom loopdev={loopdev}")
    write_cfg(
        "/root/client3.cfg",
        [
            'type = "pvh"',
            'name = "client3"',
            "memory = 256",
            "vcpus = 1",
            f'kernel = "/boot/vmlinuz-{kver}"',
            f'ramdisk = "/boot/initrd.img-{kver}"',
            'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
            f'disk = [ "file:/root/client.img,xvda,rw", "format=raw,vdev=xvdb,access=rw,backend=drvdom,backendtype=phy,target={loopdev}" ]',
            'vif = [ "backend=drvdom,ip=10.137.0.16,script=vif-xl028" ]',
        ],
    )
    sh("xl create -e /root/client3.cfg")
    c3_id = wait_guest_ready("client3")
    print(f"client3 domid={c3_id}")
    rc, out = guest_exec(
        "client3",
        c3_id,
        "ls -la /dev/xvdb; ip link set eth0 up && ip addr replace 10.137.0.16/32 dev eth0 && ip route replace 10.137.0.1/32 dev eth0 && ping -c 2 -W 2 10.137.0.1",
    )
    print(f"[RUN 3 normal-use vbd + ping rc={rc}]\n{out.strip()}")

    rc, out, err, dt = sh("xl -vvv block-detach client3 xvdb", check=False)
    print(f"[RUN 3 dom0 xl -vvv block-detach client3 xvdb: rc={rc}, elapsed={dt:.2f}s]")
    for line in (out + err).splitlines():
        if any(k in line.lower() for k in ["error", "timed out", "failed", "assuming driver", "xswait timeout"]):
            print("  " + line)
    _, xs_out, xs_err, _ = sh(f"xenstore-ls /local/domain/{drv_id}/backend/vbd/{c3_id} 2>&1 | head -n 12 || true", check=False)
    print(f"[RUN 3 dom0 xenstore backend/vbd/{c3_id} AFTER block-detach]\n{(xs_out + xs_err).strip()}")

    rc, out, err, dt = sh("xl -vvv network-detach client3 0", check=False)
    print(f"[RUN 3 dom0 xl -vvv network-detach client3 0: rc={rc}, elapsed={dt:.2f}s]")
    for line in (out + err).splitlines():
        if any(k in line.lower() for k in ["error", "timed out", "failed", "assuming driver", "xswait timeout"]):
            print("  " + line)
    _, out = guest_exec(
        "drvdom",
        drv_id,
        "echo '--- xldevd.log ---'; cat /var/log/xen/xldevd.log; "
        "echo '--- vif-xl028.log ---'; cat /var/log/xen/vif-xl028.log; "
        "echo '--- nft allowed ---'; nft list set ip qubes allowed; "
        "echo '--- nft downstream ---'; nft list set ip qubes downstream",
    )
    print(f"[RUN 3 drvdom AFTER vbd + vif detach]\n{out.strip()}")
    sh("xl destroy client3", check=False)
    guest_exec("drvdom", drv_id, f"losetup -d {loopdev} 2>/dev/null || true")

    print("\n=== CHECK 4: VALGRIND ON xl devd (X44-0218-02 UAF TRIGGERED BY V-023-01) ===")
    rc, out = guest_exec(
        "drvdom",
        drv_id,
        "pkill -f 'xl devd' || true; sleep 0.5; "
        "rm -f /var/log/xen/valgrind-xldevd.log /var/log/xen/xldevd-vg.out; "
        "nohup valgrind --track-origins=yes --num-callers=20 --log-file=/var/log/xen/valgrind-xldevd.log "
        "/usr/sbin/xl -vvv devd -F > /var/log/xen/xldevd-vg.out 2>&1 < /dev/null & "
        "echo $! > /tmp/vg.pid; sleep 3; ps -ef | grep valgrind | grep -v grep || true",
    )
    print(f"[CHECK 4 start valgrind xl devd rc={rc}]\n{out.strip()}")

    write_cfg(
        "/root/client4.cfg",
        [
            'type = "pvh"',
            'name = "client4"',
            "memory = 256",
            "vcpus = 1",
            f'kernel = "/boot/vmlinuz-{kver}"',
            f'ramdisk = "/boot/initrd.img-{kver}"',
            'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
            'disk = [ "file:/root/client.img,xvda,rw" ]',
            'vif = [ "backend=drvdom,ip=10.137.0.17,script=vif-xl028" ]',
        ],
    )
    sh("xl create -e /root/client4.cfg")
    c4_id = wait_guest_ready("client4")
    print(f"client4 domid={c4_id}")
    rc, out = guest_exec(
        "client4",
        c4_id,
        "ip link set eth0 up && ip addr replace 10.137.0.17/32 dev eth0 && ip route replace 10.137.0.1/32 dev eth0 && ping -c 2 -W 2 10.137.0.1",
    )
    print(f"[CHECK 4 client4 ping rc={rc}]\n{out.strip()}")
    rc, out, err, dt = sh("xl -vvv network-detach client4 0", check=False)
    print(f"[CHECK 4 network-detach client4 0: rc={rc}, elapsed={dt:.2f}s]")
    sh("xl destroy client4", check=False)

    rc, out = guest_exec(
        "drvdom",
        drv_id,
        "kill -INT $(cat /tmp/vg.pid) 2>/dev/null || kill -TERM $(cat /tmp/vg.pid) 2>/dev/null || true; "
        "sleep 2; "
        "echo '--- xldevd-vg.out tail ---'; tail -n 50 /var/log/xen/xldevd-vg.out 2>&1 || true; "
        "echo '--- valgrind-xldevd.log ---'; cat /var/log/xen/valgrind-xldevd.log 2>&1 || true",
    )
    print(f"[CHECK 4 valgrind output rc={rc}]\n{out.strip()}")

    sh("xl destroy drvdom", check=False)
    print("\n=== ALL CHECKS COMPLETE ===")


if __name__ == "__main__":
    main()
