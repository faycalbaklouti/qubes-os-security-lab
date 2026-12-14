#!/bin/bash
# R1-254-REWORK: test packages for the live runs, on the build host.
# 1. The three packages of R1's runs (same files, checked by sha256): R4.3-signed, devel-signed, unstable-signed.
# 2. A key that stands in for the next release's signing key (RPM-GPG-KEY-qubes-4.4-primary; no R4.4 key exists
#    yet) and a copy of qubes-release signed with it, for the qubes-dist-upgrade STAGE 2 style run.
set -u
cd "$(dirname "$0")" || exit 1
mkdir -p pkgs && cd pkgs || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
get() {  # file, expected sha256, candidate base URLs...
    local f=$1 sum=$2 u; shift 2
    for u; do
        if curl -fsSL -o "$f.part" "$u/$f"; then
            if [ "$(sha256sum < "$f.part" | cut -d' ' -f1)" = "$sum" ]; then
                mv "$f.part" "$f"; echo "OK $f from $u"; return 0
            fi
            echo "sha256 mismatch for $f from $u"
        fi
    done
    rm -f "$f.part"; echo "MISSING $f"; return 1
}
Y=https://yum.qubes-os.org
get qubes-rpm-oxide-0.2.9-1.fc41.x86_64.rpm fe1aaf60fa0882b36d6139d6a1fe9ba4ebf4a1291f73cc07e85109f9321937ff \
    $Y/r4.3/current/host/fc41/rpm
get kernel-latest-devel-6.18.4-1.qubes.2.fc41.x86_64.rpm a4f0dcfb9317a2ef3539e1991bb54691e1b437d39ba7352bc3e53113b850e180 \
    $Y/r4.3/unstable/host/fc41/rpm
get qubes-rpm-oxide-0.2.9-1.1.fc41.x86_64.rpm 3e27c54f88cb51a0ac8a7176a59cd8f1beadfc5bf5882b59cab1e2a1b1ed667a \
    $Y/r4.3/current-testing/host/fc41/rpm $Y/r4.4/current-testing/host/fc41/rpm $Y/r4.4/current/host/fc41/rpm \
    $Y/r4.4/current-testing/host/fc42/rpm $Y/r4.4/current-testing/host/fc43/rpm $Y/rdevel/current-testing/host/fc41/rpm
echo "--- qubes-release in r4.3/current:"
curl -fsSL $Y/r4.3/current/host/fc41/rpm/ | grep -oE 'qubes-release-[0-9][^"<]*\.noarch\.rpm' | sort -uV | tail -n 3
rel=$(curl -fsSL $Y/r4.3/current/host/fc41/rpm/ | grep -oE 'qubes-release-4\.3[^"<]*\.noarch\.rpm' | grep -v notes | sort -uV | tail -n 1)
echo "using $rel"
curl -fsSL -o "orig-$rel" "$Y/r4.3/current/host/fc41/rpm/$rel" && sha256sum "orig-$rel"
podman run --rm --network=none -v "$PWD":/p:Z registry.fedoraproject.org/fedora:41 bash -c "
    rpm -q rpm-sign gnupg2 >/dev/null 2>&1 || true" >/dev/null 2>&1
podman run --rm -v "$PWD":/p:Z -e REL="$rel" registry.fedoraproject.org/fedora:41 bash -c '
    set -e
    dnf -q install -y rpm-sign gnupg2 >/dev/null 2>&1
    export GNUPGHOME=$(mktemp -d)
    gpg --batch --quiet --passphrase "" --quick-gen-key \
        "Test key standing in for the Qubes OS 4.4 release key (lab only) <lab-test@invalid>" rsa3072 sign never
    gpg --armor --export > /p/RPM-GPG-KEY-qubes-4.4-primary
    mkdir -p /p/r44 && cp "/p/orig-$REL" "/p/r44/$REL"
    rpmsign --resign --define "_gpg_name lab-test@invalid" --define "_gpg_path $GNUPGHOME" "/p/r44/$REL" >/dev/null
    rpm -q rpm-sign
    gpg --list-keys --keyid-format long | sed "s/^/  key: /"
    echo "  signature of r44/$REL: $(rpm -qp --qf "%{SIGPGP:pgpsig}%{RSAHEADER:pgpsig}\n" "/p/r44/$REL" 2>/dev/null | head -1)"
    echo "  original:            $(rpm -qp --qf "%{SIGPGP:pgpsig}%{RSAHEADER:pgpsig}\n" "/p/orig-$REL" 2>/dev/null | head -1)"
' 2>&1
ls -la . r44
sha256sum *.rpm r44/*.rpm RPM-GPG-KEY-qubes-4.4-primary
