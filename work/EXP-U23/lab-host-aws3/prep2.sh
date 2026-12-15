#!/bin/bash
# EXP-U23 prep 2, run as root in the lab u23 dom0 (private nested Qubes OS 4.3.2 lab on aws3; KSM is on at L0).
# 1) narrows the GUI and audio scopes to three throwaway qubes, 2) plants a marker in the private volume of
# the out-of-scope dvm template, 3) unpacks hypothesis, 4) copies the driver into the source qubes.
set -u
D=/root/completion-20261212/EXP-U23
cd $D || exit 1
exec > >(tee -a $D/prep2.log) 2>&1
echo "=== prep2 start $(date -u +%FT%TZ) boot_id=$(cat /proc/sys/kernel/random/boot_id) host=$(hostname)"
rpm -q qubes-core-dom0 qubes-core-qrexec-dom0 qubes-core-admin-client qubes-mgmt-salt-dom0-virtual-machines xen-hypervisor python3
SEC=$(cat $D/secret.txt)
IN="e2e-u23-in1 e2e-u23-in2 e2e-u23-dvm"
echo "=== narrow the scopes: every qube except $IN gets guivm=dom0 and audiovm=dom0"
for vm in $(qvm-ls --raw-list); do
  case " $IN dom0 sys-gui sys-audio " in *" $vm "*) continue;; esac
  for p in guivm audiovm; do
    cur=$(qvm-prefs "$vm" $p 2>/dev/null)
    [ "$cur" = dom0 ] || qvm-prefs "$vm" $p dom0 || echo "WARN could not set $vm.$p"
  done
done
qvm-prefs sys-audio guivm dom0
for vm in $IN; do qvm-prefs -D $vm guivm; qvm-prefs -D $vm audiovm; done
echo "=== the restore-management stand-in gets the feature dom0 gives the real restore disposable"
qvm-features e2e-u23-rmgmt tag-created-vm-with backup-restore-in-progress
echo "=== marker in the private volume of the out-of-scope dvm template e2e-u23-out-dvm"
qvm-start --skip-if-running e2e-u23-out-dvm
qvm-run -p e2e-u23-out-dvm "echo DVMSECRET$SEC > /home/user/u23-dvm-secret; sync; cat /home/user/u23-dvm-secret" </dev/null
qvm-shutdown --wait e2e-u23-out-dvm
echo "=== hypothesis (pure-Python wheels unpacked to $D/pylib)"
python3 - <<'PY'
import glob, os, zipfile
d = '/root/completion-20261212/EXP-U23'
os.makedirs(d + '/pylib', exist_ok=True)
for w in sorted(glob.glob(d + '/wheels/*.whl')):
    zipfile.ZipFile(w).extractall(d + '/pylib')
    print('unpacked', os.path.basename(w))
PY
PYTHONPATH=$D/pylib python3 -c 'import hypothesis, sys; print("hypothesis", hypothesis.__version__, "python", sys.version.split()[0])'
echo "=== driver into the source qubes"
for src in sys-gui sys-audio e2e-u23-rmgmt; do
  qvm-start --skip-if-running $src
  qvm-run -p $src 'mkdir -p /home/user/u23 && cat > /home/user/u23/u23drv.py && chmod 755 /home/user/u23/u23drv.py && python3 --version && command -v qrexec-client-vm' < $D/u23drv.py
done
echo "=== state after prep2"
qvm-ls --raw-data -O NAME,CLASS,STATE,GUIVM,AUDIOVM,TAGS | column -t -s'|'
echo "=== prep2 end $(date -u +%FT%TZ)"
