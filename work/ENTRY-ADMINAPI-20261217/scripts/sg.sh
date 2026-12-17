
set -u
cd /srv/qubes-lab/runs/completion-20261212/ENTRY-ADMINAPI-20261217/src
V=qubes-mgmt-salt-dom0-virtual-machines
echo "#### admin-global-permissions anywhere"; grep -rn 'admin-global-permissions' . 2>/dev/null | grep -v '/src/.*@master' | head -20
for f in sys-gui.sls sys-gui-vm.sls sys-gui-vnc.sls sys-gui-vnc-vm.sls sys-gui-gpu.sls sys-gui-gpu-vm.sls default-mgmt-dvm.sls default-guivm.sls default-audiovm.sls; do echo "#### main $f"; grep -vE '^\s*$' $V@main/qvm/$f | head -60; done
echo "#### diff 4.3 vs main sys-gui*"; for f in sys-gui.sls sys-gui-vm.sls sys-gui-vnc.sls sys-gui-vnc-vm.sls sys-gui-gpu.sls sys-gui-gpu-vm.sls default-mgmt-dvm.sls; do diff -q $V@main/qvm/$f $<email>/qvm/$f; done
echo "#### pillar dirs"; find . -path '*pillar*' -type f | grep -v @master | head -40
echo "#### qubessalt __init__ 55-260 (main)"; sed -n '55,260p' qubes-mgmt-salt@main/qubessalt/__init__.py
