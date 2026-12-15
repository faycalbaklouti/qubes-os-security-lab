#!/bin/sh
# R1 test stand-in for a compromised UpdateVM, bind-mounted over
# /usr/lib/qubes/qubes-download-dom0-updates.sh: instead of running dnf it
# sends what /tmp/r1/mode names.
mode=$(cat /tmp/r1/mode)
case "$mode" in
    fail)
        echo "fake download: failing on purpose" >&2
        exit 1 ;;
    parallel)
        for i in 1 2 3 4; do
            /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates \
                /usr/bin/python3 /tmp/r1/sender.py "pkg$i.rpm" 16 8 2>/dev/null &
            sleep 0.4
        done
        wait
        exit 0 ;;
    *)
        sleep 3
        exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates \
            /usr/lib/qubes/qfile-agent "/tmp/r1/$mode" ;;
esac
