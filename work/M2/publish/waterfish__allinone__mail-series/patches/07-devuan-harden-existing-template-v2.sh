#!/bin/sh
# Step-by-step in-place hardening script for an existing Devuan 6 (Excalibur)
# Qubes TemplateVM built from waterfish/allinone R4.3-0.0.7.
# Run as root inside the Devuan TemplateVM before using derived qubes as
# AppVMs, sys-firewall, or sys-usb.
set -eu

if [ "$(id -u)" -ne 0 ]; then
    echo "Run as root inside the Devuan TemplateVM." >&2
    exit 1
fi

echo "[1/9] Locking default 'devuan' passwords on root and user..."
passwd -l root
passwd -l user

echo "[2/9] Switching APT sources to HTTPS Devuan mirror (same mirror the template ships with) with -security and -updates..."
cat > /etc/apt/sources.list << 'APT_EOF'
deb https://mirrors.dotsrc.org/devuan/merged excalibur main non-free-firmware
deb https://mirrors.dotsrc.org/devuan/merged excalibur-security main non-free-firmware
deb https://mirrors.dotsrc.org/devuan/merged excalibur-updates main non-free-firmware
APT_EOF

echo "[3/9] Cleaning baked machine-id and random-seed..."
rm -f /var/lib/dbus/machine-id /var/lib/urandom/random-seed /var/lib/systemd/random-seed
if [ -f /etc/machine-id ] && [ ! -L /etc/machine-id ]; then
    : > /etc/machine-id
fi

echo "[4/9] Hardening /etc/fstab (/dev/xvdb /rw nodev and /rw/home nosuid,nodev)..."
if [ -f /etc/fstab ]; then
    sed -i 's|^/dev/xvdb[[:space:]]\+/rw[[:space:]]\+auto[[:space:]]\+noauto,defaults,discard[[:space:]]|/dev/xvdb		/rw			auto	noauto,defaults,discard,nodev	|' /etc/fstab
    sed -i 's|^/rw/home[[:space:]]\+/home[[:space:]]\+none[[:space:]]\+noauto,bind,defaults[[:space:]]|/rw/home /home none noauto,bind,defaults,nosuid,nodev |' /etc/fstab
fi

echo "[5/9] Fixing OpenRC runlevels (enable core services + eudev; disable stock tinyproxy & bare qubes-input-sender)..."
rc-update add eudev sysinit 2>/dev/null || true
rc-update add procps sysinit 2>/dev/null || true
for svc in qubes-db xendriverdomain qubes-meminfo-writer qubes-qrexec-agent qubes-sysinit qubes-core-early qubes-core qubes-gui-agent qubes-updates-proxy-forwarder; do
    if [ -x "/etc/init.d/$svc" ]; then
        rc-update add "$svc" default 2>/dev/null || true
    fi
done
rc-service tinyproxy stop 2>/dev/null || true
rc-update -a del tinyproxy 2>/dev/null || true
rc-update -a del qubes-input-sender 2>/dev/null || true

echo "[6/9] Fixing qubes-core-early (/rw mount + bind-dirs order) and qubes-updates-proxy-forwarder port-8082 hijack..."
if [ -f /etc/init.d/qubes-core-early ] && ! grep -q "bind-dirs.sh" /etc/init.d/qubes-core-early; then
    cat > /etc/init.d/qubes-core-early << 'EARLY_EOF'
#!/sbin/openrc-run
name=$RC_SVCNAME
error_log=/var/log/qubes/$RC_SVCNAME.log

depend() {
    need qubes-sysinit qubes-db
    before qubes-core qubes-gui-agent
}

start_pre() {
    checkpath --directory --owner root:root --mode 0775 /var/lib/qubes /var/log/qubes
    checkpath --directory --owner root:root --mode 0700 /run/xen
}

start() {
    if [ -w /sys/kernel/mm/transparent_hugepage/enabled ]; then
        echo "madvise" > /sys/kernel/mm/transparent_hugepage/enabled || true
    fi
    /usr/lib/qubes/init/resize-rootfs-if-needed.sh 2>&1 | tee -a "$error_log"
    /usr/lib/qubes/init/mount-dirs.sh 2>&1 | tee -a "$error_log"
    /usr/lib/qubes/init/bind-dirs.sh 2>&1 | tee -a "$error_log"
    /usr/lib/qubes/init/qubes-early-vm-config.sh 2>&1 | tee -a "$error_log"
    /usr/lib/qubes/init/qubes-random-seed.sh 2>&1 | tee -a "$error_log"
}

stop() {
    /usr/lib/qubes/init/bind-dirs.sh umount >/dev/null 2>&1 || true
    return 0
}
EARLY_EOF
    chmod 0755 /etc/init.d/qubes-core-early
fi

if [ -f /etc/init.d/qubes-updates-proxy-forwarder ]; then
    cat > /etc/init.d/qubes-updates-proxy-forwarder << 'FWD_EOF'
#!/sbin/openrc-run
name=$RC_SVCNAME
description="Qubes updates proxy forwarder"
command="/usr/bin/socat"
command_args="TCP-LISTEN:8082,reuseaddr,fork,bind=127.0.0.1 EXEC:'/usr/bin/qrexec-client-vm @default qubes.UpdatesProxy'"
pidfile="/run/qubes/$RC_SVCNAME.pid"
output_log="/var/log/qubes/$RC_SVCNAME.log"
error_log="/var/log/qubes/$RC_SVCNAME.err"

depend() {
    need qubes-sysinit qubes-qrexec-agent
    after qubes-updates-proxy
}

start() {
    if [ ! -e /var/run/qubes-service/updates-proxy-setup ] || [ -e /var/run/qubes-service/qubes-updates-proxy ]; then
        return 0
    fi
    checkpath --directory --owner root:qubes --mode 0775 /run/qubes /var/run/qubes
    checkpath --directory --owner root:root --mode 0775 /var/log/qubes
    ebegin "Starting $description"
    eval start-stop-daemon --start --background --make-pidfile --pidfile '"$pidfile"' \
        --stdout '"$output_log"' --stderr '"$error_log"' --exec '"$command"' -- $command_args
    eend $?
}

stop() {
    [ -f "$pidfile" ] || return 0
    ebegin "Stopping $description"
    start-stop-daemon --stop --pidfile "$pidfile"
    eend $?
}
FWD_EOF
    chmod 0755 /etc/init.d/qubes-updates-proxy-forwarder
fi

echo "[7/9] Fixing sys-firewall fail-open ordering, qubes-setup-dnat-to-ns comma bug, qubes-iptables IPv6-disabled check, and tinyproxy PID dir..."
if [ -f /usr/lib/qubes/qubes-setup-dnat-to-ns ]; then
    sed -i 's/"qubes-firewall"$/"qubes-firewall",/' /usr/lib/qubes/qubes-setup-dnat-to-ns
fi
if [ -f /usr/lib/qubes/init/qubes-iptables ]; then
    sed -i 's/\[ "\$ipt" = "ip6tables" \]/[ "$ipt" = "ipv6" ]/' /usr/lib/qubes/init/qubes-iptables
fi
for nft_f in /etc/qubes/qubes-ipv4.nft /etc/qubes/qubes-ipv6.nft; do
    if [ -f "$nft_f" ] && ! grep -q "iifgroup 1 counter drop" "$nft_f"; then
        sed -i '/oifgroup 2 counter drop/a\      iifgroup 1 counter drop' "$nft_f"
    fi
done
if [ -f /etc/init.d/qubes-updates-proxy ] && ! grep -q "/run/tinyproxy-updates" /etc/init.d/qubes-updates-proxy; then
    sed -i '/start_pre() {/a\    checkpath --directory --owner tinyproxy:tinyproxy --mode 0755 /run/tinyproxy-updates' /etc/init.d/qubes-updates-proxy
fi
if [ -f /etc/init.d/qubes-network ] && ! grep -q "fail-closed" /etc/init.d/qubes-network; then
    sed -i '/start_pre() {/a\    if [ -e /var/run/qubes-service/qubes-firewall ] \&\& ! /usr/sbin/nft list table ip qubes-firewall >/dev/null 2>\&1; then eerror "qubes-firewall missing (fail-closed)"; return 1; fi' /etc/init.d/qubes-network
fi
for s in qubes-antispoof qubes-iptables qubes-firewall qubes-network qubes-network-uplink qubes-updates-proxy; do
    if [ -f "/etc/init.d/$s" ] && ! grep -q "qubes-sysinit" "/etc/init.d/$s"; then
        sed -i '/depend() {/a\    need qubes-sysinit' "/etc/init.d/$s"
    fi
done

echo "[8/9] Fixing pipewireset.sh root /bin/sh bug and Split-GPG /var/run/qubes-gpg-split..."
if [ -f /etc/profile.d/pipewireset.sh ]; then
    cat > /etc/profile.d/pipewireset.sh << 'PW_EOF'
if [ "$(id -u)" != "0" ] && [ -z "${XDG_RUNTIME_DIR:-}" ]; then
    if [ -d "/run/user/$(id -u)" ] && [ -O "/run/user/$(id -u)" ]; then
        export XDG_RUNTIME_DIR="/run/user/$(id -u)"
    fi
fi
PW_EOF
fi
if [ -f /etc/qubes-rpc/qubes.Gpg ] && ! grep -q "mkdir -p" /etc/qubes-rpc/qubes.Gpg; then
    sed -i '/^stat_file=/i mkdir -p -m 0775 /var/run/qubes-gpg-split 2>/dev/null || true' /etc/qubes-rpc/qubes.Gpg
fi

echo "[9/9] Fixing OpenRC Qubes RPC WaitFor* scripts..."
for rpc in /etc/qubes-rpc/qubes.WaitForRunningSystem /etc/qubes-rpc/qubes.WaitForSession; do
    if [ -f "$rpc" ]; then
        sed -i 's|^\([[:space:]]*\)systemctl |\1command -v systemctl >/dev/null 2>\&1 \&\& [ -d /run/systemd/system ] \&\& systemctl |' "$rpc"
    fi
done

echo "Hardening complete. Run 'apt-get update && apt-get dist-upgrade' and rebuild outdated Qubes .debs from latest signed tags."
