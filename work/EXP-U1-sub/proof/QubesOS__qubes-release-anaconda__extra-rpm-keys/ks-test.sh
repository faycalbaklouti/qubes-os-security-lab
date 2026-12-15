#!/bin/bash
# Run the %post body of 50-qubes.ks (stock and patched) in a Fedora 41 container that has qubes-release installed,
# the way Anaconda runs it in the installed system's root. Prints the keys each version imports.
set -uo pipefail
B=/srv/qubes-lab/runs/completion-20261212/EXP-U1-sub/build
cd "$B"
curl -fsSO https://yum.qubes-os.org/r4.3/current/host/fc41/rpm/qubes-release-4.3-6.fc41.noarch.rpm
cat > ks-inner.sh <<'EOF'
body() { sed -n '/^%post/,/^%end/p' "$1" | sed '1d;$d'; }
git -C /w/chk-qubes-anaconda-release4.3 show HEAD:50-qubes.ks > /tmp/stock.ks
cp /tmp/stock.ks /tmp/patched.ks && (cd /tmp && patch -s patched.ks < /w/anaconda.patch)
for rel in "/w/qubes-release-4.3-6.fc41.noarch.rpm:release4.3 (stock qubes-release-4.3-6, as on the R4.3.2 ISO)" \
           "/w/out/main/qubes-release-4.4-6.1.fc41.noarch.rpm:main (devel: os-release from main, plus every RPM-GPG-KEY file in main)"; do
    rpm -e --nodeps qubes-release >/dev/null 2>&1; rm -rf /etc/pki/rpm-gpg/*
    rpm -i --nodeps --replacefiles --force "${rel%%:*}" >/dev/null 2>&1
    case "$rel" in *main*) cp /w/src-main/RPM-GPG-KEY-* /etc/pki/rpm-gpg/ ;; esac  # every key file in main's tree, as stock main ships them
    echo "######## qubes-release: ${rel#*:}"
    grep VERSION_ID /etc/os-release; ls /etc/pki/rpm-gpg | sed 's/^/  file: /'
    for ks in stock patched; do
        rpm -qa gpg-pubkey | xargs -r rpm -e >/dev/null 2>&1
        echo "--- $ks 50-qubes.ks:"; body /tmp/$ks.ks | sed 's/^/  | /'
        body /tmp/$ks.ks | sh
        echo "  exit: $?"
        rpm -qa gpg-pubkey --qf '  imported: %{VERSION}  %{SUMMARY}\n' | sort
    done
done
EOF
podman run --rm -v "$B:/w:Z" registry.fedoraproject.org/fedora:41 bash -c 'dnf -y -q install git-core patch >/dev/null 2>&1; git config --global --add safe.directory "*"; bash /w/ks-inner.sh'
