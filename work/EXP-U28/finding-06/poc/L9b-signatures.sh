#!/bin/bash
set -u
W=/srv/qubes-lab/runs/EXP-U28/sig; cd $W; export GNUPGHOME=$W/gnupg
echo "== L9b verifying-signatures.rst trust step + ISO, host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
echo "######## page: gpg2 --edit-key 0x427F... ; trust ; 5 ; y ; q   (answers on --command-fd, --no-tty)"
printf 'trust\n5\ny\nquit\n' | gpg --no-tty --command-fd 0 --edit-key 0x427F11FD0FAA4B080123F01CDDFA1A3E36879494 2>&1 | tail -3
gpg --check-trustdb >/dev/null 2>&1
echo "-- page sanity checks:"; gpg -k "Qubes Master Signing Key" 2>&1 | grep uid; gpg -k "Qubes OS Release 4.3 Signing Key" 2>&1 | grep uid
echo; echo "######## page ISO command, genuine release key (look-alike key also in the keyring)"
gpg -v --verify Qubes-R4.3.2-x86_64.iso.asc Qubes-R4.3.2-x86_64.iso 2>&1 | grep -E 'Good|BAD|WARNING|using RSA'; echo "[gpg exit ${PIPESTATUS[0]}]"
echo; echo "######## same command, file signed by the look-alike key with the same user ID"
gpg -v --verify fake.iso.asc fake.iso 2>&1 | grep -E 'Good|BAD|WARNING|indication|using RSA'; echo "[gpg exit ${PIPESTATUS[0]}]"
echo "[[SCRIPT-END L9b]]"
