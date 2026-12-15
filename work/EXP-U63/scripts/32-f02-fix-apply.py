import sys, os, shutil, glob, difflib
sys.path.insert(0, '/root/u63')
from u63lib import *
VM = '/usr/lib/python3.13/site-packages/qubes/vm'
OLD = '        default=(lambda self: self.template),\n        doc="Template in use.",\n'
NEW = '        default=(lambda self: self.template),\n        clone=False,\n        doc="Template in use.",\n'
BK = '/root/u63/backup-f02'
header('EXP-U63 finding 02: apply the test-only fix (clone=False on active_template) to the installed qubesd')
os.makedirs(BK, exist_ok=True)
for mod in ('appvm', 'dispvm'):
    path = f'{VM}/{mod}.py'
    for f in [path] + glob.glob(f'{VM}/__pycache__/{mod}.*.pyc'):
        dst = os.path.join(BK, os.path.basename(f))
        if not os.path.exists(dst):
            shutil.copy2(f, dst)
    src = open(path).read()
    assert src.count(OLD) == 1, f'unexpected source in {path}'
    patched = src.replace(OLD, NEW)
    open(path, 'w').write(patched)
    sys.stdout.writelines(difflib.unified_diff(src.splitlines(True), patched.splitlines(True), fromfile=f'a/qubes/vm/{mod}.py', tofile=f'b/qubes/vm/{mod}.py'))
run(f'ls -la {BK}')
run('echo "$(date -u +%FT%TZ) EXP-U63 test-only fix for finding 02 applied to qubes/vm/appvm.py and dispvm.py (private lab)" >> /root/u63/SWAP.log')
run('systemctl restart qubesd; sleep 3; systemctl is-active qubesd; qvm-ls --raw-list | wc -l')
run('rpm -V qubes-core-dom0')
