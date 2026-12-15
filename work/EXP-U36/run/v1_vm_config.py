from u36lib import *
import datetime, subprocess, time

header("V1 vm-config: exported features, key and value size limits, pre-set vs post-set, cross-qube isolation")
since = datetime.datetime.now().strftime("%Y-%m-%d %H:%M:%S")

run("qvm-start --skip-if-running work-test", timeout=600)

log("--- 1: which features reach /vm-config/ (running qube)")
run("qvm-features work-test non-vm-config-probe secret-non-vmconfig")
run("qvm-features work-test vm-config.alpha one")
run("qvm-features work-test vm-config.beta-2 'two words'")
run("qvm-features work-test vm-config.empty ''")
invm("work-test", "qubesdb-multiread /vm-config/; qubesdb-read /non-vm-config-probe 2>&1 || true")
run("qvm-features work-test vm-config.alpha updated")
invm("work-test", "qubesdb-read /vm-config/alpha")
run("qvm-features --unset work-test vm-config.alpha")
invm("work-test", "qubesdb-read /vm-config/alpha 2>&1 || true")
run("qvm-features --unset work-test vm-config.beta-2")
run("qvm-features --unset work-test vm-config.empty")
run("qvm-features --unset work-test non-vm-config-probe")

log("--- 2: key length and name character boundaries")
k52 = "a" * 52
k53 = "b" * 53
log("set 52-char config name:", call("work-test", "admin.vm.feature.Set", "vm-config." + k52, b"ok52"))
invm("work-test", "qubesdb-read /vm-config/" + k52)
call("work-test", "admin.vm.feature.Remove", "vm-config." + k52)

log("set 53-char config name (expect QubesValueError):", call("work-test", "admin.vm.feature.Set", "vm-config." + k53, b"bad53"))
log("check if rejected 53-char feature remained in memory (Advisory 42 s5b bug):", call("work-test", "admin.vm.feature.Get", "vm-config." + k53))
call("work-test", "admin.vm.feature.Remove", "vm-config." + k53)

log("set leading-digit name (expect QubesValueError):", call("work-test", "admin.vm.feature.Set", "vm-config.1digit", b"x"))
log("check if leading-digit remained in memory:", call("work-test", "admin.vm.feature.Get", "vm-config.1digit"))
call("work-test", "admin.vm.feature.Remove", "vm-config.1digit")

log("set empty config name vm-config.:", call("work-test", "admin.vm.feature.Set", "vm-config.", b"x"))
log("check if empty name remained in memory:", call("work-test", "admin.vm.feature.Get", "vm-config."))
call("work-test", "admin.vm.feature.Remove", "vm-config.")

log("set slash in feature name (expect ProtocolError before feature dict):", call("work-test", "admin.vm.feature.Set", "vm-config.a/b", b"x"))
log("set dot-dot in config name vm-config.a..b:", call("work-test", "admin.vm.feature.Set", "vm-config.a..b", b"dots"))
invm("work-test", "qubesdb-multiread /vm-config/")
call("work-test", "admin.vm.feature.Remove", "vm-config.a..b")

log("--- 3a: value size limits on RUNNING qube (QubesDB max value size)")
for sz in (3000, 3071, 3072, 3073, 4000, 4095, 4096, 5000):
    res = call("work-test", "admin.vm.feature.Set", "vm-config.sztest", b"V" * sz)
    in_mem = call("work-test", "admin.vm.feature.Get", "vm-config.sztest")
    log(f"running value len={sz}: set={res[:90]} | get_len={len(in_mem)-3 if in_mem.startswith('OK ') else in_mem}")
    if res.startswith("OK "):
        invm("work-test", "qubesdb-read /vm-config/sztest | wc -c")
    call("work-test", "admin.vm.feature.Remove", "vm-config.sztest")

log("--- 4c & 4d: guest FeaturesRequest and local QubesDB writes (while work-test is still running)")
invm("work-test", "qubesdb-write /features-request/vm-config.injected pwned && qrexec-client-vm dom0 qubes.FeaturesRequest; echo rc=$?")
log("dom0 check vm-config.injected on work-test:", call("work-test", "admin.vm.feature.Get", "vm-config.injected"))
log("dom0 check vm-config.injected on fedora-44-xfce:", call("fedora-44-xfce", "admin.vm.feature.Get", "vm-config.injected"))
invm("work-test", "qubesdb-write /vm-config/localonly guestval && qubesdb-read /vm-config/localonly")
log("dom0 check vm-config.localonly on work-test:", call("work-test", "admin.vm.feature.Get", "vm-config.localonly"))

log("--- 3b & 4a: oversized value set on HALTED qube blocking qvm-start, and TemplateVM non-inheritance on clean boot")
run("qvm-kill work-test")
time.sleep(2)
res_halted = call("work-test", "admin.vm.feature.Set", "vm-config.oversize", b"W" * 5000)
log("halted set len=5000:", res_halted)
run("qvm-start work-test 2>&1 || true", timeout=600)
show("after start attempt with 5000B vm-config", "work-test")
call("work-test", "admin.vm.feature.Remove", "vm-config.oversize")

run("qvm-features fedora-44-xfce vm-config.from-template tpl-secret")
run("qvm-start --skip-if-running work-test", timeout=600)
invm("work-test", "qubesdb-multiread /vm-config/")
run("qvm-features --unset fedora-44-xfce vm-config.from-template")

journal(since)
