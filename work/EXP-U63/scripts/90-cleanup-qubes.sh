echo "## host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) lab=u63 (nested R4.4 on aws4, KSM on at L0)"
for q in ksapp dvm-a dvm-c; do qvm-check -q $q 2>/dev/null && { qvm-shutdown --wait $q 2>/dev/null; qvm-remove -f $q; echo "removed $q rc=$?"; }; done
qvm-check -q debian-13-ks 2>/dev/null && { qvm-remove -f debian-13-ks; echo "removed debian-13-ks rc=$?"; }
ls /etc/qubes/policy.d/ | grep -i u63 || echo "no test policy files left"
for q in anon-whonix work personal; do echo "$q: template=$(qvm-prefs $q template) active=$(qvm-prefs $q active_template) default_dispvm=$(qvm-prefs $q default_dispvm) tags=$(qvm-tags $q list | tr '\n' ' ') gui-events-max-delay=$(qvm-features $q gui-events-max-delay 2>/dev/null)"; done
qvm-features fedora-44-xfce updates-available 2>/dev/null || echo "fedora-44-xfce: no updates-available flag"
qvm-ls --raw-data --fields NAME,STATE,CLASS
rpm -V qubes-core-admin-addon-whonix qubes-core-admin-addon-kicksecure && echo ADDONS_RPMV_CLEAN
rpm -V qubes-core-dom0
