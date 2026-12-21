import os, subprocess, sys, time

LOGDIR = "/tmp/xl004-amd-logs"
os.makedirs(LOGDIR, exist_ok=True)

def sh_cmd(cmd, env=None, timeout=180, check=True):
    return subprocess.run(cmd, env=env, text=True, capture_output=True, timeout=timeout, check=check)

def make_env(cpu_model, use_preload):
    env = os.environ.copy()
    env["XEN_ARGS"] = "cpuinfo"
    env["QEMU_CPU"] = f"{cpu_model},+svm,+topoext,+invtsc,-amd-ssbd,-virt-ssbd,-amd-no-ssb"
    env["QEMU_SMP"] = "4,sockets=1,cores=2,threads=2"
    if use_preload:
        env["QEMU_PRELOAD"] = "/srv/qubes-lab/xenlab/bin/libkvm_lscfg_core.so"
        env["LSCFG_THREADS"] = "2"
    else:
        env.pop("QEMU_PRELOAD", None)
    return env

def run_stock_probe(tag, vm_name, cpu_model):
    out_lines = []
    for build in ["debug", "release"]:
        env = make_env(cpu_model, False)
        sh_cmd(["xenlab", "stop", vm_name], env=env, check=False)
        p = sh_cmd(["xenlab", "start", vm_name, "xen44", build], env=env)
        out_lines.append(f"=== STOCK KVM {tag} ({build}) port={p.stdout.strip()} ===")
        out_lines.append(open(f"/srv/qubes-lab/xenlab/run/{vm_name}/info").read().strip())
        cmd = """set -e
echo "--- boot_id & ksm ---"
cat /proc/sys/kernel/random/boot_id
cat /sys/kernel/mm/ksm/run
echo "--- xl info ---"
xl info
echo "--- xen-cpuid ---"
xen-cpuid | grep -E "KEY|Host|HVM Default|HVM Max"
echo "--- xl dmesg ---"
xl dmesg | grep -iE "Xen version|CPU Vendor|set_legacy_ssbd|SSBD|Speculative|Xen settings|Support for HVM|Brought up|Parked|Processor|Core ID"
echo "--- runtime cpu-online 1 under smt=off ---"
xl dmesg -c >/dev/null
xen-hptool cpu-online 1 || echo "rc=$?"
xl dmesg
"""
        r = sh_cmd(["xenlab", "ssh", vm_name, cmd], env=env)
        out_lines.append(r.stdout)
        xtf = sh_cmd(["xenlab", "xtf", vm_name, "test-hvm64-example"], env=env)
        out_lines.append("--- normal-use test-hvm64-example ---")
        out_lines.append(xtf.stdout)
        sh_cmd(["xenlab", "stop", vm_name], env=env, check=False)
    open(f"{LOGDIR}/{tag}-stock-kvm.log", "w").write("\n".join(out_lines) + "\n")
    print(f"DONE {tag}-stock-kvm", flush=True)

def install_xtf_tests(vm_name, env):
    sh_cmd(["xenlab", "ssh", vm_name, "rm -rf /opt/xtf/tests/xl004-ssbd-*"], env=env)
    for t in ["xl004-ssbd-normal", "xl004-ssbd-hold", "xl004-ssbd-toggle"]:
        sh_cmd(["xenlab", "copy", vm_name, f"/tmp/xtf-ssbd/{t}", f"/opt/xtf/tests/{t}"], env=env)
    sh_cmd(["xenlab", "ssh", vm_name, "make -C /opt/xtf -j4"], env=env)

def read_lscfg_text(vm_name):
    return sh_cmd(["python3", "/tmp/read_lscfg.py", f"/srv/qubes-lab/xenlab/run/{vm_name}/lscfg.state"], check=False).stdout.strip()

def run_emulated_cycle(tag, vm_name, cpu_model, build, run_idx):
    env = make_env(cpu_model, True)
    log = []
    sh_cmd(["xenlab", "stop", vm_name], env=env, check=False)
    p = sh_cmd(["xenlab", "start", vm_name, "xen44", build], env=env)
    log.append(f"=== {tag} RUN {run_idx} ({build}) DESYNC + NORMAL USE port={p.stdout.strip()} ===")
    log.append(open(f"/srv/qubes-lab/xenlab/run/{vm_name}/info").read().strip())
    install_xtf_tests(vm_name, env)

    info_r = sh_cmd(["xenlab", "ssh", vm_name, """cat /proc/sys/kernel/random/boot_id
cat /sys/kernel/mm/ksm/run
xl info
xen-cpuid | grep -E "KEY|Host|HVM Default|HVM Max"
xl dmesg | grep -iE "Xen version|CPU Vendor|SSBD|Speculative|Xen settings|Support for HVM|Brought up|Parked|Processor|Core ID"
"""], env=env)
    log.append(info_r.stdout)

    ex = sh_cmd(["xenlab", "xtf", vm_name, "test-hvm64-example"], env=env)
    nm = sh_cmd(["xenlab", "xtf", vm_name, "test-hvm64-xl004-ssbd-normal"], env=env)
    log.append("--- NORMAL USE ---")
    log.append(ex.stdout.strip())
    log.append(nm.stdout.strip())
    log.append(read_lscfg_text(vm_name))

    start_hold_p2 = """set -e
xl vcpu-pin Domain-0 all 0
cat > /tmp/hold-p2.cfg <<CFG
name = "hold-p2"
type = "hvm"
memory = 128
vcpus = 1
cpus = ["2"]
firmware_override = "/opt/xtf/tests/xl004-ssbd-hold/test-hvm64-xl004-ssbd-hold"
on_reboot = "destroy"
CFG
rm -f /var/log/xen/console/guest-hold-p2.log
xl create /tmp/hold-p2.cfg
for i in $(seq 1 50); do
    grep -q HOLD_SSBD_SET /var/log/xen/console/guest-hold-p2.log 2>/dev/null && break
    sleep 0.1
done
xl vcpu-list
cat /var/log/xen/console/guest-hold-p2.log
"""
    log.append("--- START hold-p2 ON pCPU 2 ---")
    log.append(sh_cmd(["xenlab", "ssh", vm_name, start_hold_p2], env=env).stdout.strip())
    log.append("--- LSCFG BEFORE cpu-online 3 ---")
    st_before = read_lscfg_text(vm_name)
    log.append(st_before)

    log.append("--- xen-hptool cpu-online 3 UNDER smt=off ---")
    r_on = sh_cmd(["xenlab", "ssh", vm_name, "xl dmesg -c >/dev/null; xen-hptool cpu-online 3 || true; xl dmesg"], env=env)
    log.append(r_on.stdout.strip())
    log.append("--- LSCFG AFTER cpu-online 3 (smt=off re-offlined via stop_machine) ---")
    log.append(read_lscfg_text(vm_name))

    log.append("--- xen-hptool smt-enable + hold-p3 ON pCPU 3 ---")
    smt_and_p3 = """set -e
xen-hptool smt-enable
cat > /tmp/hold-p3.cfg <<CFG
name = "hold-p3"
type = "hvm"
memory = 128
vcpus = 1
cpus = ["3"]
firmware_override = "/opt/xtf/tests/xl004-ssbd-hold/test-hvm64-xl004-ssbd-hold"
on_reboot = "destroy"
CFG
rm -f /var/log/xen/console/guest-hold-p3.log
xl create /tmp/hold-p3.cfg
for i in $(seq 1 50); do
    grep -q HOLD_SSBD_SET /var/log/xen/console/guest-hold-p3.log 2>/dev/null && break
    sleep 0.1
done
xl vcpu-list
cat /var/log/xen/console/guest-hold-p2.log
echo "--- hold-p3 ---"
cat /var/log/xen/console/guest-hold-p3.log
"""
    log.append(sh_cmd(["xenlab", "ssh", vm_name, smt_and_p3], env=env).stdout.strip())
    st_desync = read_lscfg_text(vm_name)
    log.append("--- LSCFG WITH BOTH hold-p2 AND hold-p3 HOLDING SSBD=1 (count==2) ---")
    log.append(st_desync)
    log.append("--- lscfg.log core=1/vcpu=3 events ---")
    lscfg_lines = [l for l in open(f"/srv/qubes-lab/xenlab/run/{vm_name}/lscfg.log").read().splitlines() if "core=1" in l]
    log.append("\n".join(lscfg_lines[-25:]))

    sh_cmd(["xenlab", "ssh", vm_name, "xl destroy hold-p2 || true; xl destroy hold-p3 || true"], env=env, check=False)

    log.append(f"=== {tag} RUN {run_idx} ({build}) CRASH RACE UNDER DEFAULT smt=off ===")
    sh_cmd(["xenlab", "stop", vm_name], env=env, check=False)
    p2 = sh_cmd(["xenlab", "start", vm_name, "xen44", build], env=env)
    log.append(f"FRESH BOOT port={p2.stdout.strip()}")
    install_xtf_tests(vm_name, env)

    start_toggle = """set -e
xl vcpu-pin Domain-0 all 0
cat > /tmp/toggle-p2.cfg <<CFG
name = "toggle-p2"
type = "hvm"
memory = 128
vcpus = 1
cpus = ["2"]
firmware_override = "/opt/xtf/tests/xl004-ssbd-toggle/test-hvm64-xl004-ssbd-toggle"
on_reboot = "destroy"
CFG
rm -f /var/log/xen/console/guest-toggle-p2.log
xl create /tmp/toggle-p2.cfg
for i in $(seq 1 50); do
    grep -q TOGGLE_STARTED /var/log/xen/console/guest-toggle-p2.log 2>/dev/null && break
    sleep 0.05
done
cat /var/log/xen/console/guest-toggle-p2.log
"""
    log.append(sh_cmd(["xenlab", "ssh", vm_name, start_toggle], env=env).stdout.strip())

    loop_cmd = """for i in $(seq 1 150); do
    echo "ITER $i"
    xen-hptool cpu-online 3 >/dev/null 2>&1 || true
done
echo "LOOP_DONE"
"""
    serial_path = f"/srv/qubes-lab/xenlab/run/{vm_name}/serial.log"
    proc = subprocess.Popen(["xenlab", "ssh", vm_name, loop_cmd], env=env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True)
    crash_hit = None
    t0 = time.time()
    while time.time() - t0 < 45:
        ser = open(serial_path, "rb").read().decode(errors="replace").replace("\r", "")
        if "Panic on CPU" in ser or "Xen BUG at" in ser:
            time.sleep(0.5)
            ser = open(serial_path, "rb").read().decode(errors="replace").replace("\r", "")
            crash_hit = "PANIC" if "Panic on CPU" in ser else "BUG"
            break
        if proc.poll() is not None:
            break
        time.sleep(0.25)

    try:
        proc.kill()
        out_s, err_s = proc.communicate(timeout=5)
    except Exception:
        out_s, err_s = "", ""

    ser = open(serial_path, "rb").read().decode(errors="replace").replace("\r", "")
    log.append(f"CRASH_RESULT={crash_hit} elapsed={time.time()-t0:.2f}s")
    log.append("LOOP_TAIL: " + " | ".join(out_s.strip().splitlines()[-5:]))
    for idx, line in enumerate(ser.splitlines()):
        if "Panic on CPU" in line or "Xen BUG at" in line:
            s_idx = max(0, idx - 15)
            e_idx = min(len(ser.splitlines()), idx + 45)
            log.append("--- SERIAL CRASH CONTEXT ---")
            log.append("\n".join(ser.splitlines()[s_idx:e_idx]))
            break
    log.append("--- LSCFG STATE AT CRASH ---")
    log.append(read_lscfg_text(vm_name))
    log.append("--- LSCFG LOG TAIL AT CRASH ---")
    lscfg_crash = [l for l in open(f"/srv/qubes-lab/xenlab/run/{vm_name}/lscfg.log").read().splitlines() if "vcpu=3" in l]
    log.append("\n".join(lscfg_crash[-18:]))

    sh_cmd(["xenlab", "stop", vm_name], env=env, check=False)
    open(f"{LOGDIR}/{tag}-{build}-run{run_idx}.log", "w").write("\n".join(log) + "\n")
    desync_ok = ("core1: LS_CFG=0x0 bit10=0" in st_desync and "core1: LS_CFG=0x400 bit10=1" in st_before)
    print(f"DONE {tag} {build} run{run_idx}: desync_ok={desync_ok} crash={crash_hit}", flush=True)

target = sys.argv[1]
if target == "epyc":
    run_stock_probe("epyc", "XL-004-epyc", "EPYC")
    for i in [1, 2, 3]:
        run_emulated_cycle("epyc", "XL-004-epyc", "EPYC", "release", i)
    run_emulated_cycle("epyc", "XL-004-epyc", "EPYC", "debug", 1)
elif target == "dhyana":
    run_stock_probe("dhyana", "XL-004-dhyana", "Dhyana,vendor=HygonGenuine")
    for i in [1, 2, 3]:
        run_emulated_cycle("dhyana", "XL-004-dhyana", "Dhyana,vendor=HygonGenuine", "release", i)
    run_emulated_cycle("dhyana", "XL-004-dhyana", "Dhyana,vendor=HygonGenuine", "debug", 1)

