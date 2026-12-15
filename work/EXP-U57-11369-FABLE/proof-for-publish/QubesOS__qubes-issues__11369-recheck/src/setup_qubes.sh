#!/bin/bash
. /root/recheck/lib.sh
cd "$D"
sha256sum xin_rx freq_rx hcall_bench burst_tx
for q in "$A" "$B"; do
    qvm-check -q "$q" 2>/dev/null || qvm-create -t fedora-44-xfce -l red "$q"
    qvm-prefs "$q" vcpus 1
    qvm-prefs "$q" memory 800
    qvm-prefs "$q" maxmem 0
    qvm-prefs "$q" netvm ''
done
qvm-start --skip-if-running "$A" "$B"
for q in "$A" "$B"; do
    for f in xin_rx freq_rx burst_tx; do
        qvm-run -p "$q" "cat > /home/user/$f && chmod +x /home/user/$f" < "$f"
    done
    qvm-run -p "$q" 'sha256sum /home/user/xin_rx /home/user/freq_rx /home/user/burst_tx; grep -m1 "^flags" /proc/cpuinfo | tr " " "\n" | grep -x -E "avx2|avx512f|pku|ospke|xsaves|xsaveopt|sha_ni" | tr "\n" " "; echo; rpm -q openssl-libs glibc'
done
xl list
