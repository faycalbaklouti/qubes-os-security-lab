#!/bin/bash
# EXP-U28 L9: project-security/verifying-signatures.rst run as written on a plain GNU/Linux host (aws4, Ubuntu, GnuPG 2.4.4)
set -u
W=/srv/qubes-lab/runs/EXP-U28/sig; rm -rf $W; mkdir -p $W; cd $W
export GNUPGHOME=$W/gnupg; mkdir -m 700 $GNUPGHOME
echo "== L9 verifying-signatures.rst host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; gpg --version | head -2
ISO=/srv/qubes-lab/runs/EXP-U25-ver/iso/Qubes-R4.3.2-x86_64.iso
cp /srv/qubes-lab/runs/EXP-U25-ver/iso/Qubes-R4.3.2-x86_64.iso.asc . ; curl -sS -o Qubes-R4.3.2-x86_64.iso.asc.fresh https://ftp.qubes-os.org/iso/Qubes-R4.3.2-x86_64.iso.asc && cmp Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso.asc.fresh && echo "signature file matches a fresh download from ftp.qubes-os.org"
ln -s $ISO Qubes-R4.3.2-x86_64.iso
echo; echo "######## QMSK: page method 'gpg2 --fetch-keys https://keys.qubes-os.org/keys/qubes-master-signing-key.asc' (gpg here)"
gpg --fetch-keys https://keys.qubes-os.org/keys/qubes-master-signing-key.asc 2>&1
gpg --fingerprint "Qubes Master Signing Key" 2>&1
echo "page fingerprint: 427F 11FD 0FAA 4B08 0123  F01C DDFA 1A3E 3687 9494"
echo; echo "######## page: gpg2 --edit-key 0x427F... ; trust ; 5 ; y ; q  (fed on --command-fd)"
printf 'trust\n5\ny\nquit\n' | gpg --command-fd 0 --status-fd 2 --edit-key 0x427F11FD0FAA4B080123F01CDDFA1A3E36879494 2>&1 | grep -v -E '^\[GNUPG:\] (GET_|GOT_IT|KEY_CONSIDERED)' | tail -8
gpg -k "Qubes Master Signing Key" 2>&1
echo; echo "######## RSK: page method --fetch-keys qubes-release-4.3-signing-key.asc"
gpg --keyserver-options no-self-sigs-only,no-import-clean --fetch-keys https://keys.qubes-os.org/keys/qubes-release-4.3-signing-key.asc 2>&1
gpg --check-signatures "Qubes OS Release 4.3 Signing Key" 2>&1
gpg -k "Qubes OS Release 4.3 Signing Key" 2>&1
echo; echo "######## ISO: page command 'gpg2 -v --verify Qubes-RX-x86_64.iso.asc Qubes-RX-x86_64.iso'"
time gpg -v --verify Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso 2>&1; echo "[gpg exit $?]"
echo; echo "######## re-verify section: 'USB drive' = a larger device image holding the ISO followed by other data"
SIZE=$(stat -L -c %s Qubes-R4.3.2-x86_64.iso); echo "stat -c %s -> $SIZE"
cp --reflink=auto $ISO drive.img 2>/dev/null || cp $ISO drive.img; head -c 4194304 /dev/urandom >> drive.img; ls -l drive.img
dd if=drive.img bs=1M count=$SIZE iflag=count_bytes 2>&1 >/dev/null | tail -1
dd if=drive.img bs=1M count=$SIZE iflag=count_bytes 2>/dev/null | gpg -v --verify Qubes-R4.3.2-x86_64.iso.asc - 2>&1; echo "[gpg exit $?]"
echo "-- one byte of the image changed (offset 1 GiB):"
printf '\x00' | dd of=drive.img bs=1 seek=1073741824 conv=notrunc 2>/dev/null
dd if=drive.img bs=1M count=$SIZE iflag=count_bytes 2>/dev/null | gpg -v --verify Qubes-R4.3.2-x86_64.iso.asc - 2>&1; echo "[gpg exit $?]"
rm -f drive.img
echo; echo "######## look-alike key: someone else's key with the same user ID signs a file"
export GNUPGHOME=$W/attacker; mkdir -m 700 $GNUPGHOME
gpg --batch --passphrase '' --quick-gen-key "Qubes OS Release 4.3 Signing Key" rsa3072 sign never 2>&1 | tail -1
head -c 1000000 /dev/urandom > fake.iso; gpg --batch -q --detach-sign --armor -o fake.iso.asc fake.iso; gpg --armor --export "Qubes OS Release 4.3 Signing Key" > lookalike.asc
export GNUPGHOME=$W/gnupg
gpg --import lookalike.asc 2>&1
echo "-- the page's ISO command on the look-alike signature, with the page's keyring:"
gpg -v --verify fake.iso.asc fake.iso 2>&1; echo "[gpg exit $?]"
echo "[[SCRIPT-END L9-signatures]]"
