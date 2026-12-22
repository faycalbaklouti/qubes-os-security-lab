#!/usr/bin/env python3
import os
import subprocess
import time

def sh(cmd, check=True):
    return subprocess.run(cmd, shell=True, text=True, capture_output=True, check=check)

def wait_xs(path, expected, timeout=15.0):
    t0 = time.monotonic()
    while time.monotonic() - t0 < timeout:
        r = sh(f"xenstore-read {path}", check=False)
        if r.returncode == 0 and r.stdout.strip() == expected:
            return True
        time.sleep(0.05)
    return False

def wait_gone(name, timeout=15.0):
    t0 = time.monotonic()
    while time.monotonic() - t0 < timeout:
        if sh(f"xl domid {name}", check=False).returncode != 0:
            return True
        time.sleep(0.05)
    return False

def current_cursor():
    r = sh("journalctl -t xenstored -n 1 --show-cursor --no-pager", check=False)
    for line in r.stdout.splitlines():
        if line.startswith("-- cursor: "):
            return line[len("-- cursor: "):].strip()
    return None

def journal_after(cursor):
    if cursor:
        r = sh(f"journalctl -t xenstored --after-cursor='{cursor}' --no-pager", check=False)
    else:
        r = sh("journalctl -t xenstored -n 50 --no-pager", check=False)
    return r.stdout.strip()

def run_case(label, mode):
    name_a = f"xl033b-253a-{label}"
    name_b = f"xl033b-253b-{label}"
    cfg_a = f"/tmp/{name_a}.cfg"
    cfg_b = f"/tmp/{name_b}.cfg"
    log_a = f"/var/log/xen/console/guest-{name_a}.log"
    log_b = f"/var/log/xen/console/guest-{name_b}.log"

    for p in (cfg_a, cfg_b, log_a, log_b):
        if os.path.exists(p):
            os.unlink(p)

    for nm, cfg in ((name_a, cfg_a), (name_b, cfg_b)):
        with open(cfg, "w") as f:
            f.write(
                f'name="{nm}"\n'
                f'vcpus=1\n'
                f'type="pvh"\n'
                f'memory=128\n'
                f'kernel="/opt/xtf/tests/xl033b-xs-dom/test-hvm64-xl033b-xs-dom"\n'
                f'on_reboot="destroy"\n'
            )

    print(f"\n=== RUN {label} (mode={mode}) ===", flush=True)
    sh(f"xl create -p {cfg_a}")
    sh(f"xl create -p {cfg_b}")
    dom_a = sh(f"xl domid {name_a}").stdout.strip()
    dom_b = sh(f"xl domid {name_b}").stdout.strip()
    print(f"domA={dom_a} domB={dom_b}", flush=True)

    try:
        for dom, role, peer in ((dom_a, "A", dom_b), (dom_b, "B", dom_a)):
            sh(f"xenstore-write /local/domain/{dom}/data/xl033b_role {role}")
            sh(f"xenstore-write /local/domain/{dom}/data/xl033b_peer {peer}")
            sh(f"xenstore-write /local/domain/{dom}/data/xl033b_mode {mode}")
            for k in ("xl033b_role", "xl033b_peer", "xl033b_mode"):
                sh(f"xenstore-chmod /local/domain/{dom}/data/{k} n{dom}")

        sh(f"xl unpause {name_a}")
        if not wait_xs(f"/local/domain/{dom_a}/data/status", "a_perms_ready"):
            raise RuntimeError("timeout waiting for A perms_ready")

        sh(f"xl unpause {name_b}")
        if not wait_xs(f"/local/domain/{dom_b}/data/status", "b_node_created"):
            raise RuntimeError("timeout waiting for B b_node_created")

        print("--- xenstore-ls -p /local/domain/{}/data/shared ---".format(dom_a), flush=True)
        print(sh(f"xenstore-ls -p /local/domain/{dom_a}/data/shared").stdout.strip(), flush=True)

        sh(f"xenstore-write /local/domain/{dom_a}/data/step open_tx")
        sh(f"xenstore-chmod /local/domain/{dom_a}/data/step n{dom_a}")
        if not wait_xs(f"/local/domain/{dom_a}/data/status", "a_tx_cached"):
            raise RuntimeError("timeout waiting for A tx_cached")

        if mode == "missing":
            sh(f"xenstore-write /local/domain/{dom_b}/data/step exit")
            sh(f"xenstore-chmod /local/domain/{dom_b}/data/step n{dom_b}")
            if not wait_gone(name_b):
                sh(f"xl destroy {name_b}", check=False)
                wait_gone(name_b)
            time.sleep(0.3)
            print(f"domB={dom_b} destroyed before A XS_RM", flush=True)

        cursor = current_cursor()
        sh(f"xenstore-write /local/domain/{dom_a}/data/step do_rm")
        sh(f"xenstore-chmod /local/domain/{dom_a}/data/step n{dom_a}")
        if not wait_gone(name_a):
            sh(f"xl destroy {name_a}", check=False)
            wait_gone(name_a)

        if mode == "normal":
            sh(f"xenstore-write /local/domain/{dom_b}/data/step exit")
            sh(f"xenstore-chmod /local/domain/{dom_b}/data/step n{dom_b}")
            if not wait_gone(name_b):
                sh(f"xl destroy {name_b}", check=False)
                wait_gone(name_b)

        print("--- guest A console ---", flush=True)
        if os.path.exists(log_a):
            print(open(log_a).read().strip(), flush=True)
        print("--- guest B console ---", flush=True)
        if os.path.exists(log_b):
            print(open(log_b).read().strip(), flush=True)
        print("--- journalctl -t xenstored (isolated to this run) ---", flush=True)
        print(journal_after(cursor), flush=True)
        pid = sh("pidof xenstored").stdout.strip()
        d0 = sh("xenstore-read /local/domain/0/domid").stdout.strip()
        print(f"--- post-run xenstored health ---\nxenstored_pid={pid} dom0_id={d0}", flush=True)
    finally:
        for nm in (name_a, name_b):
            if sh(f"xl domid {nm}", check=False).returncode == 0:
                sh(f"xl destroy {nm}", check=False)
        for p in (cfg_a, cfg_b):
            if os.path.exists(p):
                os.unlink(p)

def main():
    print("=== ENV ===", flush=True)
    print(sh("date -u; hostname; echo dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id); echo dom0_ksm_run=$(cat /sys/kernel/mm/ksm/run); uname -a; echo xenstored_pid=$(pidof xenstored)").stdout.strip(), flush=True)
    run_case("normal", "normal")
    for i in (1, 2, 3):
        run_case(f"missing-r{i}", "missing")

if __name__ == "__main__":
    main()
