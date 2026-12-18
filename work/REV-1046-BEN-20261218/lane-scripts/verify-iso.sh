#!/bin/bash
# Verify the stock R4.3.2 ISO with the Qubes master and release 4.3 keys kept next to it (read only).
set -eu
I=/srv/e2e/EXP-U72/iso
G=$(mktemp -d /srv/e2e/REV-1046-BEN-20261218/gnupg.XXXXXX)
gpg -q --homedir "$G" --import "$I/qubes-master-signing-key.asc" "$I/qubes-release-4.3-signing-key.asc" 2>/dev/null
gpg --homedir "$G" --fingerprint --with-colons 2>/dev/null | awk -F: '/^fpr/{print "fpr", $10}'
gpg --homedir "$G" --check-sigs 2>/dev/null | grep -E '^(pub|uid|sig)' | head -12
gpg --homedir "$G" --status-fd 1 --verify "$I/Qubes-R4.3.2-x86_64.iso.asc" "$I/Qubes-R4.3.2-x86_64.iso" 2>/dev/null | grep -E 'GOODSIG|VALIDSIG|BADSIG|ERRSIG'
rm -rf "$G"
