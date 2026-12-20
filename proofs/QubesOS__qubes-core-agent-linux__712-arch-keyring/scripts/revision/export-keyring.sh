#!/bin/bash
set -u
C=arch-keyring-export
D=/root/e2e/run
echo "== keyring export from a clone of arch-published on $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
qvm-check $C >/dev/null 2>&1 || timeout 900 qvm-clone -q arch-published $C; echo "clone rc=$?"
timeout 300 qvm-start $C; echo "start rc=$?"
timeout 600 qvm-run -p -u root $C 'd=$(mktemp -d); mkdir -p $d/tpl/pacman.d; mount --bind /etc/pacman.d/gnupg /mnt && cp -a /mnt $d/tpl/pacman.d/gnupg; umount /mnt; cp -a /usr/share/pacman/keyrings $d/tpl/keyrings; tar -C $d -cf - tpl; rm -rf $d' > $D/tpl.tar; echo "export rc=$? bytes=$(stat -c %s $D/tpl.tar)"
tar -tf $D/tpl.tar | grep -E 'private-keys|keyrings/' | head
timeout 300 qvm-shutdown --wait $C; echo "shutdown rc=$?"
timeout 300 qvm-remove -f $C; echo "remove rc=$?"
qvm-check $C 2>&1
echo "== done $(date -u +%FT%TZ)"
