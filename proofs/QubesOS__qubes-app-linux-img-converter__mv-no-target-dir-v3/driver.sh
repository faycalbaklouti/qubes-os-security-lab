#!/bin/sh
# dom0 driver on bare-metal host 2. Throwaway qube e2e-rv3img-work (app qube of fedora-44-xfce, no net qube).
D=/root/e2e/RV3IMG
V=e2e-rv3img-work
echo "=== dom0 $(rpm -q qubes-core-dom0) xen=$(xl info | awk '/xen_version/{print $3}') default_dispvm=$(qubes-prefs default_dispvm) KSM run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo n/a) $(date -u)"
qvm-create -q --class AppVM --template fedora-44-xfce --label red --prop netvm= $V || exit 1
qvm-start -q $V
qvm-run -q --pass-io -u user $V 'cat > /tmp/g.sh' < $D/guest.sh
for t in rv3fix rv3main; do qvm-run -q --pass-io -u root $V "cat > /tmp/$t.rpm" < $D/qubes-img-converter-1.2.19-1.fc44.$t.noarch.rpm; done
echo "--- arm 1: stock package from the Qubes repository"
qvm-run -q --pass-io -u root $V 'rpm -V qubes-img-converter && echo "rpm -V clean"'
qvm-run --pass-io -u user $V 'bash /tmp/g.sh stock'
echo "--- arm 2: package built from the fix branch"
qvm-run -q --pass-io -u root $V 'rpm -U --force /tmp/rv3fix.rpm && rpm -V qubes-img-converter && echo "rpm -V clean"'
qvm-run --pass-io -u user $V 'bash /tmp/g.sh patched'
echo "--- arm 3: package built from main (fix reverted)"
qvm-run -q --pass-io -u root $V 'rpm -U --force --oldpackage /tmp/rv3main.rpm && rpm -V qubes-img-converter && echo "rpm -V clean"'
qvm-run --pass-io -u user $V 'bash /tmp/g.sh reverted'
qvm-shutdown -q --wait --timeout 120 $V; qvm-remove -q -f $V
echo "throwaway qube removed: $(qvm-check -q $V 2>/dev/null && echo no || echo yes); disposables running: $(qvm-ls --running --raw-data --fields name,class | grep -c DispVM)"
