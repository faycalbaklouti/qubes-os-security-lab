import sys, time
sys.path.insert(0, '/root/u63')
from u63lib import *
from qrexec.utils import get_system_info
header('EXP-U63 finding 05: system info cache after a named disposable template change, and NotifyUpdates digit limit')
for d in ('dvm-a', 'dvm-c'):
    rc, _o = run(f'qvm-check {d}', show=False)
    if rc != 0:
        run(f'qvm-create --class AppVM --template fedora-44-xfce --label red --property template_for_dispvms=True {d}')
run('qvm-create --class DispVM --template dvm-a --label red ndisp')
def show(tag):
    run(f'qvm-prefs ndisp template; qvm-prefs ndisp default_dispvm')
    si = get_system_info()['domains']['ndisp']
    print(f'SYSINFO {tag}: default_dispvm={si["default_dispvm"]}', flush=True)
    pol('qubes.OpenURL', 'ndisp', '@dispvm')
show('C0 created on dvm-a')
run('qvm-prefs ndisp template dvm-c')
show('C1 after qvm-prefs ndisp template dvm-c (halted)')
run('qvm-tags vault add u63-unrelated; qvm-tags vault del u63-unrelated')
show('C2 after an unrelated tag change')
run('qvm-remove -f ndisp')
log('N1 qubes.NotifyUpdates payload digit counts from an AppVM')
start('work')
t = time.time()
for n in (1, 4300, 4301, 4500):
    log(f'N1 payload of {n} digits')
    print(guest_call('work', 'dom0', 'qubes.NotifyUpdates', stdin='1' + '0' * (n - 1) if n > 1 else '1', timeout=30))
run(f"journalctl -u qubesd --since @{int(t)} --no-pager -o short-iso | grep -E 'NotifyUpdates|ValueError|Exceeds|unhandled' | tail -20")
run('systemctl is-active qubesd')
run('qvm-features fedora-44-xfce updates-available; qvm-features --unset fedora-44-xfce updates-available')
shutdown('work')
