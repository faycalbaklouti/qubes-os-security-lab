import sys, os, shutil, glob
sys.path.insert(0, '/root/u63')
from u63lib import *
SP = '/usr/lib/python3.13/site-packages'
BK = '/root/u63/backup'
header('EXP-U63 finding 01: revert the test-only fix')
for b in sorted(os.listdir(BK)):
    pkg, name = b.split('__', 1)
    if name.endswith('.pycache'):
        dst = os.path.join(SP, pkg, '__pycache__', name[:-len('.pycache')])
    else:
        dst = os.path.join(SP, pkg, name)
    shutil.copy2(os.path.join(BK, b), dst)
    print('restored', dst, flush=True)
for p in ('qubeswhonix', 'qubeskicksecure'):
    for f in glob.glob(os.path.join(SP, p, '__pycache__', '*.pyc')):
        if not os.path.exists(os.path.join(BK, p + '__' + os.path.basename(f) + '.pycache')):
            os.remove(f)
            print('removed stray', f, flush=True)
rc, out = run('rpm -V qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure')
print('RPMV_CLEAN' if rc == 0 and not out.strip() else 'RPMV_NOT_CLEAN', flush=True)
run('sha256sum /usr/lib/python3.13/site-packages/qubeswhonix/__init__.py /usr/lib/python3.13/site-packages/qubeskicksecure/__init__.py')
run('systemctl restart qubesd; sleep 3; systemctl is-active qubesd; qvm-ls --raw-list | wc -l')
run('echo "$(date -u +%FT%TZ) EXP-U63 test-only fix reverted, rpm -V checked" >> /root/u63/SWAP.log; cat /root/u63/SWAP.log')
