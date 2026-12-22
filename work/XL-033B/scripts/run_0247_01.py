#!/usr/bin/env python3
import os
import socket
import subprocess
import time

CLK_TCK = os.sysconf(os.sysconf_names["SC_CLK_TCK"])

def sh(cmd, check=True):
    return subprocess.run(cmd, shell=True, text=True, capture_output=True, check=check)

def proc_cpu_ticks(pid):
    try:
        with open(f"/proc/{pid}/stat") as f:
            s = f.read()
        rest = s.rsplit(")", 1)[1].strip().split()
        return int(rest[11]) + int(rest[12])
    except FileNotFoundError:
        return None

def measure_cpu(pid, duration):
    t0 = time.monotonic()
    c0 = proc_cpu_ticks(pid)
    time.sleep(duration)
    t1 = time.monotonic()
    c1 = proc_cpu_ticks(pid)
    if c0 is None or c1 is None:
        return None, 0.0, t1 - t0
    dt = t1 - t0
    cpu_sec = (c1 - c0) / CLK_TCK
    pct = 100.0 * cpu_sec / dt if dt > 0 else 0.0
    return pct, cpu_sec, dt

def wait_xs(path, timeout=15.0):
    t0 = time.monotonic()
    while time.monotonic() - t0 < timeout:
        r = sh(f"xenstore-read {path}", check=False)
        if r.returncode == 0 and r.stdout.strip():
            return r.stdout.strip()
        time.sleep(0.05)
    return None

def run_case(label, mode, vcpus=1, guest_cpus=None):
    name = f"xl033b-vc-{label}"
    cfg = f"/tmp/{name}.cfg"
    sock_path = f"/tmp/{name}.sock"
    glog = f"/var/log/xen/console/guest-{name}.log"
    state_path = f"/local/domain/0/xl033b-vc-state-{label}"
    proxy_log = f"/tmp/{name}-proxy.log"

    for p in (cfg, sock_path, glog, proxy_log):
        if os.path.exists(p):
            os.unlink(p)
    sh(f"xenstore-rm {state_path}", check=False)

    cpu_line = f'cpus="{guest_cpus}"\n' if guest_cpus else ""
    with open(cfg, "w") as f:
        f.write(
            f'name="{name}"\n'
            f'vcpus={vcpus}\n'
            f'{cpu_line}'
            f'type="pvh"\n'
            f'memory=128\n'
            f'kernel="/opt/xtf/tests/xl033b-vchan/test-hvm64-xl033b-vchan"\n'
            f'on_reboot="destroy"\n'
        )

    print(f"\n=== RUN {label} (mode={mode}, vcpus={vcpus}, cpus={guest_cpus or 'any'}) ===", flush=True)
    sh(f"xl create -p {cfg}")
    domid = sh(f"xl domid {name}").stdout.strip()
    print(f"domid={domid}", flush=True)

    sh(f"xenstore-write /local/domain/{domid}/data/xl033b_mode {mode}")
    sh(f"xenstore-chmod /local/domain/{domid}/data/xl033b_mode n{domid}")
    sh(f"xl unpause {name}")

    if not wait_xs(f"/local/domain/{domid}/data/vc_ready", 15.0):
        print("ERROR: guest did not publish data/vc_ready", flush=True)
        sh(f"xl destroy {name}", check=False)
        return

    proxy_cmd = [
        "/usr/bin/vchan-socket-proxy",
        "-v",
        f"--state-path={state_path}",
        "--reconnect-marker=1",
        domid,
        f"/local/domain/{domid}/data/vc",
        sock_path,
    ]
    print("proxy_cmd=" + " ".join(proxy_cmd), flush=True)
    plog_f = open(proxy_log, "w")
    proxy = subprocess.Popen(proxy_cmd, stdout=plog_f, stderr=subprocess.STDOUT)

    try:
        if wait_xs(state_path, 10.0) != "running":
            print("ERROR: proxy did not reach state=running", flush=True)
            return

        s1 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        s1.settimeout(10.0)
        s1.connect(sock_path)
        greeting1 = s1.recv(64)
        print(f"sock1_greeting={greeting1!r}", flush=True)
        extra = 0
        while True:
            chunk = s1.recv(4096)
            if not chunk:
                break
            extra += len(chunk)
        print(f"sock1_eof=True extra_bytes_before_eof={extra}", flush=True)
        s1.close()

        if mode == "control":
            pct, cpu_s, dt = measure_cpu(proxy.pid, 2.0)
            wchan = open(f"/proc/{proxy.pid}/wchan").read().strip() if os.path.exists(f"/proc/{proxy.pid}/wchan") else "gone"
            print(f"control_during_2s: proxy_pid={proxy.pid} alive={proxy.poll() is None} cpu_pct={pct:.1f}% cpu_s={cpu_s:.3f}s dt={dt:.3f}s wchan={wchan}", flush=True)

            if wait_xs(f"/local/domain/{domid}/data/vc_rearmed", 5.0):
                s2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
                s2.settimeout(5.0)
                s2.connect(sock_path)
                g2 = s2.recv(64)
                print(f"sock2_greeting={g2!r}", flush=True)
                s2.close()
            else:
                print("ERROR: guest did not rearm for sock2", flush=True)

        elif mode in ("spin1", "spin2", "spin2_long"):
            time.sleep(0.05)
            c0 = proc_cpu_ticks(proxy.pid)
            t0 = time.monotonic()

            s2 = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            s2.settimeout(1.5)
            s2.connect(sock_path)
            try:
                g2 = s2.recv(64)
                print(f"sock2_during_spin={g2!r}", flush=True)
            except socket.timeout:
                print("sock2_during_spin=TIMEOUT (no greeting; proxy stuck in discard_buffers)", flush=True)
            except Exception as exc:
                print(f"sock2_during_spin=ERR:{exc!r}", flush=True)
            finally:
                s2.close()

            rem = 2.0 - (time.monotonic() - t0)
            if rem > 0:
                time.sleep(rem)
            t1 = time.monotonic()
            c1 = proc_cpu_ticks(proxy.pid)
            dt = t1 - t0
            cpu_s = (c1 - c0) / CLK_TCK if (c0 is not None and c1 is not None) else 0.0
            pct = 100.0 * cpu_s / dt if dt > 0 else 0.0
            print(f"spin_during_window: proxy_pid={proxy.pid} alive={proxy.poll() is None} cpu_pct={pct:.1f}% cpu_s={cpu_s:.3f}s dt={dt:.3f}s", flush=True)

            if proxy.poll() is None:
                bt = sh(f"gdb -batch -p {proxy.pid} -ex 'bt 6'", check=False)
                print("--- gdb backtrace during spin ---", flush=True)
                for line in bt.stdout.splitlines():
                    if line.startswith("#") or "in " in line:
                        print(line, flush=True)

            if mode == "spin2_long":
                print("destroying spinning guest via xl destroy...", flush=True)
                sh(f"xl destroy {name}", check=False)
                time.sleep(0.3)
            else:
                waited = 0
                while sh(f"xl domid {name}", check=False).returncode == 0 and waited < 80:
                    time.sleep(0.1)
                    waited += 1
                time.sleep(0.3)

            if proxy.poll() is None:
                pct2, cpu_s2, dt2 = measure_cpu(proxy.pid, 1.5)
                wchan2 = open(f"/proc/{proxy.pid}/wchan").read().strip() if os.path.exists(f"/proc/{proxy.pid}/wchan") else "gone"
                print(f"post_stop_1.5s: proxy_pid={proxy.pid} alive=True cpu_pct={pct2:.1f}% cpu_s={cpu_s2:.3f}s dt={dt2:.3f}s wchan={wchan2}", flush=True)
            else:
                print(f"post_stop: proxy exited rc={proxy.returncode}", flush=True)

        for _ in range(50):
            if sh(f"xl domid {name}", check=False).returncode != 0:
                break
            time.sleep(0.1)
        if sh(f"xl domid {name}", check=False).returncode == 0:
            sh(f"xl destroy {name}", check=False)

    finally:
        if proxy.poll() is None:
            proxy.terminate()
            try:
                proxy.wait(timeout=3)
            except subprocess.TimeoutExpired:
                proxy.kill()
                proxy.wait()
        plog_f.close()
        sh(f"xenstore-rm {state_path}", check=False)
        for p in (cfg, sock_path):
            if os.path.exists(p):
                os.unlink(p)

    print("--- proxy log ---", flush=True)
    with open(proxy_log) as f:
        print(f.read().strip(), flush=True)
    print("--- guest console ---", flush=True)
    if os.path.exists(glog):
        with open(glog) as f:
            print(f.read().strip(), flush=True)

def main():
    print("=== ENV ===", flush=True)
    print(sh("date -u; hostname; echo dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id); echo dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run); uname -a").stdout.strip(), flush=True)
    print("vchan_socket_proxy=" + sh("which vchan-socket-proxy; sha256sum /usr/bin/vchan-socket-proxy").stdout.strip().replace("\n", " "), flush=True)

    run_case("control", "control", vcpus=1)
    run_case("spin1-1vcpu-unpinned", "spin1", vcpus=1)
    sh("xl vcpu-pin 0 all 0-1")
    try:
        for i in (1, 2, 3):
            run_case(f"spin2-r{i}", "spin2", vcpus=2, guest_cpus="2-3")
        run_case("spin2-destroy", "spin2_long", vcpus=2, guest_cpus="2-3")
    finally:
        sh("xl vcpu-pin 0 all all", check=False)

if __name__ == "__main__":
    main()
