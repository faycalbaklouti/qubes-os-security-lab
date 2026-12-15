#!/bin/bash
# qubes-issues#11350 end to end in the published archlinux template installed with qvm-template.
D=/root/e2e/TR2a/arch; T=archlinux
ts(){ date -u +%FT%TZ; }
echo "== $(ts) host: $(cat /etc/qubes-release) kernel $(uname -r) xen $(xl info | awk "/xen_version/{print \$3}") ksm_run=$(cat /sys/kernel/mm/ksm/run)"
echo "\$ rpm -K /var/tmp/e2e-tr2a/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm"
rpm -K /var/tmp/e2e-tr2a/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm
echo "\$ sha256sum (same file)"; sha256sum /var/tmp/e2e-tr2a/qubes-template-archlinux-4.3.0-202608190001.noarch.rpm
echo "\$ qvm-template install --keyring=/etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.3-templates-community <that rpm>  (exit 0, log: install.log)"
echo "\$ qvm-template list --installed | grep arch"; qvm-template list --installed | grep arch
echo "\$ qvm-prefs $T netvm -> '$(qvm-prefs $T netvm)' (no network)"
qvm-start $T || exit 1
qvm-run -u root -p $T "uname -r; pacman -Q pacman gnupg archlinux-keyring qubes-vm-core 2>&1; mkdir -p /var/tmp/tr2a"
qvm-run -u root --pass-io $T "tar -xz -C /var/tmp/tr2a" < $D/tr2a-repo.tgz
qvm-run -u root --pass-io $T "cat > /var/tmp/tr2a/t.sh; chmod +x /var/tmp/tr2a/t.sh" < $D/arch-in-template.sh
qvm-run -u root --pass-io $T "cat > /var/tmp/tr2a/rekey.sh; chmod +x /var/tmp/tr2a/rekey.sh" < $D/rekey.sh
echo; echo "======== BEFORE: template as published"
qvm-run -u root -p $T "/var/tmp/tr2a/t.sh before" 2>&1
echo; echo "======== RE-KEY: commands from the first comment (without pacman -Syu)"
qvm-run -u root -p $T "/var/tmp/tr2a/rekey.sh" 2>&1 | tail -n 30
echo "\$ qvm-shutdown --wait $T; qvm-start $T"
qvm-shutdown --wait $T; qvm-start $T
echo; echo "======== AFTER: re-keyed template, after a restart"
qvm-run -u root -p $T "/var/tmp/tr2a/t.sh after" 2>&1
qvm-shutdown --wait $T
echo "== $(ts) done"
