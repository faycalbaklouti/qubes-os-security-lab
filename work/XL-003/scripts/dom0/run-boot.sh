#!/bin/bash
# XL-003: one full run on a freshly booted lab: normal use, the PAE test, then the map_pirq test.
# usage: run-boot.sh TAG
set -u
. /root/xl003/common.sh
tag=$1
exec > >(tee "$X/logs/boot-$tag.log") 2>&1

hdr
xl dmesg > "$X/logs/boot-$tag.xl-dmesg"
echo "== $(date -u +%T) waiting for sys-usb to have a pirq bound to a host IRQ"
pirqs=
for i in $(seq 60); do
    qvm-check --quiet --running sys-usb && qvm-check --quiet --running sys-net && \
        pirqs=$(bash "$X/find-pirq.sh" sys-usb "$tag-wait")
    [ -n "${pirqs// /}" ] && break
    sleep 10
done
xl list
qvm-ls --raw-data --fields NAME,STATE,CLASS,VIRT_MODE | sort
echo "WORKING: XL-003 - normal use"
bash "$X/normal-use.sh" "$tag" vault
echo "WORKING: XL-003 - PAE test"
bash "$X/run-pae.sh" "$tag"
echo "WORKING: XL-003 - map_pirq test"
pirqs=$(bash "$X/find-pirq.sh" sys-usb "$tag")
echo "== sys-usb pirqs bound to host IRQs: $pirqs"
lead=$(echo $pirqs | awk '{print $1}')
ctrl=
for p in 5 6 7 9 10 11 12 13 14 15; do
    echo " $pirqs " | grep -q " $p " || { ctrl=$p; break; }
done
if [ -z "$lead" ] || [ -z "$ctrl" ]; then
    echo "== no usable pirq (lead '$lead', control '$ctrl')"
    exit 1
fi
echo "== lead pirq $lead (bound on sys-usb), control pirq $ctrl (not bound)"
bash "$X/run-msileak.sh" "$tag" 1-control sys-usb "$ctrl" 4096
bash "$X/run-msileak.sh" "$tag" 2-lead sys-usb "$lead" 4096
bash "$X/run-msileak.sh" "$tag" 3-lead-again sys-usb "$lead" 256
bash "$X/run-msileak.sh" "$tag" 4-control-again sys-usb "$ctrl" 256
echo "WORKING: XL-003 - sys-net after the pool is used up"
bash "$X/sysnet-after.sh" "$tag" sys-usb "$lead"
echo "== run $tag done $(date -u +%FT%TZ)"
