#!/bin/bash
# EXP-U28-ver finding 06: project-security/verifying-signatures.rst followed step by step (qubes-doc main 43dfee9c).
# Plain GNU/Linux host (not Qubes), real gpg, real Qubes-R4.3.2-x86_64.iso + .asc, keys fetched with the page's own commands.
set -u
W=/srv/qubes-lab/runs/EXP-U28-ver/sig; mkdir -p $W/evil; cd $W
hdr() { echo; echo "######## $*"; }
command -v gpg2 >/dev/null || gpg2() { gpg "$@"; }
echo "== F06 host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
. /etc/os-release; echo "$PRETTY_NAME"; gpg2 --version | head -2
ls -la Qubes-R4.3.2-x86_64.iso Qubes-R4.3.2-x86_64.iso.asc
QMSK=427F11FD0FAA4B080123F01CDDFA1A3E36879494
page_qmsk_import() {
  echo "--- $ gpg2 --fetch-keys https://keys.qubes-os.org/keys/qubes-master-signing-key.asc"
  gpg2 --fetch-keys https://keys.qubes-os.org/keys/qubes-master-signing-key.asc 2>&1 | grep -v "keybox\|trustdb created"
  echo "--- $ gpg2 --fingerprint 0x$QMSK      (page: 427F 11FD 0FAA 4B08 0123  F01C DDFA 1A3E 3687 9494)"
  gpg2 --fingerprint 0x$QMSK 2>/dev/null | sed -n 1,3p
}
page_qmsk_trust() {
  echo "--- $ gpg2 --edit-key 0x$QMSK ; fpr ; trust ; 5 ; y ; q      (the page's dialogue, answers fed on --command-fd)"
  printf 'fpr\ntrust\n5\ny\nq\n' | gpg2 --no-tty --command-fd 0 --edit-key 0x$QMSK > /dev/null 2>&1; echo "[exit $?]"
  echo "--- $ gpg2 -k \"Qubes Master Signing Key\""
  gpg2 -k "Qubes Master Signing Key" 2>/dev/null | grep -E "^(pub|uid| )"
}
page_rsk_checks() {
  echo "--- $ gpg2 --check-signatures \"Qubes OS Release 4.3 Signing Key\""
  gpg2 --check-signatures "Qubes OS Release 4.3 Signing Key" 2>&1; echo "[exit $?]"
  echo "--- $ gpg2 -k \"Qubes OS Release 4.3 Signing Key\""
  gpg2 -k "Qubes OS Release 4.3 Signing Key" 2>/dev/null; echo "[exit $?]"
}
verify() { # dir label
  echo "--- $ gpg2 -v --verify Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso      ($2)"
  ( cd $1 && gpg2 -v --verify Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso > $W/last-verify.txt 2>&1; echo "[gpg exit $?]" >> $W/last-verify.txt ); cat $W/last-verify.txt
  echo "    page today: 'What matters is the line that says Good signature from \"Qubes OS Release X Signing Key\"'  -> $(grep -c 'Good signature from "Qubes OS Release 4.3 Signing Key"' $W/last-verify.txt) such line(s)"
  echo "    patched page: that line must end with [full] (or [ultimate])                                       -> $(grep -c -E 'Good signature from "Qubes OS Release 4.3 Signing Key" \[(full|ultimate)\]' $W/last-verify.txt) such line(s)"
}

hdr "0. files"
curl -fsS -o rsk-4.3.asc https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc; sha256sum rsk-4.3.asc Qubes-R4.3.2-x86_64.iso.asc
export GNUPGHOME=$W/gnupg-other; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
gpg2 --batch --pinentry-mode loopback --passphrase '' --quick-generate-key "Qubes OS Release 4.3 Signing Key" rsa4096 sign never > /dev/null 2>&1
LFPR=$(gpg2 --with-colons -k "Qubes OS Release 4.3 Signing Key" | awk -F: '/^fpr/{print $10; exit}'); echo "second party: fresh key with user ID \"Qubes OS Release 4.3 Signing Key\", fingerprint $LFPR"
gpg2 --armor --export $LFPR > lookalike.asc
head -c 1048576 /dev/zero > evil/Qubes-R4.3.2-x86_64.iso; echo "this file is not the Qubes OS ISO" >> evil/Qubes-R4.3.2-x86_64.iso
rm -f evil/Qubes-R4.3.2-x86_64.iso.asc; gpg2 --batch --pinentry-mode loopback --passphrase '' --armor --detach-sign -o evil/Qubes-R4.3.2-x86_64.iso.asc evil/Qubes-R4.3.2-x86_64.iso
cat rsk-4.3.asc lookalike.asc > evil/qubes-release-4.3-signing-key.asc
echo "evil/: a 1 MiB file named Qubes-R4.3.2-x86_64.iso, its detached signature by that key, and a key file with $(grep -c 'BEGIN PGP PUBLIC KEY BLOCK' evil/qubes-release-4.3-signing-key.asc) key blocks (published release key + the fresh key)"
gpgconf --kill all

hdr "G. page followed with the published files: QMSK, trust, release key, ISO"
export GNUPGHOME=$W/gnupg-g; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
page_qmsk_import; page_qmsk_trust
echo "--- $ gpg2 --keyserver-options no-self-sigs-only,no-import-clean --fetch-keys https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc"
gpg2 --keyserver-options no-self-sigs-only,no-import-clean --fetch-keys https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc 2>&1 | grep -v "marginals\|depth"
page_rsk_checks
verify . "published ISO"
gpgconf --kill all

hdr "S0. same published files, but the reader skipped the trust step"
export GNUPGHOME=$W/gnupg-s0; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
page_qmsk_import > /dev/null 2>&1
gpg2 --keyserver-options no-self-sigs-only,no-import-clean --fetch-keys https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc > /dev/null 2>&1
gpg2 -k 2>/dev/null | grep uid
verify . "published ISO, release key not authenticated"
gpgconf --kill all

hdr "S1. page followed; the release key file the reader imports ('Download it as a file ... import it with GPG') holds both keys"
export GNUPGHOME=$W/gnupg-s1; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
page_qmsk_import > /dev/null 2>&1; page_qmsk_trust
echo "--- $ gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import ./qubes-release-4.3-signing-key.asc"
gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import evil/qubes-release-4.3-signing-key.asc 2>&1 | grep -v "marginals\|depth"
page_rsk_checks
verify evil "file signed by the fresh key"
verify . "published ISO, same keyring"
gpgconf --kill all

hdr "S2. keyring has the QMSK (ultimate) and only the fresh key as 'release key'"
export GNUPGHOME=$W/gnupg-s2; rm -rf $GNUPGHOME; mkdir -m 700 $GNUPGHOME
page_qmsk_import > /dev/null 2>&1; page_qmsk_trust > /dev/null 2>&1
gpg2 --keyserver-options no-self-sigs-only,no-import-clean --import lookalike.asc 2>&1 | grep -v "marginals\|depth"
page_rsk_checks
verify evil "file signed by the fresh key"
gpgconf --kill all
echo "[[F06-END $(date -u +%FT%TZ)]]"
