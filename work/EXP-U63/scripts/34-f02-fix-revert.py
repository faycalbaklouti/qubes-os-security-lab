import sys, os, shutil, glob
sys.path.insert(0, '/root/u63')
from u63lib import *
VM = '/usr/lib/python3.13/site-packages/qubes/vm'
BK = '/root/u63/backup-f02'
header('EXP-U63 finding 02: revert the test-only fix')
for b in sorted(os.listdir(BK)):
    dst = os.path.join(VM, '__pycache__', b) if b.endswith('.pyc') else os.path.join(VM, b)
    shutil.copy2(os.path.join(BK, b), dst)
    print('restored', dst, flush=True)
for mod in ('appvm', 'dispvm'):
    for f in glob.glob(f'{VM}/__pycache__/{mod}.*.pyc'):
        if not os.path.exists(os.path.join(BK, os.path.basename(f))):
            os.remove(f)
            print('removed stray', f, flush=True)
rc, out = run('rpm -V qubes-core-dom0')
print('RPMV_BASELINE' if out.strip() == '.M.......    /var/run/qubes' else 'RPMV_NOT_BASELINE', flush=True)
run(f'sha256sum {VM}/appvm.py {VM}/dispvm.py')
run('systemctl restart qubesd; sleep 3; systemctl is-active qubesd; qvm-ls --raw-list | wc -l')
run('echo "$(date -u +%FT%TZ) EXP-U63 test-only fix for finding 02 reverted, rpm -V checked" >> /root/u63/SWAP.log; cat /root/u63/SWAP.log')
