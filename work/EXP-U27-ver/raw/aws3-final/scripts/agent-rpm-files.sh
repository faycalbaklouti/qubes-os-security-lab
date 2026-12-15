#!/bin/bash
# EXP-U27-ver: the two files as shipped in qubes-core-agent-networking 4.3.48-1.fc44 against git tag v4.3.48 / main
set -u
B=/srv/qubes-lab/runs/EXP-U27-ver/build; IMG=localhost/track-c-8481-f41:latest; mkdir -p $B/agent; cd $B/agent
R=qubes-core-agent-networking-4.3.48-1.fc44.noarch.rpm
[ -f $R ] || curl -sS -fLO https://yum.qubes-os.org/r4.3/current/vm/fc44/rpm/$R
sha256sum $R
cat > in.sh <<'EOS'
cd /a && rm -rf x && mkdir x && cd x && rpm2cpio ../qubes-core-agent-networking-4.3.48-1.fc44.noarch.rpm | cpio -idm --quiet 2>/dev/null
sha256sum usr/lib/qubes/init/network-proxy-setup.sh usr/lib/systemd/system/qubes-network.service usr/lib/systemd/system/qubes-firewall.service
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE} built %{BUILDTIME:date}\n' ../qubes-core-agent-networking-4.3.48-1.fc44.noarch.rpm 2>/dev/null
EOS
podman run --rm --network none -v $B/agent:/a $IMG bash /a/in.sh
echo "--- diff git main (stock dir of the lane) vs shipped file:"
diff -u /srv/qubes-lab/runs/EXP-U27-ver/f2/stock/network-proxy-setup.sh x/usr/lib/qubes/init/network-proxy-setup.sh && echo IDENTICAL_SCRIPT
diff -u /srv/qubes-lab/runs/EXP-U27-ver/f2/stock/qubes-network.service x/usr/lib/systemd/system/qubes-network.service && echo IDENTICAL_UNIT
