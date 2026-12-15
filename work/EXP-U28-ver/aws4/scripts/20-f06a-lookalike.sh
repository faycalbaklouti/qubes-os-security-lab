#!/bin/bash
# EXP-U28-ver finding 06 (part a): verifying-signatures.rst followed step by step; a look-alike release key with the same user ID.
# Plain GNU/Linux host (not Qubes), real gpg, keys fetched with the page's own commands. No ISO needed for this part.
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver/sig; mkdir -p $W/evil; cd $W
hdr() { echo; echo "######## $*"; }
command -v gpg2 >/dev/null || gpg2() { gpg "$@"; }
echo "== F06a host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
. /etc/os-release; echo "$PRETTY_NAME"; gpg --version | head -2; command -v gpg2 || echo "(no gpg2 binary on this host: gpg2 below is a shell function calling gpg, which is GnuPG 2)"
QMSK=427F11FD0FAA4B080123F01CDDFA1A3E36879494
page_qmsk() { # the page's QMSK section in the current GNUPGHOME
  echo "--- $ gpg2 --fetch-keys https://keys.qubes-os.org/keys/qubes-master-signing-key.asc"
  gpg2 --fetch-keys https://keys.qubes-os.org/keys/qubes-master-signing-key.asc 2>&1
  echo "--- $ gpg2 --fingerprint 0x$QMSK   (compare with the fingerprint printed on the page: 427F 11FD 0FAA 4B08 0123  F01C DDFA 1A3E 3687 9494)"
  gpg2 --fingerprint 0x$QMSK 2>&1 | sed -n 1,4p
  echo "--- $ gpg2 --edit-key 0x$QMSK  ; fpr ; trust ; 5 ; y ; q   (answers fed on --command-fd)"
  printf 'fpr\ntrust\n5\ny\nq\n' | gpg2 --no-tty --command-fd 0 --edit-key 0x$QMSK 2>&1 | grep -E "fingerprint|trust:|ultimate" | head -6
  echo "--- $ gpg2 -k \"Qubes Master Signing Key\""
  gpg2 -k "Qubes Master Signing Key" 2>&1 | grep -E "^(pub|uid| )"
}
page_rsk_checks() {
  echo "--- $ gpg2 --check-signatures \"Qubes OS Release 4.3 Signing Key\""
  gpg2 --check-signatures "Qubes OS Release 4.3 Signing Key" 2>&1; echo "[exit $?]"
  echo "--- $ gpg2 -k \"Qubes OS Release 4.3 Signing Key\""
  gpg2 -k "Qubes OS Release 4.3 Signing Key" 2>&1 | grep -v "^gpg: "; echo "[exit \${PIPESTATUS[0]}]"
}
verify() { # dir
  echo "--- $ cd $1 ; gpg2 -v --verify Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso"
  ( cd $1 && gpg2 -v --verify Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso > $W/last-verify.txt 2>&1; echo "[gpg exit $?]" >> $W/last-verify.txt ); cat $W/last-verify.txt
  echo "    page's criterion today  (a line: Good signature from \"Qubes OS Release 4.3 Signing Key\"): $(grep -c 'Good signature from "Qubes OS Release 4.3 Signing Key"' $W/last-verify.txt) line(s)"
  echo "    patched page's criterion (that line ending with [full] or [ultimate]):                    $(grep -c -E 'Good signature from "Qubes OS Release 4.3 Signing Key" \[(full|ultimate)\]' $W/last-verify.txt) line(s)"
}

hdr "0. the genuine release key file as published (kept for the combined file below)"
curl -fsS -o rsk-4.3.asc https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc; ls -la rsk-4.3.asc; sha256sum rsk-4.3.asc

hdr "1. the other party: a fresh key with the same user ID, a file named like the ISO, its detached signature"
export GNUPGHOME=$W/gnupg-other; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
gpg --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "Qubes OS Release 4.3 Signing Key" rsa4096 sign never 2>&1 | grep -v "^gpg: directory\|trustdb\|revocation"
LFPR=$(gpg --with-colons -k "Qubes OS Release 4.3 Signing Key" | awk -F: '/^fpr/{print $10; exit}'); echo "look-alike key fingerprint: $LFPR"
gpg --armor --export $LFPR > lookalike.asc
head -c 1048576 /dev/zero > evil/Qubes-R4.3.2-x86_64.iso; echo "this file is not the Qubes OS ISO" >> evil/Qubes-R4.3.2-x86_64.iso
rm -f evil/Qubes-R4.3.2-x86_64.iso.asc; gpg --batch --pinentry-mode loopback --passphrase '' --armor --detach-sign -o evil/Qubes-R4.3.2-x86_64.iso.asc evil/Qubes-R4.3.2-x86_64.iso; ls -la evil/
cat rsk-4.3.asc lookalike.asc > evil/qubes-release-4.3-signing-key.asc
echo "combined key file evil/qubes-release-4.3-signing-key.asc = published release key + look-alike key: $(grep -c 'BEGIN PGP PUBLIC KEY BLOCK' evil/qubes-release-4.3-signing-key.asc) key blocks"
gpgconf --kill all

hdr "S1. reader follows every step; the release key file they import (page: 'Download it as a file ... import it with GPG') holds both keys"
export GNUPGHOME=$W/gnupg-s1; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
page_qmsk
echo "--- $ gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import ./qubes-release-4.3-signing-key.asc"
gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import evil/qubes-release-4.3-signing-key.asc 2>&1
page_rsk_checks
verify evil
gpgconf --kill all

hdr "S2. reader's keyring has the QMSK (ultimate) and only the look-alike key as 'release key'"
export GNUPGHOME=$W/gnupg-s2; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
page_qmsk > /dev/null 2>&1; gpg2 -k "Qubes Master Signing Key" 2>&1 | grep uid
echo "--- $ gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import ./qubes-release-4.3-signing-key.asc   (look-alike key only)"
gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import lookalike.asc 2>&1
page_rsk_checks
verify evil
gpgconf --kill all
echo "[[F06a-END $(date -u +%FT%TZ)]]"
