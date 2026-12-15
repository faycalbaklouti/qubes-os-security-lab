import sys, time
sys.path.insert(0, '/root/u63')
from u63lib import *
DVM, SRC = 'dvm-b', 'work'
header('EXP-U63 finding 02, path 2: preload refill from a running disposable template with a deferred template change (stock)')
run(f'qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True {DVM}')
run(f'qvm-features {DVM} preload-dispvm-max 1')
pre = None
for i in range(60):
    for r in dispvms():
        if r[3] == DVM:
            rc, out = run(f'qvm-features {r[0]} preload-dispvm-completed', show=False)
            if out.strip() == '1':
                pre = r[0]
    if pre:
        break
    time.sleep(10)
log(f'P2-0 waiting preload: {pre}')
run('qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep DispVM')
start(DVM)
run(f'qvm-prefs {DVM} template debian-13-xfce')
qstate(DVM, 'P2-1 running, deferred change to debian-13-xfce')
run(f'qvm-prefs {SRC} default_dispvm {DVM}')
start(SRC)
before = {r[0] for r in dispvms()}
t = time.time()
log(f'P2-2 the qube {SRC} uses its @dispvm; this consumes the waiting preload and qubesd refills it in the background')
print(guest_call(SRC, '@dispvm', 'qubes.VMShell', stdin='grep -E ^ID= /etc/os-release\n', timeout=180))
time.sleep(90)
new = [r for r in dispvms() if r[0] not in before]
print(f'NEW_DISPVMS path2: {new}', flush=True)
run(f"journalctl -u qubesd --since @{int(t)} --no-pager -o short-iso | grep -E 'AttributeError|Traceback|Start failed|template_for_dispvms|get_feat_preload|preload|disp' | tail -40")
found = xml_report()
ok = qubesd_restart_check('path 2 stock')
if not ok:
    recover_xml()
    qubesd_restart_check('path 2 stock after recovery')
run(f'qvm-prefs --default {SRC} default_dispvm')
shutdown(SRC)
run(f'qvm-features --unset {DVM} preload-dispvm-max')
time.sleep(10)
for r in dispvms():
    if r[3] == DVM:
        run(f'qvm-kill {r[0]}; qvm-remove -f {r[0]}', timeout=300)
shutdown(DVM)
run(f'qvm-remove -f {DVM}', timeout=300)
run('qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep DispVM')
print(f'SUMMARY f02 path2 stock: preload={pre} new_dispvms={new} xml_bad={[f for f in found if f[3] == "TemplateVM"]} qubesd_restart_ok={ok}', flush=True)
