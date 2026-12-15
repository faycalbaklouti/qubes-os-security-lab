cd /a && rm -rf x && mkdir x && cd x && rpm2cpio ../qubes-core-agent-networking-4.3.48-1.fc44.noarch.rpm | cpio -idm --quiet 2>/dev/null
sha256sum usr/lib/qubes/init/network-proxy-setup.sh usr/lib/systemd/system/qubes-network.service usr/lib/systemd/system/qubes-firewall.service
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE} built %{BUILDTIME:date}\n' ../qubes-core-agent-networking-4.3.48-1.fc44.noarch.rpm 2>/dev/null
