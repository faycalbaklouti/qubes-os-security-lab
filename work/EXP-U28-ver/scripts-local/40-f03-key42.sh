#!/bin/bash
# EXP-U28-ver finding 03 (lab setup): get the Qubes OS 4.2 release key, authenticate it against the QMSK, put it where qvm-template --releasever=4.2 looks for it
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver/sig; cd $W
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
export GNUPGHOME=$W/gnupg-g
gpg --keyserver-options no-self-sigs-only,no-import-clean --fetch-keys https://keys.qubes-os.org/keys/qubes-release-4.2-signing-key.asc 2>&1 | grep -v "marginals\|depth"
gpg --check-signatures "Qubes OS Release 4.2 Signing Key" 2>&1
curl -fsS -o rsk-4.2.asc https://keys.qubes-os.org/keys/qubes-release-4.2-signing-key.asc
echo "fingerprint of the key in the downloaded file: $(gpg --show-keys --with-colons rsk-4.2.asc | awk -F: '/^fpr/{print $10; exit}')"
echo "fingerprint of the key authenticated above:    $(gpg --with-colons -k 'Qubes OS Release 4.2 Signing Key' | awk -F: '/^fpr/{print $10; exit}')"
gpgconf --kill all
ssh -F /srv/e2e/u28v/vm/mux/ssh_config dom0 'cat > /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.2-primary && chmod 644 /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.2-primary && ls -la /etc/qubes/repo-templates/keys/ && sha256sum /etc/qubes/repo-templates/keys/RPM-GPG-KEY-qubes-4.2-primary' < rsk-4.2.asc
sha256sum rsk-4.2.asc
