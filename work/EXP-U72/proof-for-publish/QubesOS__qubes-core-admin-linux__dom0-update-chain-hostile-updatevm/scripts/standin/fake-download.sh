#!/bin/sh
T=/tmp/u72
mode=$(cat "$T/mode")
echo "stand-in UpdateVM: mode '$mode'" >&2
case "$mode" in
    files:*)
        exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates \
            /usr/lib/qubes/qfile-agent "$T/${mode#files:}"/* ;;
    spec:*)
        exec /usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates \
            /usr/bin/python3 "$T/sender.py" "$T/${mode#spec:}" ;;
    nothing)
        exit 0 ;;
    *)
        echo "stand-in UpdateVM: unknown mode" >&2
        exit 1 ;;
esac
