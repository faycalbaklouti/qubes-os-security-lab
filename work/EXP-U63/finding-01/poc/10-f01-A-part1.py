import sys, time, subprocess
sys.path.insert(0, '/root/u63')
from u63lib import *
VM, OLD, NEW = 'anon-whonix', 'whonix-workstation-18', 'fedora-44-xfce'
MATRIX = [('qubes.GetDate','@default'),('qubes.OpenURL','personal'),('qubes.OpenInVM','personal'),('qubes.StartApp','personal'),('qubes.OpenURL','@dispvm'),('qubes.OpenInVM','@dispvm'),('sdwdate-gui.Connect','sys-whonix'),('sdwdate-gui.ConnectCheck','sys-whonix'),('whonix.NewStatus','sys-whonix')]
header('EXP-U63 finding 01, case A: running Whonix Workstation qube, template changed to Fedora (part 1)')
run(f'qvm-prefs {VM} netvm; qvm-prefs {VM} default_dispvm; qvm-features {VM}')
qstate(VM, 'A0 halted baseline')
start(VM)
qstate(VM, 'A1 running, before change')
guest_os(VM)
run(f'qvm-volume info {VM}:root source')
t0 = time.time()
log('A1 guest calls before the change (made from inside the qube)')
print(guest_call(VM, '@default', 'qubes.GetDate'))
print(guest_call(VM, 'personal', 'qubes.OpenURL', stdin='https://example.org/u63-before-change'))
print(guest_call(VM, 'personal', 'qubes.OpenInVM'))
log('A1 policy decisions before the change (qrexec FilePolicy with live system info from qubesd)')
for svc, dst in MATRIX:
    pol(svc, VM, dst)
pjournal(t0)
log(f'A2 dom0: qvm-prefs {VM} template {NEW} while {VM} runs')
run(f'qvm-prefs {VM} template {NEW}')
qstate(VM, 'A2 running, after change')
guest_os(VM)
run(f'qvm-volume info {VM}:root source')
t1 = time.time()
log('A2 guest calls after the change')
print(guest_call(VM, '@default', 'qubes.GetDate'))
log('A2 policy decisions after the change')
for svc, dst in MATRIX:
    pol(svc, VM, dst)
pjournal(t1)
log('A3 starting qubes.OpenURL anon-whonix -> personal in the background; expect an ask prompt in dom0')
open('/root/u63/t_ask', 'w').write(str(int(time.time())))
with open('/root/u63/ask.out', 'w') as out:
    subprocess.Popen(['qvm-run', '-p', '--no-autostart', '-u', 'user', VM,
                      "printf %s https://example.org/u63-after-change | timeout 150 qrexec-client-vm personal qubes.OpenURL; echo guest_rc=$?"],
                     stdout=out, stderr=subprocess.STDOUT, stdin=subprocess.DEVNULL, start_new_session=True)
time.sleep(12)
run("sudo -u user env DISPLAY=:0 sh -c 'for w in $(xdotool search --onlyvisible --name . 2>/dev/null); do echo \"$w $(xdotool getwindowname $w)\"; done'")
run('cat /root/u63/ask.out')
