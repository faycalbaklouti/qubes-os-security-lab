#!/bin/bash
# Judge probe: does --trusted-key trust persist across later backend requests?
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
trust_of() { srv --status-fd 1 --verify < $T/signed.asc 2>$T/err | grep -o "TRUST_[A-Z]*" | tr "\n" " "; grep -c "clearing\|checking the trustdb" $T/err | sed "s/^/ (trustdb-check lines: /;s/$/)/"; }
echo "0 before:            $(trust_of)"
srv --trusted-key $FPR -k >/dev/null 2>$T/tk.err; grep -i "trust" $T/tk.err
echo "ownertrust export after --trusted-key:"; g $B --export-ownertrust | grep -v "^#"
for i in 1 2 3; do echo "$i later --verify:    $(trust_of)"; done
echo "later -k (list):"; srv -k --with-colons 2>&1 | grep -E "^(pub|uid)" | cut -d: -f1,2,10 
echo "after list --verify: $(trust_of)"
echo "encrypt to third w/o always-trust:"; echo x | srv --no-default-recipient -a -e -r $FPR 2>&1 | head -3 | cut -c1-80
echo "--- import another key into backend (makes trustdb stale), then verify"
Q=$T/q; mkdir -m700 $Q; g $Q --pinentry-mode loopback --passphrase "" --quick-gen-key "Q <q@example.org>" ed25519 sign never; g $Q --export | g $B --import
echo "after import --verify: $(trust_of)"; cat $T/err | head -5
echo "--- explicit --check-trustdb by owner"; g $B --check-trustdb; echo "after check-trustdb:  $(trust_of)"
gpgconf --homedir $B --kill all; gpgconf --homedir $P --kill all; gpgconf --homedir $Q --kill all
