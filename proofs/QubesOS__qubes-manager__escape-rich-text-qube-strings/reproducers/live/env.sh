#!/bin/bash
# Record where and on what the run happens.
echo "date=$(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_in_dom0=$(cat /sys/kernel/mm/ksm/run)"
cat /etc/qubes-release
echo "kernel=$(uname -r) $(xl info | grep xen_version | tr -s ' ')"
rpm -q qubes-manager qubes-core-admin-client qubes-core-dom0 qubes-desktop-linux-manager python3-pyqt6 qt6-qtbase qt6-qtsvg qt6-qtpdf xdotool
echo "updatevm=$(qubes-prefs updatevm) default_template=$(qubes-prefs default_template)"
qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE | grep -E "^(dom0|sys-firewall|sys-usb|sys-net|work)\|"
for q in sys-firewall sys-usb; do echo "$q: $(qvm-run --pass-io --no-gui -q $q 'rpm -q qubes-core-agent' < /dev/null)"; done
