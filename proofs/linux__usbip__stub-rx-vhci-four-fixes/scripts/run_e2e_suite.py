#!/usr/bin/env python3
"""Boot two throwaway KVM VMs (server + client) per scenario on unpatched and patched
kernels, run all 4 usbip bug scenarios + normal-use regression, and save raw logs."""
import json
import os
import re
import shutil
import socket
import subprocess
import sys
import time
from pathlib import Path

LANE = Path("/srv/qubes-lab/runs/completion-20261212/G-e2e-usbip2")
LOGS = LANE / "proof" / "logs"
LOGS.mkdir(parents=True, exist_ok=True)


def pick_free_port() -> int:
    with socket.socket(socket.AF_INET, socket.SOCK_STREAM) as s:
        s.bind(("127.0.0.1", 0))
        return s.getsockname()[1]


class VMPair:
    def __init__(self, tag: str, scenario: str):
        self.tag = tag
        self.scenario = scenario
        self.kdir = LANE / "kernels" / tag
        self.rundir = LANE / "vm" / f"{tag}-{scenario}"
        if self.rundir.exists():
            shutil.rmtree(self.rundir)
        self.rundir.mkdir(parents=True)
        self.port = pick_free_port()
        self.procs = {}
        self.socks = {}
        self.transcript = []

    def start(self):
        bz = str(self.kdir / "bzImage")
        initrd = str(self.kdir / "initramfs.cpio.gz")
        for role, netarg, mac in [
            ("server", f"socket,id=lan,listen=127.0.0.1:{self.port}", "52:54:00:12:34:01"),
            ("client", f"socket,id=lan,connect=127.0.0.1:{self.port}", "52:54:00:12:34:02"),
        ]:
            serial_log = self.rundir / f"{role}-serial.log"
            cmd_sock = self.rundir / f"{role}-cmd.sock"
            cmd = [
                "qemu-system-x86_64",
                "-name", f"g-e2e-usbip2-{self.tag}-{self.scenario}-{role}",
                "-machine", "q35,accel=kvm",
                "-cpu", "host",
                "-smp", "2",
                "-m", "1024",
                "-no-reboot",
                "-display", "none",
                "-kernel", bz,
                "-initrd", initrd,
                "-append", f"console=ttyS0,115200n8 nokaslr preempt=full panic_on_warn=0 hung_task_panic=0 role={role}",
                "-netdev", netarg,
                "-device", f"virtio-net-pci,netdev=lan,mac={mac}",
                "-serial", f"file:{serial_log}",
                "-device", "virtio-serial-pci",
                "-chardev", f"socket,id=cmd,path={cmd_sock},server=on,wait=off",
                "-device", "virtserialport,chardev=cmd,name=cmd",
            ]
            self.procs[role] = subprocess.Popen(
                cmd, stdout=subprocess.DEVNULL, stderr=subprocess.PIPE, text=True
            )
            if role == "server":
                time.sleep(0.4)

        for role in ("server", "client"):
            sock_path = self.rundir / f"{role}-cmd.sock"
            deadline = time.monotonic() + 30.0
            connected = False
            while time.monotonic() < deadline:
                if sock_path.exists():
                    try:
                        s = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                        s.settimeout(2.0)
                        s.connect(str(sock_path))
                        self.socks[role] = s
                        rc, out = self.exec(role, "__PING__", timeout=3.0, log=False)
                        if rc == 0 and "__PONG__" in out:
                            connected = True
                            break
                    except Exception:
                        try:
                            s.close()
                        except Exception:
                            pass
                time.sleep(0.25)
            if not connected:
                raise RuntimeError(f"{self.tag}/{self.scenario}: {role} VM failed to become ready")

        rc, out = self.exec("client", "ping -c 1 -W 2 10.0.2.1")
        if rc != 0:
            raise RuntimeError(f"virtio-net ping failed: {out}")

    def exec(self, role: str, cmd: str, timeout: float = 30.0, log: bool = True):
        s = self.socks[role]
        s.settimeout(0.2)
        try:
            while s.recv(4096):
                pass
        except Exception:
            pass
        s.settimeout(timeout)
        t0 = time.monotonic()
        s.sendall((cmd + "\n").encode("utf-8"))
        buf = b""
        marker = b"__EXIT_CODE__="
        rc = -1
        while time.monotonic() - t0 < timeout:
            try:
                chunk = s.recv(4096)
                if not chunk:
                    time.sleep(0.05)
                    continue
                buf += chunk
                if marker in buf and buf.endswith(b"\n"):
                    idx = buf.rfind(marker)
                    tail = buf[idx + len(marker):].strip()
                    if tail.isdigit() or (tail.startswith(b"-") and tail[1:].isdigit()):
                        rc = int(tail)
                        buf = buf[:idx]
                        break
            except socket.timeout:
                break
            except Exception as e:
                buf += f"\n[socket error: {e}]\n".encode("utf-8")
                break
        out = buf.decode("utf-8", errors="replace").strip()
        if log:
            entry = f"[{role}] $ {cmd}\n{out}\n[rc={rc}, {time.monotonic()-t0:.2f}s]\n"
            self.transcript.append(entry)
        return rc, out

    def save_and_stop(self):
        for role in ("server", "client"):
            if role in self.socks:
                try:
                    self.socks[role].close()
                except Exception:
                    pass
        time.sleep(0.3)
        for role, p in self.procs.items():
            if p.poll() is None:
                p.terminate()
                try:
                    p.wait(timeout=3.0)
                except subprocess.TimeoutExpired:
                    p.kill()
                    p.wait(timeout=2.0)

        prefix = f"{self.tag}-{self.scenario}"
        (LOGS / f"{prefix}-commands.log").write_text("\n".join(self.transcript))
        server_serial = (self.rundir / "server-serial.log").read_text(errors="replace")
        client_serial = (self.rundir / "client-serial.log").read_text(errors="replace")
        (LOGS / f"{prefix}-server-serial.log").write_text(server_serial)
        (LOGS / f"{prefix}-client-serial.log").write_text(client_serial)
        shutil.rmtree(self.rundir, ignore_errors=True)
        return server_serial, client_serial


def wait_and_bind_gzero(pair: VMPair, gzero_args: str) -> str:
    rc, out = pair.exec(
        "server",
        f"modprobe g_zero {gzero_args} && "
        "for i in $(seq 1 30); do "
        "  BUSID=$(usbip list -l | awk '/busid / {print $3; exit}'); "
        "  [ -n \"$BUSID\" ] && break; "
        "  sleep 0.1; "
        "done; "
        "echo BUSID=$BUSID; "
        "usbip bind -b \"$BUSID\"",
    )
    m = re.search(r"BUSID=([0-9a-zA-Z.-]+)", out)
    if rc != 0 or not m:
        raise RuntimeError(f"Failed to bind g_zero on server: {out}")
    return m.group(1)


def setup_export_and_attach(pair: VMPair, gzero_args: str = "loopdefault=1", load_usbtest: bool = False):
    pair.exec("server", "uname -a")
    pair.exec("client", "uname -a")
    pair.exec("server", "modprobe dummy_hcd && modprobe usbip-host && usbipd -D && sleep 0.3")
    busid = wait_and_bind_gzero(pair, gzero_args)
    mods = "modprobe vhci-hcd" + (" && modprobe usbtest" if load_usbtest else "")
    pair.exec("client", mods)
    rc, out = pair.exec("client", f"usbip attach -r 10.0.2.1 -b {busid} && sleep 0.5 && usbip port")
    if rc != 0:
        raise RuntimeError(f"Failed to attach {busid} on client: {out}")
    return busid


def has_fault(serial_text: str) -> list:
    hits = []
    for line in serial_text.splitlines():
        if any(k in line for k in (
            "BUG: KASAN:",
            "BUG: kernel NULL pointer dereference",
            "Oops:",
            "UBSAN:",
            "blocked for more than",
            "Kernel panic",
        )):
            hits.append(line.strip())
    return hits


def find_kthread_cmd(name: str) -> str:
    return (
        f"for p in /proc/[0-9]*/comm; do "
        f"  if grep -q '{name}' \"$p\" 2>/dev/null; then "
        f"    basename $(dirname \"$p\"); break; "
        f"  fi; "
        f"done"
    )


def run_patch1(tag: str):
    pair = VMPair(tag, "patch1")
    out1, out2 = "", ""
    try:
        pair.start()
        busid = setup_export_and_attach(pair, gzero_args="loopdefault=1")
        _, out1 = pair.exec("client", "e2e_usbip_tests patch1_loopback 500 1000", timeout=45.0)
        _, dmesg_mid = pair.exec("server", "dmesg | grep -E 'BUG: KASAN:|Oops:' || true", timeout=5.0)
        if not dmesg_mid.strip():
            pair.exec("client", "usbip detach -p 0 || true")
            pair.exec("server", f"usbip unbind -b {busid} || true; rmmod g_zero")
            busid = wait_and_bind_gzero(pair, "loopdefault=0")
            pair.exec("client", f"usbip attach -r 10.0.2.1 -b {busid} && sleep 0.5")
            _, out2 = pair.exec("client", "e2e_usbip_tests patch1_race 2000", timeout=120.0)
            pair.exec("client", "usbip detach -p 0 || true")
        time.sleep(0.5)
    finally:
        s_log, c_log = pair.save_and_stop()
    return {
        "server_faults": has_fault(s_log),
        "client_faults": has_fault(c_log),
        "loopback_out": out1,
        "race_out": out2,
    }


def run_patch2(tag: str):
    pair = VMPair(tag, "patch2")
    out1, out2 = "", ""
    try:
        pair.start()
        setup_export_and_attach(pair, gzero_args="loopdefault=1")
        rx_find = find_kthread_cmd("stub_rx")
        tx_find = find_kthread_cmd("stub_tx")
        pair.exec(
            "server",
            f"RX=$({rx_find}); TX=$({tx_find}); echo RX=$RX TX=$TX; "
            "taskset -pc 0 $RX && taskset -pc 0 $TX && chrt -f -p 10 $TX",
        )
        _, out1 = pair.exec("client", "e2e_usbip_tests patch2_clear_halt 500", timeout=45.0)
        _, dmesg_mid = pair.exec("server", "dmesg | grep -E 'BUG: KASAN:|Oops:' || true", timeout=5.0)
        if not dmesg_mid.strip():
            pair.exec(
                "server",
                f"RX=$({rx_find}); TX=$({tx_find}); "
                "chrt -o -p 0 $TX && taskset -pc 0 $RX && taskset -pc 1 $TX",
            )
            _, out2 = pair.exec("client", "e2e_usbip_tests patch2_clear_halt 2000", timeout=60.0)
            pair.exec("client", "usbip detach -p 0 || true")
        time.sleep(0.5)
    finally:
        s_log, c_log = pair.save_and_stop()
    return {
        "server_faults": has_fault(s_log),
        "client_faults": has_fault(c_log),
        "preempt_out": out1,
        "smp_out": out2,
    }


def run_patch3_sub(tag: str, mode: str):
    pair = VMPair(tag, f"patch3-{mode}")
    out1, rec_out = "", ""
    try:
        pair.start()
        busid = setup_export_and_attach(pair, gzero_args="loopdefault=1")
        rx_find = find_kthread_cmd("stub_rx")
        if mode == "urb_alloc":
            sym_script = (
                "START=$(awk '$3 == \"usb_alloc_urb\" {print \"0x\"$1; exit}' /proc/kallsyms); "
                "END=$(awk '$2 ~ /[tT]/ && $4 == \"\" {print $1, $3}' /proc/kallsyms | sort | "
                "awk '$2 == \"usb_alloc_urb\" {getline; print \"0x\"$1; exit}'); "
                "NTH=1"
            )
        else:
            sym_script = (
                "START=$(awk '$3 == \"stub_recv_cmd_submit\" {print \"0x\"$1; exit}' /proc/kallsyms); "
                "END=$(awk '$4 == \"[usbip_host]\" && $2 ~ /[tT]/ {print $1, $3}' /proc/kallsyms | sort | "
                "awk '$2 == \"stub_recv_cmd_submit\" {getline; print \"0x\"$1; exit}'); "
                "NTH=2"
            )
        pair.exec(
            "server",
            f"{sym_script}; RX=$({rx_find}); "
            "echo SYM_RANGE=$START..$END RX=$RX NTH=$NTH; "
            "echo 0 > /sys/kernel/debug/failslab/ignore-gfp-wait; "
            "echo 32 > /sys/kernel/debug/failslab/stacktrace-depth; "
            "echo $START > /sys/kernel/debug/failslab/require-start; "
            "echo $END > /sys/kernel/debug/failslab/require-end; "
            "echo $NTH > /proc/$RX/task/$RX/fail-nth",
        )
        _, out1 = pair.exec("client", "e2e_usbip_tests patch3_zero_ctrl", timeout=15.0)
        time.sleep(1.0)
        _, dmesg_mid = pair.exec("server", "dmesg | grep -E 'BUG: KASAN:|BUG: kernel NULL|Oops:' || true", timeout=5.0)
        if not dmesg_mid.strip():
            pair.exec(
                "server",
                "echo 0 > /sys/kernel/debug/failslab/require-start; "
                "echo 0xffffffffffffffff > /sys/kernel/debug/failslab/require-end; "
                "echo 1 > /sys/kernel/debug/failslab/ignore-gfp-wait; "
                f"usbip unbind -b {busid} || true; usbip bind -b {busid}",
            )
            pair.exec("client", f"usbip detach -p 0 || true; sleep 0.3; usbip attach -r 10.0.2.1 -b {busid} && sleep 0.5")
            _, rec_out = pair.exec("client", "e2e_usbip_tests loopback_verify 16", timeout=20.0)
            pair.exec("client", "usbip detach -p 0 || true")
    finally:
        s_log, c_log = pair.save_and_stop()
    return {
        "server_faults": has_fault(s_log),
        "client_faults": has_fault(c_log),
        "trigger_out": out1,
        "recovery_out": rec_out,
    }


def run_patch4(tag: str):
    pair = VMPair(tag, "patch4")
    out1, rec_out = "", ""
    try:
        pair.start()
        busid = setup_export_and_attach(pair, gzero_args="loopdefault=1")
        pair.exec("client", "echo 5 > /proc/sys/kernel/hung_task_timeout_secs")
        tx_find = find_kthread_cmd("vhci_tx")
        _, tx_out = pair.exec("client", tx_find)
        vhci_tx_pid = int(tx_out.strip().splitlines()[-1])
        pair.exec("server", "ip link set eth0 down")
        rc1, out1 = pair.exec("client", f"e2e_usbip_tests patch4_unsent_unlink {vhci_tx_pid}", timeout=25.0)
        time.sleep(11.0)
        if rc1 == 0:
            pair.exec("server", f"ip link set eth0 up && usbip unbind -b {busid} || true; usbip bind -b {busid} && sleep 0.3")
            pair.exec("client", f"usbip attach -r 10.0.2.1 -b {busid} && sleep 0.5")
            _, rec_out = pair.exec("client", "e2e_usbip_tests loopback_verify 16 && usbip detach -p 0", timeout=20.0)
    finally:
        s_log, c_log = pair.save_and_stop()
    return {
        "server_faults": has_fault(s_log),
        "client_faults": has_fault(c_log),
        "client_out": out1,
        "recovery_out": rec_out,
    }


def run_regression(tag: str):
    pair = VMPair(tag, "regression")
    testusb_runs = []
    loop_runs = []
    try:
        pair.start()
        busid = setup_export_and_attach(pair, gzero_args="loopdefault=0", load_usbtest=True)
        for cycle in range(1, 4):
            if cycle > 1:
                rc_a, out_a = pair.exec("client", f"usbip attach -r 10.0.2.1 -b {busid} && sleep 0.5")
                assert rc_a == 0, out_a
            for tnum, extra in [(1, "-c 100"), (2, "-c 100"), (5, "-c 50 -g 8"), (6, "-c 50 -g 8"), (9, "-c 100"), (10, "-c 100")]:
                rc_t, out_t = pair.exec("client", f"testusb -a -t {tnum} {extra}", timeout=45.0)
                testusb_runs.append({"cycle": cycle, "test": tnum, "rc": rc_t, "out": out_t})
            rc_d, out_d = pair.exec("client", "usbip detach -p 0 && sleep 0.3")
            assert rc_d == 0, out_d

        pair.exec("server", f"usbip unbind -b {busid} || true; rmmod g_zero")
        busid = wait_and_bind_gzero(pair, "loopdefault=1")
        for cycle in range(1, 3):
            rc_a, out_a = pair.exec("client", f"usbip attach -r 10.0.2.1 -b {busid} && sleep 0.5")
            assert rc_a == 0, out_a
            rc_l, out_l = pair.exec("client", "e2e_usbip_tests loopback_verify 128", timeout=45.0)
            loop_runs.append({"cycle": cycle, "rc": rc_l, "out": out_l})
            rc_d, out_d = pair.exec("client", "usbip detach -p 0 && sleep 0.3")
            assert rc_d == 0, out_d
    finally:
        s_log, c_log = pair.save_and_stop()
    return {
        "server_faults": has_fault(s_log),
        "client_faults": has_fault(c_log),
        "testusb_runs": testusb_runs,
        "loopback_runs": loop_runs,
    }


def main():
    only = sys.argv[1:] if len(sys.argv) > 1 else ["unpatched", "patched"]
    res_path = LANE / "proof" / "results.json"
    results = json.loads(res_path.read_text()) if res_path.exists() else {}
    for tag in only:
        print(f"=== Running suite for {tag} ===", flush=True)
        results.setdefault(tag, {})
        for name, fn in [
            ("patch1", lambda: run_patch1(tag)),
            ("patch2", lambda: run_patch2(tag)),
            ("patch3_urb_alloc", lambda: run_patch3_sub(tag, "urb_alloc")),
            ("patch3_array_alloc", lambda: run_patch3_sub(tag, "array_alloc")),
            ("patch4", lambda: run_patch4(tag)),
            ("regression", lambda: run_regression(tag)),
        ]:
            print(f"  -> {tag} / {name} ...", flush=True)
            r = fn()
            results[tag][name] = r
            res_path.write_text(json.dumps(results, indent=2))
            print(f"     server_faults={len(r['server_faults'])} client_faults={len(r['client_faults'])}", flush=True)
    print("ALL DONE.")


if __name__ == "__main__":
    main()
