#!/bin/bash
# Print the evidence block of one dialog run and keep it in /root/adv20/logs/<arm>/<label>.txt.
# Run it right after the call returned: it shows everything logged since the run's marker.
# usage: gui-evidence.sh ARM LABEL SOURCE-QUBE TYPED-TARGET FILES(yes|no) COMMAND...
. /root/adv20/run/poc-lib.sh
arm=$1 label=$2 src=$3 typed=$4 files=$5
shift 5
mkdir -p "/root/adv20/logs/$arm"
{
    echo "### $label"
    echo "  [$src]\$ $*"
    echo "  [dom0 prompt] target typed: $typed, then Enter"
    tr '\r' '\n' < "/root/adv20/logs/$label.out" | sed -e '/^$/d' -e 's/^/    /'
    show_logs "$label"
    if [ "$files" = yes ]; then
        echo "  where the file landed:"
        for q in a20-vault a20-drop; do
            echo "    [$q]\$ find /home/user/QubesIncoming -type f"
            qvm-run -q -p --no-gui "$q" 'find /home/user/QubesIncoming -type f 2>/dev/null | sed "s/^/      /"; true' < /dev/null
        done
        echo
    fi
} | tee "/root/adv20/logs/$arm/$label.txt"
true
