#!/bin/bash
cd /root/rccal || exit 1
T=arch-together4
r() { timeout "${RT:-600}" qvm-run -q -p --no-gui -u root "$T" "$*"; }
ts() { date -u +%FT%TZ; }
rm -f logs/full712b.done
{
echo "### full upgrade of the repaired template $T (qubes-vm-core 4.3.48-4 from the previous arm)  [$(ts)]"
echo "dom0 boot_id $(cat /proc/sys/kernel/random/boot_id)"
for i in 1 2 3 4 5 6; do qvm-start -q "$T" 2>/dev/null && break; qvm-check -q --running "$T" && break; sleep 30; done
qvm-run -q -p --no-gui -u root "$T" 'cat > /root/in/tq.sh' < /root/rccal/tq.sh
r 'grep -c disable-download-timeout /root/in/tq.sh; grep -q geo.mirror /etc/pacman.d/mirrorlist || sed -i "1i Server = https://geo.mirror.pkgbuild.com/\$repo/os/\$arch\nServer = https://fastly.mirror.pkgbuild.com/\$repo/os/\$arch" /etc/pacman.d/mirrorlist; head -3 /etc/pacman.d/mirrorlist; sed -i "/^\[testbuild\]/,+3d" /etc/pacman.conf; grep -c testbuild /etc/pacman.conf'
r 'bash /root/in/tq.sh state "before the full upgrade"'
RT=3000 r 'bash /root/in/tq.sh fullupgrade'
r 'bash /root/in/tq.sh state "after the full upgrade"; bash /root/in/tq.sh verify /root/testrepo/forged.pkg.tar.zst.sig; bash /root/in/tq.sh testpkg; bash /root/in/tq.sh realpkg'
echo "### template shut down and started again  [$(ts)]"
qvm-shutdown --wait --timeout 300 "$T" || qvm-kill "$T"
for i in 1 2 3 4 5 6; do qvm-start -q "$T" 2>/dev/null && break; qvm-check -q --running "$T" && break; sleep 30; done
r 'uname -r; pacman -Q qubes-vm-core archlinux-keyring pacman linux 2>/dev/null | tr "\n" ";"; echo; bash /root/in/tq.sh state "after a restart"; bash /root/in/tq.sh testpkg; bash /root/in/tq.sh realpkg; systemctl is-system-running'
qvm-shutdown --wait --timeout 300 "$T" || qvm-kill "$T"
echo "### end full upgrade  [$(ts)]"
} > logs/run2/arm-full-upgrade-final.log 2>&1
echo "FULL712G_DONE $(ts)" > logs/full712g.done
