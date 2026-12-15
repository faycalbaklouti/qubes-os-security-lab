#!/bin/sh
# dom0 driver, EXP-U13-ver finding 02 (img-converter), aws3 lab
D=/root/e2e/exp-u13-ver
V=e2e-u13v-img
echo "=== dom0 $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id); $(rpm -q qubes-core-dom0); default_dispvm=$(qubes-prefs default_dispvm); $(date -u)"
qvm-run -q --pass-io -u user $V 'cat > /tmp/g.sh' < $D/u13v_img_guest.sh
qvm-run -q --pass-io -u root $V 'cat > /tmp/fixed.gnome' < $D/u13v_qvm-convert-img.gnome.fixed
qvm-run --pass-io -u user $V 'bash /tmp/g.sh before-stock-1.2.19'
qvm-run --pass-io -u root $V 'install -m 0755 /tmp/fixed.gnome /usr/lib/qubes/qvm-convert-img.gnome; rpm -V qubes-img-converter; diff -u <(rpm2cpio /dev/null 2>/dev/null) /dev/null >/dev/null; true'
qvm-run --pass-io -u user $V 'bash /tmp/g.sh after-fix-mv-T'
echo "disposables left running: $(qvm-ls --running --raw-data --fields name,class | grep DispVM | grep -v -e sys-firewall -e sys-usb | wc -l)"
