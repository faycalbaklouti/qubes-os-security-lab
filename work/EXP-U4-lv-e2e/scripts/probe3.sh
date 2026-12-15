VM=e2e-u4lv-pci
xl pci-list $VM-dm
qvm-shutdown --wait --timeout 120 $VM
qvm-prefs $VM virt_mode pv; echo "set pv rc=$?"
qvm-prefs $VM virt_mode
grep -rn -i "pv" /usr/lib/python3*/site-packages/qubes/ext/pci.py | head
grep -rn "PCI devices" /usr/lib/python3*/site-packages/qubes/vm/qubesvm.py | head
