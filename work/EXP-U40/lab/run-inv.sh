#!/bin/bash
D=/root/completion-20261212/EXP-U40
tpl="$1"; tag="$2"
mkdir -p $D/inv/$tag
qvm-start --skip-if-running "$tpl" || exit 1
echo "dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) tpl=$tpl tag=$tag start=$(date -u +%FT%TZ)" > $D/inv/$tag/$tpl.meta
qvm-run -p -u root "$tpl" 'bash -s' < $D/inv.sh > $D/inv/$tag/$tpl.tgz.b64 2> $D/inv/$tag/$tpl.inv.err
[ "$tag" = updated ] || qvm-run -p -u user "$tpl" 'bash -s' < $D/mime.sh > $D/inv/$tag/$tpl.mime.tsv 2> $D/inv/$tag/$tpl.mime.err
[ "$tag" = updated ] || qvm-run -p -u user "$tpl" 'python3 -' < $D/uni.py > $D/inv/$tag/$tpl.uni.json 2> $D/inv/$tag/$tpl.uni.err
qvm-shutdown --wait --timeout 120 "$tpl"
echo "end=$(date -u +%FT%TZ)" >> $D/inv/$tag/$tpl.meta
ls -la $D/inv/$tag/ | grep "$tpl"
