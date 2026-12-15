import sys, time
sys.path.insert(0, '/root/u63')
from u63lib import *
DVM, ARM = 'dvm-a', 'reverted'
header(f'EXP-U63 finding 02, path 1: disposable requested from a running disposable template with a deferred template change, arm {ARM}')
rc, _o = run(f'qvm-check {DVM}', show=False)
if rc != 0:
    run(f'qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True {DVM}')
run('grep -n "clone=False" /usr/lib/python3.13/site-packages/qubes/vm/appvm.py /usr/lib/python3.13/site-packages/qubes/vm/dispvm.py')
qstate(DVM, 'P1-0 halted')
start(DVM)
run(f'qvm-prefs {DVM} template debian-13-xfce')
qstate(DVM, 'P1-1 running, deferred change to debian-13-xfce')
before = {r[0] for r in dispvms()}
t = time.time()
log('P1-2 dom0 asks for a new disposable of it')
run(f'qvm-run -p --dispvm={DVM} --no-gui "grep -E ^ID= /etc/os-release"', timeout=420)
time.sleep(5)
new = [r for r in dispvms() if r[0] not in before]
print(f'NEW_DISPVMS {ARM}: {new}', flush=True)
run(f"journalctl -u qubesd --since @{int(t)} --no-pager -o short-iso | grep -E 'AttributeError|Traceback|Start failed|template_for_dispvms|get_feat_preload|Removing|disp' | tail -30")
found = xml_report()
ok = qubesd_restart_check(f'path 1 {ARM}')
if not ok:
    recover_xml()
    qubesd_restart_check(f'path 1 {ARM} after recovery')
for r in dispvms():
    if r[0] not in before:
        run(f'qvm-kill {r[0]}; qvm-remove -f {r[0]}', timeout=300)
shutdown(DVM)
run(f'qvm-prefs {DVM} template fedora-44-xfce')
qstate(DVM, 'P1-9 reset for the next arm')
print(f'SUMMARY f02 path1 {ARM}: new_dispvms={new} xml_bad={[f for f in found if f[3] == "TemplateVM"]} qubesd_restart_ok={ok}', flush=True)
