#!/bin/bash
# Runs in a Fedora 41 container with the branch's scripts/ mounted on /work. The lvm.conf test and the
# filter value are taken from the script itself, so the check follows the code that ships.
set -u
dnf -q -y install lvm2 >/dev/null 2>&1
rpm -q lvm2
SCRIPT=/work/qubes-dist-upgrade-r4.3.sh
cond=$(sed -n 's/^ *if ! \(lvmconfig --typeconfig current | grep .*\); then$/\1/p' "$SCRIPT")
value=$(sed -n "/lvm_filter=(--config '/,/\]')/p" "$SCRIPT" | sed -e "1s/.*--config '//" -e "\$s/')\$//")
echo "test in the script: $cond"
[ -n "$cond" ] && [ -n "$value" ] || { echo "TEST OR VALUE NOT FOUND IN THE SCRIPT"; exit 1; }
verdict() {
    if ! eval "$cond"; then echo "  -> script applies the R4.2 default"; else echo "  -> script keeps the filter from the LVM config"; fi
}
cp /etc/lvm/lvm.conf /tmp/lvm.conf.orig
cp /etc/lvm/lvmlocal.conf /tmp/lvmlocal.conf.orig
reset() { cp /tmp/lvm.conf.orig /etc/lvm/lvm.conf; cp /tmp/lvmlocal.conf.orig /etc/lvm/lvmlocal.conf; }
in_section() { sed -i "0,/^$1 {/s//$1 {\n\t$2/" /etc/lvm/lvm.conf; }

echo "--- 1: the value from the script as LVM parses it"
lvmconfig --typeconfig current --config "$value" devices/global_filter; echo "rc=$?"
echo "--- 2: stock lvm.conf"
lvmconfig --typeconfig current > /tmp/cur.out 2> /tmp/cur.err
echo "lvmconfig rc=$? stdout_lines=$(wc -l < /tmp/cur.out) stderr_lines=$(wc -l < /tmp/cur.err)"
verdict
echo "--- 3: lvm.conf sets an accept-all array"
reset; in_section devices 'global_filter = [ "a|.*|" ]'
lvmconfig --typeconfig current | grep -n global_filter; verdict
echo "--- 4: lvm.conf sets a single string, no spaces"
reset; in_section devices 'global_filter="a|.*|"'
lvmconfig --typeconfig current | grep -n global_filter; verdict
echo "--- 5: lvm.conf sets a two-rule array"
reset; in_section devices 'global_filter = [ "a|^\/dev\/vd|", "r|.*|" ]'
lvmconfig --typeconfig current | grep -n global_filter; verdict
echo "--- 6: only devices/filter is set"
reset; in_section devices 'filter = [ "a|.*|" ]'
lvmconfig --typeconfig current | grep -n -w filter; verdict
echo "--- 7: another setting whose value contains the name"
reset; in_section log 'prefix = "global_filter= "'
lvmconfig --typeconfig current | grep -n global_filter; verdict
echo "    (a test for the bare word would have read this as a filter: $(lvmconfig --typeconfig current | grep -c global_filter) matching line)"
echo "--- 8: lvmlocal.conf sets it"
reset; printf 'devices {\n\tglobal_filter = [ "a|.*|" ]\n}\n' >> /etc/lvm/lvmlocal.conf
lvmconfig --typeconfig current | grep -n global_filter; verdict
echo "--- 9: unparsable lvm.conf"
reset; echo 'devices { broken' >> /etc/lvm/lvm.conf
verdict
echo "    then, as the script goes on:"
vgs --devicesfile "" --config "$value"; echo "vgs rc=$?"
lvmdevices --refresh --update; echo "lvmdevices rc=$?"
ls -la /etc/lvm/devices/ 2>&1 | tail -3
reset
