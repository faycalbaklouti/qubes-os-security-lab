#!/bin/sh
set -u
D=/srv/qubes-lab/runs/EXP-U56-ver/bochs
S=$D/scripts
chmod +x "$S"/*.sh
echo "=== DOM0-VICTIM -> UNPRIVILEGED PV DOMU BOCHS MATRIX ($(date -u +%FT%TZ)) ==="
cat <<'EOF' | xargs -P 4 -L 1 sh -c 'sh "$0" "$1" "$2" "$3" "$4" "$5" "$6"' "$S/bochs_run_multidom.sh"
dom0v2 4.22.0-stock 1 900 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v2 4.22.0-fixed 1 900 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v2 4.22.0-reverted 1 900 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v2 4.22.0-stock 0 900 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
dom0v2 4.22.0-r44dev 1 900 dom0v-initramfs.cpio.gz U56VER-DOM0V-END
EOF
echo "DOM0V2-MATRIX-DONE ($(date -u +%FT%TZ))"
