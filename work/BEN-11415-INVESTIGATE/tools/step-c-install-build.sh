#!/bin/sh
W=/root/completion-20261212/BEN-11415-INVESTIGATE
RPM=${1:?rpm}; L=${2:?label}
cd $W
echo "label=$L dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)"
rpm -qp --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' "$RPM"; sha256sum "$RPM"
script -q -e -c "stty rows 24 cols 80; dnf --disablerepo='*' upgrade -y $RPM" $W/$L-install.typescript > /dev/null 2>&1
echo "script rc=$?"
rpm -q anti-evil-maid; sha256sum /etc/grub.d/19_linux_xen_tboot
echo "raw stream counts in $L-install.typescript:"; sh $W/counts.sh $W/$L-install.typescript
sh $W/regress.sh $L
for k in real ben; do a=$(sha256sum < $W/before-$k.cfg); b=$(sha256sum < $W/$L-$k.cfg); [ "$a" = "$b" ] && echo "$k: $L.cfg byte-identical to before.cfg" || echo "$k: $L.cfg DIFFERS from before.cfg"; done
echo "STEP_C_DONE $L $(date -u +%FT%TZ)"
