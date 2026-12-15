set -u
C=e2e-exp-u51-kern2
W=$(mktemp -d /tmp/e2e-exp-u51-XXXX)
echo "=== EXP-U51 86-kernel-cmdline $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) (shared nested lab, KSM on at L0)"
rpm -q qubes-core-dom0 | head -1
echo "### clone set up as the page says: virt_mode hvm, kernel '' (qube boots its own kernel)"
qvm-clone fedora-44-xfce $C 2>&1 | tail -1
qvm-prefs $C virt_mode hvm; qvm-prefs $C kernel ''; qvm-prefs $C maxmem 0; qvm-prefs $C memory 2000; qvm-prefs $C qrexec_timeout 300
boot() { T0=$(date +%s); timeout 600 qvm-start $C > $W/s 2>&1; rc=$?; echo "start rc=$rc after $(( $(date +%s) - T0 ))s"; [ $rc = 0 ] || tail -2 $W/s; }
stop() { qvm-shutdown --wait --timeout 240 $C >/dev/null 2>&1 || qvm-kill $C >/dev/null 2>&1; sleep 3; }
show() { timeout 300 qvm-run -p --no-gui -u root $C 'echo "cmdline: $(cat /proc/cmdline)"; for m in u51dom0opt security=apparmor u51grubopt u51grubbyopt; do if grep -qw -- "$m" /proc/cmdline; then echo "  $m: present"; else echo "  $m: absent"; fi; done' 2>&1; }
qrun() { timeout 600 qvm-run -p --no-gui -u root $C "$1" 2>&1; }

echo "##### ARM 1 (page as written): kernel options set from dom0"
qvm-prefs $C kernelopts "u51dom0opt=1"; qvm-features $C apparmor 1
echo "dom0: kernelopts='$(qvm-prefs $C kernelopts)' apparmor feature=$(qvm-features $C apparmor)"
boot; show

echo "##### ARM 2 (patched text): options in the qube's own GRUB configuration, then grub2-mkconfig as the page says"
qrun 'grep -n -E "^GRUB_(CMDLINE_LINUX|ENABLE_BLSCFG)" /etc/default/grub; ls /boot/loader/entries/ 2>/dev/null | head -4; grep -h "^options" /boot/loader/entries/*.conf 2>/dev/null | head -2
sed -i "s/^GRUB_CMDLINE_LINUX=\"/GRUB_CMDLINE_LINUX=\"u51grubopt=1 /" /etc/default/grub; grep -n "^GRUB_CMDLINE_LINUX" /etc/default/grub
grub2-mkconfig -o /boot/grub2/grub.cfg > /tmp/mk.out 2>&1; echo "grub2-mkconfig rc=$?"; tail -n 2 /tmp/mk.out
echo "u51grubopt in grub.cfg: $(grep -c u51grubopt /boot/grub2/grub.cfg)  in BLS entries: $(cat /boot/loader/entries/*.conf 2>/dev/null | grep -c u51grubopt)"'
stop; boot; show
if ! timeout 120 qvm-run -p --no-gui -u root $C 'grep -qw u51grubopt /proc/cmdline'; then
  echo "##### ARM 2b: the same option through grubby (Fedora's tool for kernel arguments in BLS entries)"
  qrun 'grubby --update-kernel=ALL --args=u51grubbyopt=1; echo "grubby rc=$?"; grep -h "^options" /boot/loader/entries/*.conf | head -2'
  stop; boot; show
fi

echo "##### ARM 3 (patch reverted): in-qube changes removed, options set only from dom0 again"
qrun 'sed -i "s/u51grubopt=1 //" /etc/default/grub; grep -n "^GRUB_CMDLINE_LINUX" /etc/default/grub; grubby --update-kernel=ALL --remove-args="u51grubopt=1 u51grubbyopt=1" >/dev/null 2>&1; grub2-mkconfig -o /boot/grub2/grub.cfg >/dev/null 2>&1; echo "left in grub.cfg: $(grep -c -E "u51grub(by)?opt" /boot/grub2/grub.cfg)  in BLS entries: $(cat /boot/loader/entries/*.conf 2>/dev/null | grep -c -E "u51grub(by)?opt")"'
echo "dom0: kernelopts='$(qvm-prefs $C kernelopts)' apparmor feature=$(qvm-features $C apparmor)"
stop; boot; show
echo "### dom0 still controls: $(qvm-prefs $C vcpus) vcpus, $(qvm-prefs $C memory) MB, virt_mode $(qvm-prefs $C virt_mode); in the qube: $(timeout 120 qvm-run -p --no-gui $C 'echo $(nproc) cpus, $(grep MemTotal /proc/meminfo | tr -s " ")' 2>&1)"
stop; qvm-remove -f $C 2>&1 | tail -1; rm -rf $W
echo "=== END 86-kernel-cmdline $(date -u +%FT%TZ)"
