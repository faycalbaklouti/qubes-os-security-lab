#!/bin/sh
# verbatim.sh <r44|r43>: the runs shown in the PR, as terminal transcripts in /root/aem-grub-test/v.
# Each step prints "$ <command>" and then its complete output; a non-zero exit status follows as
# "[exit status N]". Order: the shipped package, then the fix (/root/aem-grub-test/fix2.rpm), then the
# signed shipped package again from the dom0 update cache. The /boot layouts are the ones fixtures2.sh
# made under /boot/aem-grub-test.
set -u
REL=${1:?r44 or r43}
case $REL in
    r44) SHIPPED=/var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.1.fc41.noarch.rpm ;;
    r43) SHIPPED=/var/lib/qubes/updates/rpm/anti-evil-maid-4.2.1-1.fc41.noarch.rpm ;;
    *) echo "usage: $0 r44|r43" >&2; exit 2 ;;
esac
FIX=/root/aem-grub-test/fix2.rpm
KERNEL=$(rpm -q --qf '%{NAME}-%{VERSION}-%{RELEASE}\n' kernel | sort -V | tail -n 1)
V=/root/aem-grub-test/v
mkdir -p $V/shipped $V/fix $V/shipped-again $V/sim || exit 1
cd $V || exit 1
echo "release=$REL boot_id=$(cat /proc/sys/kernel/random/boot_id) start=$(date -u +%FT%TZ)" > run-info.txt
echo "dom0 kernel $(uname -r), $(xl info 2>/dev/null | sed -n 's/^xen_version *: //p' | sed 's/^/Xen /')" >> run-info.txt

run() {
    printf '$ %s\n' "$1"
    sh -c "$1" 2>&1
    rc=$?
    [ "$rc" -eq 0 ] || printf '[exit status %s]\n' "$rc"
}

state() {
    run 'rpm -q anti-evil-maid grub2-tools'
    run 'sha256sum /etc/grub.d/19_linux_xen_tboot'
}

mkconfig() {
    run "grub2-mkconfig -o /boot/grub2/grub.cfg 2>&1 | tee $1/grub2-mkconfig.log"
    run "grep -o 'is deprecated' $1/grub2-mkconfig.log | wc -l"
    run 'sha256sum /boot/grub2/grub.cfg'
}

layouts() {
    run 'for l in $(ls /boot/aem-grub-test); do unshare -m --propagation private sh -c "mount --bind /boot/aem-grub-test/$l /boot && grub2-mkconfig -o '"$1"'/$l.cfg" > '"$1"'/$l.log 2>&1; echo "$l: exit status $?, $(grep -o "is deprecated" '"$1"'/$l.log | wc -l) deprecation warnings"; done'
}

compare() {
    run 'for l in $(ls /boot/aem-grub-test); do f=$l.cfg; [ -e '"$1"'/$f ] || f=$l.cfg.new; if cmp -s '"$1"'/$f '"$2"'/$f; then echo "$f: identical, $(wc -c < '"$2"'/$f) bytes"; else echo "$f: DIFFERENT"; fi; done'
}

sim() {
    run 'unshare -m --propagation private sh -c "mount --bind /root/aem-grub-test/v/lib-without-helpers /usr/share/grub/grub-mkconfig_lib && grub2-mkconfig -o sim/'"$1"'.cfg"'
}

reinstall() {
    run "qubes-dom0-update --enablerepo=qubes-dom0-current-testing --action=reinstall -y $KERNEL 2>&1 | tee $1/kernel-reinstall.log"
    run "grep -o 'is deprecated' $1/kernel-reinstall.log | wc -l"
}

{ run 'cat /etc/qubes-release'; state; mkconfig shipped; } > shipped-boot.txt
layouts shipped > shipped-layouts.txt
if [ "$REL" = r44 ]; then
    {
        run "sed -e '/^version_test_numeric ()/,/^}/d; /^version_test_gt ()/,/^}/d; /^version_find_latest ()/,/^}/d' /usr/share/grub/grub-mkconfig_lib > lib-without-helpers"
        run "grep -c -E '^version_(test_numeric|test_gt|find_latest) [(][)]' /usr/share/grub/grub-mkconfig_lib lib-without-helpers"
        sim shipped
        run 'ls sim/shipped.cfg*'
    } > shipped-sim.txt
    reinstall shipped > shipped-reinstall.txt
fi

{
    run "sha256sum $FIX"
    run "dnf --disablerepo='*' upgrade -y $FIX 2>&1 | tee fix/dnf-upgrade.log"
    run "grep -o 'is deprecated' fix/dnf-upgrade.log | wc -l"
    run 'rpm -V anti-evil-maid'
    state
    mkconfig fix
} > fix-boot.txt
layouts fix > fix-layouts.txt
compare shipped fix > compare-shipped-fix.txt
if [ "$REL" = r44 ]; then
    { sim fix; run 'cmp sim/fix.cfg /boot/grub2/grub.cfg && echo identical'; } > fix-sim.txt
    reinstall fix > fix-reinstall.txt
fi

{
    run "rpm -K $SHIPPED"
    run "dnf --disablerepo='*' downgrade -y $SHIPPED 2>&1 | tee shipped-again/dnf-downgrade.log"
    run "grep -o 'is deprecated' shipped-again/dnf-downgrade.log | wc -l"
    run 'rpm -V anti-evil-maid'
    state
    mkconfig shipped-again
} > shipped-again-boot.txt
layouts shipped-again > shipped-again-layouts.txt
compare shipped shipped-again > compare-shipped-shipped-again.txt

echo "end=$(date -u +%FT%TZ)" >> run-info.txt
echo VERBATIM_DONE > DONE
