#!/bin/bash
# Judge probe 2: what removes the trust that --trusted-key stored?
export LC_ALL=C
gpg --version | head -1
T=$(mktemp -d); B=$T/backend; P=$T/third; mkdir -m700 $B $P
g() { gpg --homedir "$1" --batch --no-tty "${@:2}" 2>/dev/null; }
g $B --pinentry-mode loopback --passphrase "" --quick-gen-key "Backend <b@example.org>" ed25519 sign never
g $P --pinentry-mode loopback --passphrase "" --quick-gen-key "Third <t@example.org>" ed25519 sign never
FPR=$(g $P --with-colons --list-keys | awk -F: "/^fpr:/{print \$10; exit}")
g $P --export | g $B --import
echo message | g $P --clearsign > $T/signed.asc
g $B --check-trustdb
srv() { GNUPGHOME=$B gpg --no-tty --disable-dirmngr --photo-viewer=/bin/true --batch --exit-on-status-write-error "$@"; }
trust_of() { srv --status-fd 1 --verify < $T/signed.asc 2>/dev/null | grep -o "TRUST_[A-Z]*" | head -1; }
poison() { srv --trusted-key $FPR -k >/dev/null 2>&1; }
echo "before:                          $(trust_of)"
poison; echo "after --trusted-key -k:          $(trust_of)"
g $B --update-trustdb; echo "after --update-trustdb (batch):  $(trust_of)"
g $B --export-ownertrust > $T/ot.txt; g $B --import-ownertrust $T/ot.txt; g $B --check-trustdb
echo "after export/import-ownertrust:  $(trust_of)"
echo "$FPR:2:" | g $B --import-ownertrust; g $B --check-trustdb
echo "after import-ownertrust FPR:2:   $(trust_of)"
poison; echo "poisoned again:                  $(trust_of)"
rm -f $B/trustdb.gpg; g $B --import-ownertrust $T/ot.txt; g $B --check-trustdb
echo "after rm trustdb + import ot:    $(trust_of)"
echo "--- does --trusted-key with --verify (no -k) also store it?"
srv --trusted-key $FPR --status-fd 1 --verify < $T/signed.asc 2>/dev/null | grep -o "TRUST_[A-Z]*" | head -1
echo "later plain --verify:            $(trust_of)"
for h in $B $P; do gpgconf --homedir $h --kill all; done
