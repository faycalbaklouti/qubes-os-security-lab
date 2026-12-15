#!/bin/bash
# Judge probe 3: do the tracker self-check and clean-up (WORKAROUNDS.md) work on this GnuPG?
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
selfcheck() { GNUPGHOME=$B gpg --with-colons --list-keys 2>/dev/null | awk -F: "\$1==\"pub\" && \$2==\"u\" && \$9!=\"u\" {print \"SUSPICIOUS: key \" \$5}"; }
pubs() { GNUPGHOME=$B gpg --with-colons --list-keys 2>/dev/null | awk -F: "\$1==\"pub\"{print \"   pub validity=\" \$2 \" ownertrust=\" \$9 \" key=\" \$5}"; }
echo "third key: ${FPR: -16}"
echo "before: $(trust_of); self-check: [$(selfcheck)]"; pubs
srv --trusted-key $FPR -k >/dev/null 2>&1
echo "poisoned: $(trust_of); self-check: [$(selfcheck)]"; pubs
echo "--- tracker clean-up: gpg --batch --update-trustdb"
GNUPGHOME=$B gpg --batch --update-trustdb; echo "rc=$?"
echo "after clean-up: $(trust_of); self-check: [$(selfcheck)]"; pubs
echo "--- alternative: reset ownertrust of that key"
echo "$FPR:2:" | GNUPGHOME=$B gpg --batch --import-ownertrust; GNUPGHOME=$B gpg --batch --check-trustdb 2>&1 | tail -1
echo "after reset: $(trust_of); self-check: [$(selfcheck)]"; pubs
for h in $B $P; do gpgconf --homedir $h --kill all; done
