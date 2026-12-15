VM=e2e-u4lv-pci
qvm-device pci assign --required $VM dom0:00_05.0 -o no-strict-reset=True
qvm-start $VM
ID=$(xl domid $VM)
echo "domid=$ID"
xl pci-list $VM; echo "pci-list rc=$?"
xl pci-list $ID
xenstore-ls -f /libxl/$ID | grep -i pci
xenstore-ls -f /local/domain/0/backend | grep -i pci | head
xl list
