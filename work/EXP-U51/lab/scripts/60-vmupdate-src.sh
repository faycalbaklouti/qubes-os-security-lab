#!/bin/bash
exec 2>&1
echo "=== EXP-U51 60-vmupdate-src $(date -u +%FT%TZ) host=$(hostname) dom0_boot_id=$(cat /proc/sys/kernel/random/boot_id) (nested lab u51 on aws4, KSM on at L0)"

rpm -qf $(command -v qubes-vm-update)
qubes-vm-update --help 2>&1 | sed -n 1,80p
P=$(python3 -c "import qui,os;print(os.path.dirname(qui.__file__))" 2>/dev/null)
echo "### GUI updater restart defaults ($P/updater)"; grep -rn -i -E "restart|apply" $P/updater/*.py 2>/dev/null | grep -i -E "default|feature|checkbox|set_active|restart_(service|other|selected)|--restart|--no-restart|apply-to" | head -25
echo "### CLI restart handling"; V=$(python3 -c "import vmupdate,os;print(os.path.dirname(vmupdate.__file__))" 2>/dev/null); echo $V; grep -n -i -E "restart|no.apply|apply.to" $V/vmupdate.py 2>/dev/null | head -30

