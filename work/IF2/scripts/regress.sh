#!/bin/bash
# regression checks with both fixes installed in the template (e2e-if2-f44 -> e2e-if2-src/dst)
L=/srv/e2e/if2/logs/regression.log; D0=/srv/e2e/if2/d0
{
echo "## $(date -u +%FT%TZ) regression run host=$(hostname) host_boot_id=$(cat /proc/sys/kernel/random/boot_id)"
timeout 900 $D0 'set -o pipefail; echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
P=/etc/qubes/policy.d/30-if2-test.policy
printf "qubes.Filecopy * e2e-if2-src @default allow target=e2e-if2-dst\n" > $P; echo "--- test policy $P:"; cat $P
for vm in e2e-if2-src e2e-if2-dst; do qvm-run -p -u root $vm "echo \"\$(hostname) boot_id \$(cat /proc/sys/kernel/random/boot_id)\"; rpm -q qubes-core-agent qubes-utils-libs; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome /usr/lib64/libqubes-rpc-filecopy.so.2"; done
qvm-run -p -u user e2e-if2-dst "rm -rf ~/QubesIncoming"
echo; echo "=== R2 move a regular file with qvm-actions.sh move (Thunar Move to other qube command)"
qvm-run -p -u user e2e-if2-src "cd ~; printf \"move me\n\" > moveme.txt; sha256sum moveme.txt; /usr/lib/qubes/qvm-actions.sh move /home/user/moveme.txt; echo \"exit status: \$?\"; ls moveme.txt 2>&1"
qvm-run -p -u user e2e-if2-dst "sha256sum ~/QubesIncoming/e2e-if2-src/moveme.txt"
echo; echo "=== R3 file name that is not safe for display (exit status 2 path, qubes.Filecopy+allow-all-names)"
qvm-run -p -u user e2e-if2-src "cd ~; printf \"x\n\" > \"\$(printf \"tab\\tname.txt\")\"; /usr/lib/qubes/qubes-fs-tree-check --allow-symlinks --allow-directories --machine -- ~/tab*name.txt; echo \"fs-tree-check exit status: \$?\"; /usr/lib/qubes/qvm-actions.sh copy ~/tab*name.txt; echo \"copy exit status: \$?\"; pgrep -a zenity || echo \"no zenity process\""
journalctl --since "-2min" --no-pager -o cat | grep -E "qubes.Filecopy\+allow-all-names" | tail -2
qvm-run -p -u user e2e-if2-dst "ls -b ~/QubesIncoming/e2e-if2-src/"
echo; echo "=== R4 directory with a relative symlink inside it"
qvm-run -p -u user e2e-if2-src "cd ~; rm -rf dirx; mkdir -p dirx/sub; printf \"data\n\" > dirx/sub/f.txt; ln -s sub/f.txt dirx/link; /usr/lib/qubes/qvm-actions.sh copy /home/user/dirx; echo \"exit status: \$?\""
qvm-run -p -u user e2e-if2-dst "cd ~/QubesIncoming/e2e-if2-src/dirx && find . -printf \"%y %p %l\n\" | sort && cat link"
echo; echo "=== R5 dom0 to VM copy with a relative in-tree symlink (receiver library path that succeeds)"
sudo -u user bash -c "T=/tmp/if2-r5; rm -rf \$T; mkdir -p \$T/user/.local/share/applications \$T/user/Desktop; printf \"[Desktop Entry]\nName=Terminal\n\" > \$T/user/.local/share/applications/t.desktop; ln -s ../.local/share/applications/t.desktop \$T/user/Desktop/Terminal.desktop; cd \$T; script -qec \"qvm-copy-to-vm e2e-if2-dst user\" /dev/null | tr -d \"\r\"; echo \"exit status: \${PIPESTATUS[0]}\""
qvm-run -p -u user e2e-if2-dst "cd ~/QubesIncoming/dom0/user && find . -printf \"%y %p %l\n\" | sort && cat Desktop/Terminal.desktop"
rm -f $P; echo; echo "test policy removed: $(ls $P 2>&1)"'
} 2>&1 | tee -a $L
