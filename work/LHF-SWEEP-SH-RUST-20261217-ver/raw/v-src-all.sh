#!/bin/bash
# Source and manifest evidence for leads 2-9 (read-only, runs on aws)
set -u
D=/srv/qubes-lab/runs/completion-20261212/LHF-SWEEP-SH-RUST-20261217-ver/raw
F=/srv/qubes-lab/runs/completion-20261212/LHF-SWEEP-SH-RUST-20261217/raw
R=/srv/qubes-lab/repos
mkdir -p "$D"
hdr() { echo "== host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"; }
head_of() { echo "== $1 local HEAD: $(git -C "$R/$1" log -1 --format='%H %cI' 2>&1) branch: $(git -C "$R/$1" rev-parse --abbrev-ref HEAD 2>&1)"; }
remote_of() { echo "== $1 upstream $2: $(timeout 30 git ls-remote "$3" "refs/heads/$2" 2>&1)"; }

{ hdr
head_of securedrop-client
remote_of securedrop-client main https://github.com/freedomofpress/securedrop-client
echo "== Cargo.lock versions"; grep -A1 -E '^name = "(url|h2|tokio|reqwest)"$' "$R/securedrop-client/Cargo.lock"
echo "== proxy/src/main.rs 30-45 and 230-330"; sed -n '30,45p;230,330p' "$R/securedrop-client/proxy/src/main.rs" | cat -n
echo "== securedrop.Proxy rpc / policy files"; grep -rn "securedrop.Proxy" "$R/securedrop-client" --include=* -l 2>/dev/null | head
echo "== zod in app"; grep -n '"zod"' "$R/securedrop-client/app/package.json"; grep -n -E "^  zod@|/zod@" "$R/securedrop-client/app/pnpm-lock.yaml" | head
echo "== schemas.ts 60-95"; sed -n '60,95p' "$R/securedrop-client/app/src/schemas.ts" | cat -n
echo "== where schemas are parsed"; grep -rn "MetadataSchema" "$R/securedrop-client/app/src" | head -20
echo "== finder raw cargo-audit / osv lines for securedrop"; grep -l securedrop "$F"/cargo-audit/* "$F"/osv-scanner/* 2>/dev/null
} > "$D/lead2-6-securedrop-source.log" 2>&1

{ hdr
head_of qubes-vmm-xen-stubdom-linux
remote_of qubes-vmm-xen-stubdom-linux main https://github.com/QubesOS/qubes-vmm-xen-stubdom-linux
ls "$R/qubes-vmm-xen-stubdom-linux/checksums"
echo "== libusb/busybox in Makefiles"; grep -n -i -E "libusb|busybox" "$R/qubes-vmm-xen-stubdom-linux"/Makefile* | head -40
echo "== rootfs/init mount lines"; grep -n -E "mount|xvd" "$R/qubes-vmm-xen-stubdom-linux/rootfs/init" | head -40
echo "== qemu usb config"; grep -rn -i "usb" "$R/qubes-vmm-xen-stubdom-linux/qemu"/*.sh "$R/qubes-vmm-xen-stubdom-linux/rootfs" 2>/dev/null | head -30
echo "== busybox volumeid users"; grep -n -E "CONFIG_(VOLUMEID|BLKID|FINDFS|FEATURE_MOUNT_LABEL|TAR|CPIO|AWK|MDEV)=" "$R/qubes-vmm-xen-stubdom-linux/busybox/busybox.config"
} > "$D/lead3-stubdom-source.log" 2>&1

{ hdr
head_of rust-vmm-xen
for b in virtio-pvh main; do remote_of rust-vmm-xen $b https://github.com/QubesOS/rust-vmm-xen; done
remote_of rust-vmm/xen main https://github.com/rust-vmm/xen
echo "== branches in clone"; git -C "$R/rust-vmm-xen" branch -a | head
echo "== xen-ioctls/src/xfm/xfm.rs 60-260"; sed -n '60,260p' "$R/rust-vmm-xen/xen-ioctls/src/xfm/xfm.rs" | cat -n | sed 's/^/L+59 /'
} > "$D/lead4-rust-vmm-xen-source.log" 2>&1

{ hdr
head_of qubes-vhost-frontend
for b in xenbus main; do remote_of qubes-vhost-frontend $b https://github.com/QubesOS/qubes-vhost-frontend; done
echo "== src/xfm.rs"; cat -n "$R/qubes-vhost-frontend/src/xfm.rs"
echo "== src/xec.rs 30-70"; sed -n '30,70p' "$R/qubes-vhost-frontend/src/xec.rs" | cat -n
} > "$D/lead5-vhost-frontend-source.log" 2>&1

{ hdr
head_of qubes-notification-proxy
remote_of qubes-notification-proxy main https://github.com/QubesOS/qubes-notification-proxy
echo "== lockfiles"; find "$R/qubes-notification-proxy" -name Cargo.lock -o -name '*.spec*' -o -name PKGBUILD* | grep -v /target/
echo "== archlinux packaging uses lock?"; ls "$R/qubes-notification-proxy/archlinux"; grep -n -i -E "cargo|lock" "$R/qubes-notification-proxy/archlinux"/PKGBUILD* 2>/dev/null
echo "== which side runs on arch: server or client"; grep -n -E "bin|server|client" "$R/qubes-notification-proxy/archlinux"/PKGBUILD* 2>/dev/null | head -20
echo "== rpm spec cargo"; grep -n -i -E "cargo|vendor|BuildRequires" "$R/qubes-notification-proxy"/rpm_spec/* 2>/dev/null | head -20
echo "== bincode use"; grep -rn "bincode" "$R/qubes-notification-proxy/src" | head
} > "$D/lead7-notification-proxy-source.log" 2>&1

{ hdr
head_of qubes-system76-firmware
remote_of qubes-system76-firmware master https://github.com/QubesOS/qubes-system76-firmware
echo "== builder configs mentioning it"; grep -rln "system76" "$R/qubes-builderv2/example-configs" 2>&1 | head
echo "== other repos mentioning system76-firmware"; grep -rl --include='*.yml' --include='*.spec*' --include='*.conf' "system76-firmware" "$R"/qubes-builderv2 "$R"/qubes-release* 2>/dev/null | head
echo "== last commits"; git -C "$R/qubes-system76-firmware" log -n 5 --format='%h %cI %an %s'
echo "== src/util.rs"; sed -n '20,50p' "$R/qubes-system76-firmware/src/util.rs" | cat -n
} > "$D/lead8-system76-source.log" 2>&1

{ hdr
head_of tfc
remote_of maqp/tfc master https://github.com/maqp/tfc
echo "== requirements pins"; grep -n -E "cryptography|urllib3|certifi|idna" "$R/tfc/install"/requirements*.txt
echo "== cryptography imports"; grep -rn "from cryptography" "$R/tfc/src" | head -20
echo "== last commits"; git -C "$R/tfc" log -n 3 --format='%h %cI %s'
} > "$D/lead9-tfc-source.log" 2>&1

{ hdr
S=/srv/qubes-lab/tracker/docs/submissions.md
echo "== submissions.md: $(stat -c '%y' $S 2>&1)"
for k in udev-block-add-change refresh_another securedrop-client "securedrop-proxy" zod stubdom-linux libusb busybox rust-vmm-xen vhost-frontend notification-proxy system76 tfc; do
  echo "-- $k: $(grep -ci -- "$k" $S 2>/dev/null)"; grep -i -- "$k" $S 2>/dev/null | head -5
done
echo "== judge queue / held"; for k in udev-block refresh_another libusb retry_paged zod url@ system76 tfc; do echo "-- $k"; grep -rli -- "$k" /srv/qubes-lab/tracker/ops/judge-queue /srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE 2>/dev/null | head -5; done
} > "$D/dup-check.log" 2>&1
ls -la "$D"
