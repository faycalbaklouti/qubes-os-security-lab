#!/bin/bash
# EXP-U1b-ver F02 live: does a normal qubes-vm-update run leave a /tmp/tmp*
# directory behind in dom0? Uses a throwaway AppVM only.
VM=u1bver-upd
echo "### host $(hostname) boot_id $(cat /proc/sys/kernel/random/boot_id) date $(date -u +%FT%TZ)"
rpm -q qubes-core-dom0-linux
rpm -V qubes-core-dom0-linux && echo "rpm -V qubes-core-dom0-linux: clean"
case "$1" in
setup)
    qvm-create --class AppVM --template debian-13-xfce --label red "$VM"
    qvm-start "$VM"
    ;;
run)
    PP=$2
    echo "### dom0 /tmp before:"
    ls -d /tmp/tmp* 2>/dev/null | sed 's/^/  /'; echo "  count=$(ls -d /tmp/tmp* 2>/dev/null | wc -l)"
    for i in 1 2; do
        if [ -n "$PP" ]; then
            echo "\$ runuser -u user -- env PYTHONPATH=$PP python3 -c '...vmupdate.vmupdate.main()' --targets $VM --force-update --no-refresh --no-progress   (run $i)"
            runuser -u user -- env PYTHONPATH="$PP" python3 -c "import sys, vmupdate; print('vmupdate loaded from', vmupdate.__file__); from vmupdate.vmupdate import main; sys.exit(main(sys.argv[1:]))" --targets "$VM" --force-update --no-refresh --no-progress 2>&1 | tail -4
        else
            echo "\$ runuser -u user -- qubes-vm-update --targets $VM --force-update --no-refresh --no-progress   (run $i)"
            runuser -u user -- qubes-vm-update --targets "$VM" --force-update --no-refresh --no-progress 2>&1 | tail -4
        fi
        echo "exit status: ${PIPESTATUS[0]}"
    done
    echo "### dom0 /tmp after:"
    for d in /tmp/tmp*; do [ -e "$d" ] && echo "  $(stat -c '%U %a' "$d") $d: $(ls -l "$d" | tail -n +2 | awk '{print $5, $9}')"; done
    echo "  count=$(ls -d /tmp/tmp* 2>/dev/null | wc -l)"
    ;;
cleanup)
    for d in /tmp/tmp*; do
        [ -f "$d/agent.tar.gz" ] && [ "$(stat -c %U "$d")" = user ] && rm -rf "$d" && echo "removed $d"
    done
    qvm-shutdown --wait "$VM" 2>/dev/null
    qvm-remove -f "$VM"
    qvm-check -q "$VM" 2>/dev/null && echo "WARNING $VM still present" || echo "$VM removed"
    ;;
esac
