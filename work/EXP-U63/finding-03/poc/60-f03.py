import sys, time
sys.path.insert(0, '/root/u63')
from u63lib import *
VM = 'slowstop'
UNIT = """[Unit]
Description=EXP-U63 slow stop
[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/true
ExecStop=/bin/sleep {d}
TimeoutStopSec=300
"""
def arm_guest(d):
    guest(VM, "cat > /run/systemd/system/u63-slow.service <<'EOF'\n" + UNIT.format(d=d) + "EOF\nsystemctl daemon-reload && systemctl start u63-slow.service && systemctl is-active u63-slow.service", user='root')
def domain_gone(limit=90):
    for _ in range(limit):
        rc, _o = run(f'xl domid {VM}', show=False)
        if rc != 0:
            return True
        time.sleep(1)
    return False
header('EXP-U63 finding 03: qubesd power state after a shutdown that ends close to the shutdown timeout')
run(f'qvm-create --class AppVM --template fedora-44-xfce --label gray --property netvm= {VM}')
log('C0 calibration: guest holds its shutdown for 5 s, default timeout')
start(VM)
arm_guest(5)
t0 = time.time()
run(f'qvm-shutdown --wait {VM}', timeout=200)
s0 = time.time() - t0
log(f'C0 shutdown took {s0:.2f} s with a 5 s hold')
T = 20
run(f'qvm-prefs {VM} shutdown_timeout {T}')
base = T - (s0 - 5)
hits = 0
for k in (-2.0, -1.5, -1.0, -0.75, -0.5, -0.25, 0.0, 0.25):
    d = round(base + k, 2)
    log(f'S trial: hold {d} s, shutdown_timeout {T} s')
    start(VM)
    arm_guest(d)
    t1 = time.time()
    rc, out = run(f'qvm-shutdown --wait {VM}; echo shutdown_rc=$?', timeout=200)
    el = time.time() - t1
    gone = domain_gone()
    time.sleep(5)
    st = qstate(VM, f'trial hold={d}')
    rc2, vstate = run(f'virsh -c xen:/// domstate {VM}', show=False)
    wedged = gone and st['power'] != 'Halted'
    print(f'TRIAL hold={d} shutdown_call={el:.2f}s rc_line={out.splitlines()[-1] if out else ""} xen_domain_gone={gone} libvirt={vstate.strip()} qubesd_power={st["power"]} wedged={wedged}', flush=True)
    if wedged:
        hits += 1
        log('W the qube has no Xen domain, libvirt reports it shut off, qubesd still reports it as running')
        run(f'qvm-ls --raw-data --fields NAME,STATE {VM}; xl list | grep -c {VM}')
        run(f'qvm-start {VM}; echo start_rc=$?', timeout=120)
        run(f'qvm-shutdown {VM}; echo shutdown_rc=$?', timeout=120)
        run(f'qvm-kill {VM}; echo kill_rc=$?', timeout=120)
        run(f"journalctl -u qubesd --since @{int(t1)} --no-pager -o short-iso | grep -E '{VM}|Timeout|timeout|invalid domain' | tail -20")
        run('systemctl restart qubesd; sleep 3; systemctl is-active qubesd', timeout=120)
        qstate(VM, 'after qubesd restart')
        if hits >= 2:
            break
    else:
        rc, _o = run(f'xl domid {VM}', show=False)
        if rc == 0:
            run(f'qvm-kill {VM}', timeout=120)
print(f'SUMMARY f03: calibration={s0:.2f}s timeout={T}s hits={hits}', flush=True)
run(f'qvm-remove -f {VM}', timeout=300)
