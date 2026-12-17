#!/bin/bash
set -u
VM=e2e-vmdata-ver
TPL=debian-13-xfce
APPDIR="/home/user/.local/share/qubes-appmenus/$VM"

log() { printf '%s %s\n' "$(date -u +%FT%TZ)" "$*"; }

log "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) ksm_run=$(cat /sys/kernel/mm/ksm/run 2>/dev/null || echo na)"
log "packages: $(rpm -q qubes-desktop-linux-common python3-qubesimgconverter qubes-core-dom0 qubes-core-qrexec-dom0 qubes-gui-daemon | tr '\n' ' ')"
log "policy: $(grep -h -E '^qubes\.SyncAppMenus' /etc/qubes/policy.d/*.policy | tr -s ' \t' ' ')"
log "mic.py check_with_netvm lines in shipped dom0:"
grep -n "check_with_netvm" /usr/lib/python3.*/site-packages/qubesguidaemon/mic.py 2>/dev/null || echo "(not found)"

echo "$(date -u +%FT%TZ) ENTRY-VMDATA-20261217-ver START: throwaway qube $VM (no netvm) for independent F1/N1 verification, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log

cleanup() {
    set +e
    timeout 120 qvm-shutdown --wait "$VM" 2>/dev/null || qvm-kill "$VM" 2>/dev/null
    qvm-remove -f "$VM" 2>/dev/null
    if [ -e "$APPDIR" ]; then
        log "appmenus dir still present after qvm-remove: $(du -sb "$APPDIR" | cut -f1) bytes; removing it"
        rm -rf -- "$APPDIR"
    else
        log "appmenus dir removed with the qube"
    fi
    log "qube left: $(qvm-ls --raw-list | grep -c "^${VM}$")"
    log "dom0 root after cleanup: $(df -B1 --output=avail / | tail -1 | tr -d ' ') bytes free"
    echo "$(date -u +%FT%TZ) ENTRY-VMDATA-20261217-ver END: $VM removed, appmenus dir removed, no dom0 change (boot_id $(cat /proc/sys/kernel/random/boot_id))" >> /root/e2e/SWAP.log
}
trap cleanup EXIT

log "dom0 root before: $(df -B1 --output=avail / | tail -1 | tr -d ' ') bytes free"
qvm-create --class AppVM --template "$TPL" --label red --property netvm= "$VM" || { log "create failed"; exit 1; }
timeout 180 qvm-start "$VM" || { log "start failed"; exit 1; }
log "qube $VM started: $(qvm-ls --raw-data --fields NAME,STATE,CLASS,TEMPLATE,NETVM "$VM")"

qvm-run -q -u root -p "$VM" 'mkdir -p /usr/local/etc/qubes-rpc && cat > /usr/local/etc/qubes-rpc/qubes.GetImageRGBA && chmod 755 /usr/local/etc/qubes-rpc/qubes.GetImageRGBA' <<'EOF'
#!/bin/sh
read -r _req
printf '2048 2048\n'
exec head -c 16777216 /dev/urandom
EOF
log "test qubes.GetImageRGBA installed in $VM"
log "menu-items before: $(qvm-features "$VM" menu-items 2>&1)"
log "appmenus dir before: $(du -sb "$APPDIR" 2>/dev/null | cut -f1) bytes"

t0=$(date +%s.%N)
qvm-run -u user -p "$VM" 'printf "%s\n" \
  "/usr/share/applications/ver1.desktop:Name=Ver One" \
  "/usr/share/applications/ver1.desktop:Icon=ver1" \
  "/usr/share/applications/ver2.desktop:Icon=ver2" \
  | qrexec-client-vm dom0 qubes.SyncAppMenus; echo "call1-rc=$?"'
t1=$(date +%s.%N)
log "call 1 elapsed: $(python3 -c "print(f'{$t1 - $t0:.3f} s')")"
log "after call 1 (with menu-items whitelist):"
du -sb "$APPDIR"/* 2>/dev/null
ls -la "$APPDIR/apps.tempicons" "$APPDIR/apps.templates" "$APPDIR/apps.icons" 2>/dev/null
file "$APPDIR/apps.tempicons/ver1.png" "$APPDIR/apps.tempicons/ver2.png" 2>/dev/null

t0=$(date +%s.%N)
qvm-run -u user -p "$VM" 'printf "%s\n" \
  "/usr/share/applications/ver3.desktop:Icon=ver3" \
  | qrexec-client-vm dom0 qubes.SyncAppMenus; echo "call2-rc=$?"'
t1=$(date +%s.%N)
log "call 2 elapsed: $(python3 -c "print(f'{$t1 - $t0:.3f} s')")"
log "after call 2 (ver1/ver2 dropped from input):"
du -sb "$APPDIR"/* 2>/dev/null
ls -la "$APPDIR/apps.tempicons" "$APPDIR/apps.templates" "$APPDIR/apps.icons" 2>/dev/null

qvm-features --unset "$VM" menu-items
log "menu-items after unset: $(qvm-features "$VM" menu-items 2>&1 || echo '(unset)')"
t0=$(date +%s.%N)
qvm-run -u user -p "$VM" 'printf "%s\n" \
  "/usr/share/applications/ver4.desktop:Icon=ver4" \
  | qrexec-client-vm dom0 qubes.SyncAppMenus; echo "call3-rc=$?"'
t1=$(date +%s.%N)
log "call 3 elapsed (no whitelist): $(python3 -c "print(f'{$t1 - $t0:.3f} s')")"
log "after call 3 (no whitelist - apps.icons tints every file in apps.tempicons):"
du -sb "$APPDIR"/* 2>/dev/null
ls -la "$APPDIR/apps.tempicons" "$APPDIR/apps.icons" "$APPDIR/apps.templates" 2>/dev/null

log "dom0 root after calls: $(df -B1 --output=avail / | tail -1 | tr -d ' ') bytes free"

log "=== N1 empirical check on shipped qrexec-client ==="
out_x=$(/usr/bin/qrexec-client -d "$VM" "-x:QUBESRPC qubes.GetDate dom0" 2>&1)
rc_x=$?
log "qrexec-client -x rc=$rc_x first_line=$(printf '%s\n' "$out_x" | head -2 | tr '\n' ' | ')"

marker="/tmp/n1-ver-probe-$$"
rm -f "$marker"
out_l=$(/usr/bin/qrexec-client -d "$VM" "-ltouch $marker :QUBESRPC qubes.GetDate dom0" 2>&1)
rc_l=$?
log "qrexec-client -l rc=$rc_l marker_exists=$([ -e "$marker" ] && echo YES || echo NO) first_line=$(printf '%s\n' "$out_l" | head -2 | tr '\n' ' | ')"
rm -f "$marker"
