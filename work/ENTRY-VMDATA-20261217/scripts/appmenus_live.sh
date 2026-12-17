#!/bin/bash
# ENTRY-VMDATA-20261217: decisive observation for the appmenus icon-storage lead.
# Throwaway qube only; no package swap, no qubesd restart, no policy change.
set -u
VM=e2e-vmdata-sync
TPL=debian-13-xfce
APPDIR=/home/user/.local/share/qubes-appmenus/$VM
log() { printf '%s %s\n' "$(date -u +%FT%TZ)" "$*"; }
log "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run)"
log "packages: $(rpm -q qubes-desktop-linux-common python3-qubesimgconverter qubes-core-dom0 | tr '\n' ' ')"
echo "$(date -u +%FT%TZ) ENTRY-VMDATA-20261217 START: throwaway qube $VM for appmenus icon test, no package swap (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
log "policy: $(grep -h -E '^qubes.SyncAppMenus' /etc/qubes/policy.d/*.policy | tr -s ' \t' ' ')"
log "dom0 root before: $(df -B1 --output=avail / | tail -1) bytes free"
qvm-create --class AppVM --template $TPL --label red $VM || { log "create failed"; exit 1; }
timeout 180 qvm-start $VM || { log "start failed"; qvm-remove -f $VM; exit 1; }
log "qube $VM started: $(qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE $VM)"
# the qube answers qubes.GetImageRGBA with a 2048x2048 image of random pixels (ICON_MAXSIZE in qubesimgconverter)
qvm-run -q -u root -p $VM 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/qubes.GetImageRGBA && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetImageRGBA' <<'EOF'
#!/bin/sh
read -r _request
printf '2048 2048\n'
exec head -c 16777216 /dev/urandom
EOF
log "fake qubes.GetImageRGBA installed in $VM"
log "appmenus dir before: $(du -sb $APPDIR 2>/dev/null | cut -f1) bytes"
# call 1: three entries; entry 3 has no Name= line (only Icon=)
start=$(date +%s.%N)
qvm-run -u user -p $VM 'printf "%s\n" "/usr/share/applications/vmdata1.desktop:Name=Vmdata one" "/usr/share/applications/vmdata1.desktop:Icon=vmdata1" "/usr/share/applications/vmdata2.desktop:Name=Vmdata two" "/usr/share/applications/vmdata2.desktop:Icon=vmdata2" "/usr/share/applications/vmdata3.desktop:Icon=vmdata3" | qrexec-client-vm dom0 qubes.SyncAppMenus; echo call1-rc=$?'
end=$(date +%s.%N)
log "call 1 took $(echo "$end - $start" | bc) s"
log "after call 1:"; du -sb $APPDIR/* 2>/dev/null; ls -la $APPDIR/apps.tempicons $APPDIR/apps.templates 2>/dev/null
file $APPDIR/apps.tempicons/vmdata1.png 2>/dev/null
# call 2: three new names; the old ones are no longer listed
qvm-run -u user -p $VM 'printf "%s\n" "/usr/share/applications/vmdata4.desktop:Icon=vmdata4" "/usr/share/applications/vmdata5.desktop:Icon=vmdata5" "/usr/share/applications/vmdata6.desktop:Name=Vmdata six" "/usr/share/applications/vmdata6.desktop:Icon=vmdata6" | qrexec-client-vm dom0 qubes.SyncAppMenus; echo call2-rc=$?'
log "after call 2:"; du -sb $APPDIR/* 2>/dev/null; ls -la $APPDIR/apps.tempicons $APPDIR/apps.templates 2>/dev/null
log "dom0 root after calls: $(df -B1 --output=avail / | tail -1) bytes free"
log "menu-items feature: $(qvm-features $VM menu-items 2>&1)"
# cleanup
timeout 120 qvm-shutdown --wait $VM || qvm-kill $VM
qvm-remove -f $VM
if [ -e "$APPDIR" ]; then log "appmenus dir still present after qvm-remove: $(du -sb $APPDIR | cut -f1) bytes; removing it"; rm -rf -- "$APPDIR"; else log "appmenus dir removed with the qube"; fi
log "qube left: $(qvm-ls --raw-list | grep -c "^$VM$")"
log "dom0 root after cleanup: $(df -B1 --output=avail / | tail -1) bytes free"
echo "$(date -u +%FT%TZ) ENTRY-VMDATA-20261217 END: $VM removed, appmenus dir removed, no dom0 package change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
