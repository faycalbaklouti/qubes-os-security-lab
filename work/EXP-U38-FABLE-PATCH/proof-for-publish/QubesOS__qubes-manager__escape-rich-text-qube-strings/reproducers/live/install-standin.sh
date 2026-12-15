#!/bin/bash
# Put the stand-in services into the two qubes, as root inside them: that is what a compromised qube controls.
set -eu
D=/home/user/e2e/standin
put() { qvm-run --pass-io -u root "$1" "cat > $2" < "$3"; }
qvm-run --pass-io -u root sys-firewall 'mkdir -p /usr/local/share/standin; [ -f /etc/qubes-rpc/qubes.TemplateSearch.orig ] || cp -a /etc/qubes-rpc/qubes.TemplateSearch /etc/qubes-rpc/qubes.TemplateSearch.orig'
put sys-firewall /usr/local/share/standin/templates.txt $D/templates.txt
put sys-firewall /usr/local/share/standin/search-stderr.txt $D/search-stderr.txt
put sys-firewall /etc/qubes-rpc/qubes.TemplateSearch $D/qubes.TemplateSearch
qvm-run --pass-io -u root sys-firewall 'chmod 755 /etc/qubes-rpc/qubes.TemplateSearch; rm -f /run/standin-mode; ls -la /etc/qubes-rpc/qubes.TemplateSearch*'
qvm-run --pass-io -u root sys-usb 'mkdir -p /usr/local/share/standin; for s in Backup Restore; do [ -f /etc/qubes-rpc/qubes.$s.orig ] || cp -a /etc/qubes-rpc/qubes.$s /etc/qubes-rpc/qubes.$s.orig; done'
put sys-usb /usr/local/share/standin/backup-stderr.txt $D/backup-stderr.txt
put sys-usb /usr/local/share/standin/restore-stderr.txt $D/restore-stderr.txt
put sys-usb /etc/qubes-rpc/qubes.Backup $D/qubes.Backup
put sys-usb /etc/qubes-rpc/qubes.Restore $D/qubes.Restore
qvm-run --pass-io -u root sys-usb 'chmod 755 /etc/qubes-rpc/qubes.Backup /etc/qubes-rpc/qubes.Restore; rm -f /run/standin-mode; ls -la /etc/qubes-rpc/qubes.Backup* /etc/qubes-rpc/qubes.Restore*'
