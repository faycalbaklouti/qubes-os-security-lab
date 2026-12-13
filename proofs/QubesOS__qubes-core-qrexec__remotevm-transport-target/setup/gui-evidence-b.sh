#!/bin/bash
# Second Qubes OS: what its policy daemon decided for one run, and where the file landed.
# Run it right after the call returned.
# usage: gui-evidence-b.sh ARM LABEL FILES(yes|no)
arm=$1 label=$2 files=$3
mkdir -p "/root/adv20/logs/$arm"
{
    echo "  second Qubes OS (boot_id $(cat /proc/sys/kernel/random/boot_id), $(rpm -q qubes-core-qrexec)), dom0 policy daemon:"
    journalctl -b --no-pager -o cat \
        | awk -v m="ADV20 CASE $label BEGIN" 'index($0, m) {buf = ""; f = 1; next} f {buf = buf $0 "\n"} END {printf "%s", buf}' \
        | grep -E '^qrexec: (test\.|qubes\.Filecopy)' | sed 's/^/    /'
    if [ "$files" = yes ]; then
        echo "  where the file landed (second Qubes OS):"
        for q in air-vault air-drop; do
            echo "    [$q]\$ find /home/user/QubesIncoming -type f"
            qvm-run -q -p --no-gui "$q" 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null
        done
    fi
    echo
} | tee "/root/adv20/logs/$arm/$label.b.txt"
true
