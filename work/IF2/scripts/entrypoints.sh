L=/srv/e2e/if2/logs/10621-entrypoints.log; D0=/srv/e2e/if2/d0
{
echo "## $(date -u +%FT%TZ) .kde entry point on Fedora without kdialog installed (falls back to zenity)"
timeout 120 $D0 'qvm-run -p -u user e2e-if2-src "rpm -q kdialog; cd ~; (sleep 5; pgrep -a zenity; pkill -x zenity) & /usr/lib/qubes/qvm-copy-to-vm.kde /home/user/foo 2>/tmp/kde-stderr.txt; echo \"exit status: \$?\"; grep -v GDK_DEBUG /tmp/kde-stderr.txt"'
echo "## $(date -u +%FT%TZ) Debian 13: throwaway qube on debian-13-xfce, patched script copied over the packaged one in its root (not persistent)"
timeout 600 $D0 'qvm-check -q e2e-if2-deb || qvm-create -t debian-13-xfce -l green e2e-if2-deb --prop netvm= --prop memory=500 --prop maxmem=900; qvm-start e2e-if2-deb 2>&1 | tail -1;
qvm-run -p -u root e2e-if2-deb "cat /proc/sys/kernel/random/boot_id; cat /etc/debian_version; dpkg-query -W qubes-core-agent qubes-core-agent-thunar zenity libqubes-rpc-filecopy2 2>&1; sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome"'
} 2>&1 | tee -a $L
cd /srv/e2e/if2/src/qubes-core-agent-linux && git show fix-filecopy-gui-tree-check-error:qubes-rpc/qvm-copy-to-vm.gnome > /srv/e2e/if2/patched-qvm-copy-to-vm.gnome && sha256sum /srv/e2e/if2/patched-qvm-copy-to-vm.gnome | tee -a $L
cat /srv/e2e/if2/patched-qvm-copy-to-vm.gnome | timeout 120 $D0 'qvm-run -p -u root e2e-if2-deb "cat > /usr/lib/qubes/qvm-copy-to-vm.gnome && chmod 755 /usr/lib/qubes/qvm-copy-to-vm.gnome && sha256sum /usr/lib/qubes/qvm-copy-to-vm.gnome && ls -la /usr/lib/qubes/qvm-copy-to-vm.*"' 2>&1 | tee -a $L
{
echo "## $(date -u +%FT%TZ) Debian 13: Copy to other qube command on a symlink to /dev/null (the dialog is left open for the screenshot)"
timeout 120 $D0 'qvm-run -p -u user e2e-if2-deb "cd ~; rm -f foo; ln -s /dev/null foo; ls -la foo"; (setsid qvm-run -q -u user e2e-if2-deb "/usr/lib/qubes/qvm-actions.sh copy /home/user/foo" </dev/null >/dev/null 2>&1 &); sleep 10; qvm-run -p -u user e2e-if2-deb "pgrep -a zenity || echo no zenity process"'
} 2>&1 | tee -a $L
/srv/e2e/if2/shot.sh 10621-after-debian13-dialog | tee -a $L
