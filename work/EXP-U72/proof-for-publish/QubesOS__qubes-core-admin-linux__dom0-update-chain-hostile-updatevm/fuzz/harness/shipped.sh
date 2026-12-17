set -e
mkdir -p /fuzz/shipped && cd /fuzz/shipped
curl -sSfLO https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
rpmkeys --dbpath=/fuzz/keydb -Kv qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm | grep -E 'Header V4|SHA256|OK|NOT' | head -5
sha256sum qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm
rpm2cpio qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm | cpio -idm --quiet ./usr/bin/rpmcanon
ls -la usr/bin/rpmcanon; sha256sum usr/bin/rpmcanon
timeout 3000 python3 /fuzz/cfg/shipped_vs_build.py
