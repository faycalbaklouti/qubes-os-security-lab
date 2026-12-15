set -u
C=e2e-exp-u51-kern3
W=$(mktemp -d /tmp/e2e-exp-u51-XXXX)
echo "=== EXP-U51 88-kernel-cmdline-patched $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) (shared nested lab, KSM on at L0)"
rpm -q qubes-core-dom0 | head -1
echo "### clone set up as the page says (virt_mode hvm, kernel ''); dom0 kernelopts and apparmor feature also set, as in 86 ARM 1"
qvm-clone fedora-44-xfce $C 2>&1 | tail -1
qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''; qvm-prefs $C maxmem 0; qvm-prefs $C memory 2000; qvm-prefs $C qrexec_timeout 300
qvm-prefs $C kernelopts "u51dom0opt=1"; qvm-features $C apparmor 1
echo "dom0: kernel='$(qvm-prefs $C kernel)' kernelopts='$(qvm-prefs $C kernelopts)' apparmor feature=$(qvm-features $C apparmor)"
boot() { T0=$(date +%s); timeout 600 qvm-start $C > $W/s 2>&1; rc=$?; echo "start rc=$rc after $(( $(date +%s) - T0 ))s"; [ $rc = 0 ] || tail -2 $W/s; }
stop() { qvm-shutdown --wait --timeout 240 $C >/dev/null 2>&1 || qvm-kill $C >/dev/null 2>&1; sleep 3; }
show() { timeout 300 qvm-run -p --no-gui -u root $C 'echo "cmdline: $(cat /proc/cmdline)"; for m in u51dom0opt security=apparmor u51grubopt; do if grep -qw -- "$m" /proc/cmdline; then echo "  $m: present"; else echo "  $m: absent"; fi; done' 2>&1; }
qrun() { timeout 600 qvm-run -p --no-gui -u root $C "$1" 2>&1; }
boot
echo "##### ARM P (patched page): the two commands of the new note, run as root in the template"
qrun "echo 'GRUB_CMDLINE_LINUX=\"\$GRUB_CMDLINE_LINUX u51grubopt=1\"' >> /etc/default/grub; tail -n 1 /etc/default/grub; grub2-mkconfig -o /boot/grub2/grub.cfg > /tmp/mk.out 2>&1; echo \"grub2-mkconfig rc=\$?\"; echo \"u51grubopt in grub.cfg: \$(grep -c u51grubopt /boot/grub2/grub.cfg)\""
stop; boot; show
echo "##### ARM R (patch reverted): the appended line removed, GRUB configuration regenerated; dom0 kernelopts still set"
qrun "sed -i '/u51grubopt/d' /etc/default/grub; tail -n 1 /etc/default/grub; grub2-mkconfig -o /boot/grub2/grub.cfg > /tmp/mk.out 2>&1; echo \"grub2-mkconfig rc=\$?\"; echo \"u51grubopt in grub.cfg: \$(grep -c u51grubopt /boot/grub2/grub.cfg)\""
stop; boot; show
stop; qvm-remove -f $C 2>&1 | tail -1; rm -rf $W
echo "=== END 88-kernel-cmdline-patched $(date -u +%FT%TZ)"
