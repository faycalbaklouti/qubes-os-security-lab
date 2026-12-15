import sys, time, subprocess
sys.path.insert(0, '/root/u63')
from u63lib import *
DVM = 'dvm-a'
header('EXP-U63 finding 02 follow-up on the fixed code: which template does the new disposable use?')
start(DVM)
run(f'qvm-prefs {DVM} template debian-13-xfce')
qstate(DVM, 'F1 running, deferred change')
run(f'qvm-volume info {DVM}:root source')
before = {r[0] for r in dispvms()}
p = subprocess.Popen(['qvm-run', '-p', f'--dispvm={DVM}', '--no-gui', 'grep -E ^ID= /etc/os-release; sleep 40'], stdout=subprocess.PIPE, stderr=subprocess.STDOUT, text=True)
name = None
for _ in range(60):
    new = [r for r in dispvms() if r[0] not in before]
    if new and new[0][2] == 'Running':
        name = new[0][0]
        break
    time.sleep(3)
log(f'F2 new disposable: {name}')
if name:
    qstate(name, 'F2 new disposable while it runs')
    run(f'qvm-volume info {name}:root source; qvm-volume info {name}:private source')
    run(f'qvm-prefs {name} template')
out, _ = p.communicate(timeout=300)
print('disposable output:', out.strip(), flush=True)
shutdown(DVM)
run(f'qvm-prefs {DVM} template fedora-44-xfce')
qstate(DVM, 'F9 reset')
