#!/bin/bash
# r44-audit: update the Qubes packages in the two default templates from the devel testing repositories.
L=/root/completion-20261212/r44-audit
exec > $L/template-update.log 2>&1 < /dev/null
echo "== $(date -u +%FT%TZ) boot_id $(cat /proc/sys/kernel/random/boot_id)"
qvm-run -p -u root fedora-44-xfce 'P=$(rpm -qa --qf "%{NAME}\n" | grep -E "^(qubes-|python3-qubes|python3-xen|xen-|pipewire-qubes|pulseaudio-qubes|libvchan)" | sort -u); echo "before: $(rpm -q qubes-core-agent qubes-gui-agent qubes-core-qrexec-vm qubes-usb-proxy qubes-db-vm | tr "\n" " ")"; dnf -y --refresh upgrade $P > /tmp/dnf-r44.log 2>&1; echo "dnf rc=$?"; tail -4 /tmp/dnf-r44.log; echo "after: $(rpm -q qubes-core-agent qubes-core-agent-networking qubes-gui-agent qubes-core-qrexec-vm qubes-usb-proxy qubes-db-vm pipewire-qubes 2>&1 | tr "\n" " ")"' 2>&1 | sed 's/^/fedora-44-xfce: /'
echo "== fedora done $(date -u +%T)"
qvm-run -p -u root debian-13-xfce 'grep -rhvE "^#|^$" /etc/apt/sources.list.d/ | head -8; P=$(dpkg-query -W -f="\${Package}\n" | grep -E "^(qubes-|python3-qubes|libvchan|xen-|pipewire-qubes|pulseaudio-qubes)" | sort -u); echo "before: $(dpkg-query -W qubes-core-agent qubes-gui-agent qubes-core-qrexec | tr "\n" " ")"; apt-get -q update > /tmp/apt-r44.log 2>&1; DEBIAN_FRONTEND=noninteractive apt-get -y -q -o Dpkg::Options::=--force-confold install --only-upgrade $P >> /tmp/apt-r44.log 2>&1; echo "apt rc=$?"; tail -4 /tmp/apt-r44.log; echo "after: $(dpkg-query -W qubes-core-agent qubes-core-agent-networking qubes-gui-agent qubes-core-qrexec qubes-usb-proxy 2>&1 | tr "\n" " ")"' 2>&1 | sed 's/^/debian-13-xfce: /'
echo "== debian done $(date -u +%T)"
qvm-shutdown --wait fedora-44-xfce debian-13-xfce
echo "TEMPLATES_DONE $(date -u +%FT%TZ)"
