from u36lib import *
import datetime, json, subprocess, time

header("P1 Preloaded disposables on main: EXP-U7 lifecycle, vm-config copy, ephemeral-storage, and deferred template interaction")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

def wait_preload(dvm, exclude=""):
    for _ in range(120):
        time.sleep(2)
        rc, pl = sh(f"qvm-features {dvm} preload-dispvm 2>/dev/null || true")
        if pl.strip():
            pn = pl.strip().split()[0]
            if pn == exclude:
                continue
            app.domains.clear_cache()
            if pn in app.domains and app.domains[pn].get_power_state() == "Paused":
                if app.domains[pn].features.get("preload-dispvm-completed", None) == "1":
                    return pn
    return ""

run("cp -a /var/lib/qubes/qubes.xml /root/completion-20261212/EXP-U36/qubes.xml.before-p1")
run("qvm-features dom0")
run("qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -E 'DispVM|dvm'")

log("pause global default-dvm preloading so test-dvm has all resources:")
run("qvm-features --unset dom0 preload-dispvm-max 2>&1 || true")
run("qvm-kill disp6829 2>&1 || true")
time.sleep(2)

log("--- 1: enable preload-dispvm-max=1 + vm-config.from-dvm on test-dvm (halted, fedora-44-xfce) and verify preload creation")
run("qvm-prefs test-dvm template fedora-44-xfce")
run("qvm-features test-dvm vm-config.from-dvm dvm-copied")
run("qvm-features test-dvm preload-dispvm-max 1")
p1_name = wait_preload("test-dvm")
run("qvm-features test-dvm preload-dispvm")
if p1_name:
    show("1a preloaded disposable ready", p1_name)

log("--- 2: EXP-U7-02 check on main (change ordinary feature on test-dvm while p1_name waits) + consume preload & check /vm-config/from-dvm")
run("qvm-features test-dvm u36-late-feat set-after-preload")
time.sleep(3)
rc_pl_check, out_pl_check = run("qvm-features test-dvm preload-dispvm")
run("timeout 540 qvm-run --dispvm=test-dvm --no-gui -p -u root 'hostname; grep ^ID= /etc/os-release; qubesdb-multiread /vm-config/'", timeout=600)
run("qvm-features --unset test-dvm u36-late-feat")
run("qvm-features --unset test-dvm vm-config.from-dvm")
p2_name = wait_preload("test-dvm", exclude=p1_name)
run("qvm-features test-dvm preload-dispvm")

log("--- 3: halted disposable template change while preloaded disposable waits + running named-disp runs")
run("qvm-prefs named-disp template test-dvm")
run("qvm-start --skip-if-running named-disp", timeout=600)
invm("named-disp", "grep ^ID= /etc/os-release")
run("qvm-prefs test-dvm template debian-13-xfce")
p3_name = wait_preload("test-dvm", exclude=p2_name)
run("qvm-features test-dvm preload-dispvm")
if p3_name:
    show("3a new preload after halted template switch to debian", p3_name)
run("timeout 540 qvm-run --dispvm=test-dvm --no-gui -p -u root 'grep ^ID= /etc/os-release'", timeout=600)
invm("named-disp", "grep ^ID= /etc/os-release")
run("qvm-shutdown --wait named-disp", timeout=600)
show("3b named-disp after shutdown", "named-disp")

log("--- 4a: RUNNING disposable template with waiting preload -> deferred template change -> shutdown disposable template")
p4a_before = wait_preload("test-dvm")
log("preload waiting before test-dvm starts:", p4a_before)
run("qvm-start test-dvm", timeout=600)
run("qvm-prefs test-dvm template fedora-44-xfce")
show("4a test-dvm running debian with deferred fedora", "test-dvm")
run("qvm-features test-dvm preload-dispvm")
run("qvm-shutdown --wait test-dvm", timeout=600)
time.sleep(5)
run("qvm-features test-dvm preload-dispvm")
p4a_after = wait_preload("test-dvm")
log("preload waiting after test-dvm shutdown:", p4a_after)
if p4a_after:
    show("4a preload after test-dvm shutdown", p4a_after)
run("timeout 540 qvm-run --dispvm=test-dvm --no-gui -p -u root 'hostname; grep ^ID= /etc/os-release'", timeout=600)

log("--- 4b: RUNNING disposable template with deferred template change + waiting preload -> consume preload while test-dvm STILL runs (automatic background refill triggers F02!)")
p4b_before = wait_preload("test-dvm")
log("preload waiting before 4b:", p4b_before)
run("qvm-start test-dvm", timeout=600)
run("qvm-prefs test-dvm template debian-13-xfce")
show("4b test-dvm running fedora with deferred debian", "test-dvm")
run("timeout 540 qvm-run --dispvm=test-dvm --no-gui -p -u root 'hostname; grep ^ID= /etc/os-release'", timeout=600)
time.sleep(8)
run("qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -E 'DispVM'")
run("grep -n 'active_template' /var/lib/qubes/qubes.xml || true")

log("clean up broken F02 leftover dispvms before continuing:")
app.domains.clear_cache()
for d in list(app.domains):
    if d.klass == "DispVM" and d.name.startswith("disp") and d.get_power_state() == "Halted":
        log("removing broken F02 leftover:", d.name)
        run(f"qvm-remove -f {d.name} 2>&1 || true")
run("qvm-kill test-dvm 2>&1 || true")
time.sleep(3)

log("--- 5: shutdown paused preload without --force (bb75f085) & ephemeral-storage toggle (c7ad6884)")
run("qvm-prefs test-dvm template fedora-44-xfce")
p5_kill = wait_preload("test-dvm")
if p5_kill:
    log("test bb75f085: qvm-shutdown --wait on paused preloaded disposable without --force:", p5_kill)
    run(f"qvm-shutdown --wait {p5_kill}", timeout=600)
    time.sleep(3)
    run("qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -E 'DispVM'")

run("qvm-features fedora-44-xfce supported-feature.ephemeral-storage 2>&1 || true")
res_eph = call("test-dvm", "admin.vm.feature.Set", "ephemeral-storage", b"1")
log("set ephemeral-storage on test-dvm:", res_eph)
if res_eph.startswith("OK"):
    p5_eph = wait_preload("test-dvm", exclude=p5_kill)
    if p5_eph:
        run(f"qvm-volume list {p5_eph}")
    run("timeout 540 qvm-run --dispvm=test-dvm --no-gui -p -u root 'qubesdb-read /qubes-ephemeral-storage 2>&1 || true; lsblk'", timeout=600)
    run("qvm-features --unset test-dvm ephemeral-storage")

run("qvm-features --unset test-dvm preload-dispvm-max")
time.sleep(3)
journal(since)
