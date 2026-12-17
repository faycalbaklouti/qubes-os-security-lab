#!/bin/bash
set -euo pipefail
exec > >(tee -a /fuzz/logs/setup.log) 2>&1
echo "== setup $(date -u +%FT%TZ) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
cp /fuzz/cfg/qubes-r43.repo /etc/yum.repos.d/
rm -f /etc/yum.repos.d/updates-archive.repo
dnf5 -y -q install gcc gcc-c++ make git curl python3-rpm cpio zstd xz diffutils which >/dev/null
dnf5 -y -q install --releasever=41 rpm-devel-4.20.1-1.fc41 >/dev/null 2>&1 ||
    dnf5 -y -q install --releasever=41 --repo=updates \
        --setopt=updates.baseurl=https://dl.fedoraproject.org/pub/archive/fedora/linux/updates/41/Everything/x86_64/ \
        rpm-devel-4.20.1-1.fc41 >/dev/null
rpm -q rpm rpm-libs rpm-devel rpm-sequoia python3-rpm
if ! [ -x /root/.cargo/bin/cargo ]; then
    curl -sSf https://sh.rustup.rs | sh -s -- -y -q --profile minimal --default-toolchain nightly
fi
. /root/.cargo/env
export RUSTFLAGS="--cap-lints=warn"
rustc --version
command -v cargo-fuzz >/dev/null || cargo install -q cargo-fuzz --locked
cargo fuzz --version

rm -rf /fuzz/keydb && mkdir -p /fuzz/keydb
rpmkeys --dbpath=/fuzz/keydb --import /etc/pki/rpm-gpg/RPM-GPG-KEY-fedora-41-primary
rpmkeys --dbpath=/fuzz/keydb --import /fuzz/cfg/qubes-release-4.3-signing-key.asc
rpm --dbpath=/fuzz/keydb -q gpg-pubkey --qf '%{name}-%{version}-%{release} %{summary}\n'

mkdir -p /fuzz/seeds /fuzz/dl
cd /fuzz/dl
if ! ls /fuzz/seeds/*.rpm >/dev/null 2>&1; then
    for repo in updates q43-current; do
        dnf5 -q repoquery --releasever=41 --repo=$repo --arch=noarch,x86_64 \
            --qf '%{downloadsize} %{name}\n' '*' > all-$repo.txt 2>/dev/null
        sort -n all-$repo.txt > sorted-$repo.txt
        awk '$1 > 4000 && $1 < 40000 {print $2}' sorted-$repo.txt > small-$repo.txt
        n=0
        while read -r pkg && [ $n -lt 4 ]; do
            rm -rf /fuzz/dl/one && mkdir -p /fuzz/dl/one
            dnf5 -q download --releasever=41 --repo=$repo --destdir=/fuzz/dl/one "$pkg" >/dev/null 2>&1 || continue
            for f in /fuzz/dl/one/*.rpm; do
                [ -f "$f" ] || continue
                if rpmkeys --dbpath=/fuzz/keydb -K "$f" > check.txt 2>&1 && grep -q 'digests signatures OK' check.txt; then
                    cp "$f" /fuzz/seeds/
                    n=$((n + 1))
                fi
            done
        done < small-$repo.txt
    done
fi
ls -la /fuzz/seeds
for f in /fuzz/seeds/*.rpm; do rpmkeys --dbpath=/fuzz/keydb -Kv "$f" > check.txt 2>&1; grep -m4 -E 'Header V4|SHA256|Payload|OK' check.txt; done

cp -r /fuzz/src/rpm-oxide /fuzz/build-src 2>/dev/null || true
rm -rf /fuzz/build-src/fuzz
cp -r /fuzz/cfg/fuzz /fuzz/build-src/fuzz
cd /fuzz/build-src
cargo build -q --release -p rpm-writer --features bin
ls -la target/release/rpmcanon
cd /fuzz/build-src/fuzz
cargo fuzz build -a canon_full
cargo fuzz build -a canon_splice
cargo fuzz build -a sigpkt
ls -la target/x86_64-unknown-linux-gnu/release/ | grep -E 'canon|sigpkt'
python3 /fuzz/cfg/make_corpus.py
echo "SETUP_DONE $(date -u +%FT%TZ)"
