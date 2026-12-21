import os
import re
import subprocess
import time


def sh(cmd, check=True, timeout=180):
    t0 = time.monotonic()
    p = subprocess.run(cmd, shell=True, text=True, capture_output=True, timeout=timeout)
    dt = time.monotonic() - t0
    if check and p.returncode != 0:
        raise RuntimeError(f"CMD FAILED ({p.returncode}, {dt:.2f}s): {cmd}\nSTDOUT:\n{p.stdout}\nSTDERR:\n{p.stderr}")
    return p.returncode, p.stdout, p.stderr, dt


def domid_of(name):
    rc, out, _, _ = sh(f"xl domid {name}", check=False)
    return int(out.strip()) if rc == 0 else None


def wait_guest_ready(name, timeout=45):
    t0 = time.monotonic()
    while time.monotonic() - t0 < timeout:
        did = domid_of(name)
        if did is not None:
            rc, out, _, _ = sh(f"xenstore-read /local/domain/{did}/data/ready", check=False)
            if rc == 0 and out.strip() == "1":
                return did
        time.sleep(0.2)
    raise RuntimeError(f"Guest {name} did not become ready")


_seq = 100


def strip_ts(text):
    return "\n".join(re.sub(r"^\[\d{4}-\d{2}-\d{2} \d{2}:\d{2}:\d{2}\] ", "", l) for l in text.splitlines())


def guest_exec(name, did, cmd, timeout=45):
    global _seq
    _seq += 1
    seq = str(_seq)
    log_path = f"/var/log/xen/console/guest-{name}.log"
    subprocess.run(["xenstore-write", f"/local/domain/{did}/data/req", f"{seq}:{cmd}"], check=True)
    t0 = time.monotonic()
    done_val = None
    while time.monotonic() - t0 < timeout:
        rc, out, _, _ = sh(f"xenstore-read /local/domain/{did}/data/done", check=False)
        if rc == 0 and out.strip().startswith(f"{seq}:"):
            done_val = out.strip()
            break
        time.sleep(0.1)
    if done_val is None:
        raise RuntimeError(f"guest_exec timeout {name} seq={seq}")
    time.sleep(0.25)
    raw = strip_ts(open(log_path, errors="replace").read().replace("\r", ""))
    m = re.search(rf"===CMD_BEGIN {seq}===\n(.*?)===CMD_END {seq} rc=(-?\d+)===", raw, re.S)
    if not m:
        return int(done_val.split(":", 1)[1]), raw[-4000:]
    return int(m.group(2)), m.group(1)


def main():
    kver = os.uname().release
    sh("mkdir -p /run/xen-hotplug && rm -f /var/log/xen/console/guest-drvdom.log /var/log/xen/console/guest-clientvg*.log", check=False)
    for nm in ["clientvg1", "clientvg2", "clientvg3", "drvdom"]:
        sh(f"xl destroy {nm}", check=False)

    sh("xl create -e /root/drvdom.cfg")
    drv_id = wait_guest_ready("drvdom")
    print(f"drvdom domid={drv_id}")

    rc, out = guest_exec(
        "drvdom",
        drv_id,
        "rm -f /var/log/xen/valgrind-xldevd.log /var/log/xen/xldevd-vg.out /var/log/xen/vif-xl028.log; "
        "nohup valgrind --track-origins=yes --num-callers=20 --log-file=/var/log/xen/valgrind-xldevd.log "
        "/usr/sbin/xl -vvv devd -F > /var/log/xen/xldevd-vg.out 2>&1 < /dev/null & "
        "echo $! > /tmp/vg.pid; sleep 3; cat /tmp/vg.pid; ps -ef | grep -E 'valgrind|xl' | grep -v grep || true",
    )
    print(f"[start valgrind xl devd rc={rc}]\n{out.strip()}")

    for i in (1, 2, 3):
        cname = f"clientvg{i}"
        ip = f"10.137.0.{30 + i}"
        cfg = f"/root/{cname}.cfg"
        with open(cfg, "w") as f:
            f.write("\n".join([
                'type = "pvh"',
                f'name = "{cname}"',
                "memory = 256",
                "vcpus = 1",
                f'kernel = "/boot/vmlinuz-{kver}"',
                f'ramdisk = "/boot/initrd.img-{kver}"',
                'extra = "console=hvc0 root=/dev/xvda rw net.ifnames=0 init=/sbin/guest-init"',
                'disk = [ "file:/root/client.img,xvda,rw" ]',
                f'vif = [ "backend=drvdom,ip={ip},script=vif-xl028" ]',
            ]) + "\n")
        sh(f"xl create -e {cfg}")
        cid = wait_guest_ready(cname)
        rc_p, out_p = guest_exec(
            cname,
            cid,
            f"ip link set eth0 up && ip addr replace {ip}/32 dev eth0 && ip route replace 10.137.0.1/32 dev eth0 && ping -c 2 -W 2 10.137.0.1",
        )
        print(f"[VG RUN {i} {cname} domid={cid} ping rc={rc_p}] {out_p.strip().splitlines()[-2] if out_p.strip() else ''}")
        rc_d, out_d, err_d, dt_d = sh(f"xl -vvv network-detach {cname} 0", check=False)
        print(f"[VG RUN {i} network-detach {cname} 0: rc={rc_d}, elapsed={dt_d:.2f}s]")
        for line in (out_d + err_d).splitlines():
            if "timed out while waiting" in line or "Unable to remove" in line:
                print("  " + line)
        sh(f"xl destroy {cname}", check=False)

    rc, out = guest_exec(
        "drvdom",
        drv_id,
        "kill -INT $(cat /tmp/vg.pid) 2>/dev/null || kill -TERM $(cat /tmp/vg.pid) 2>/dev/null || true; "
        "sleep 2; "
        "echo '=== xldevd-vg.out (error/remove lines) ==='; "
        "grep -E 'xenstore read failed|unable to read device state|Removed device|Removed domain' /var/log/xen/xldevd-vg.out 2>&1 || true; "
        "echo '=== valgrind-xldevd.log ==='; "
        "cat /var/log/xen/valgrind-xldevd.log 2>&1 || true",
    )
    print(f"[VALGRIND RESULTS rc={rc}]\n{out.strip()}")
    sh("xl destroy drvdom", check=False)
    print("=== VG COMPLETE ===")


if __name__ == "__main__":
    main()
