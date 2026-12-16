#!/usr/bin/env bash
set -uo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
W=${WIN_QUBE:-win11}
B=${STORAGE_QUBE:-storage}
LD=$HERE/logs
mkdir -p "$LD"
LOG="$LD/run-${1:-ref}-resize.log"
exec > >(tee "$LOG") 2>&1

ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r'; }
wait_win() { for _ in $(seq 1 120); do qvm-run -u SYSTEM -p "$W" whoami >/dev/null 2>&1 && return 0; sleep 2; done; echo "$(ts) TIMEOUT qrexec $W"; return 1; }
rw_check() {
  wps "
\$h = [IO.File]::Open('\\\\.\\PhysicalDrive$1', [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::ReadWrite)
\$buf = [Text.Encoding]::ASCII.GetBytes(('$3-' * 600).Substring(0, 4096))
\$h.Seek($2, [IO.SeekOrigin]::Begin) | Out-Null
\$h.Write(\$buf, 0, 4096)
\$h.Flush()
\$rb = New-Object byte[] 4096
\$h.Seek($2, [IO.SeekOrigin]::Begin) | Out-Null
\$n = \$h.Read(\$rb, 0, 4096)
\$h.Close()
'WIN_RW_CHECK offset=$2 read_bytes=' + \$n + ' match=' + ([BitConverter]::ToString(\$buf) -eq [BitConverter]::ToString(\$rb))
"
}

echo "=== ${1:-ref} online resize (64 MiB to 96 MiB on a connected disk) $(ts) ==="
echo "HOST=$(hostname) BOOT_ID=$(cat /proc/sys/kernel/random/boot_id) KSM_RUN=$(cat /sys/kernel/mm/ksm/run)"
qvm-start --skip-if-running "$W"; wait_win || exit 1
wps "Get-ChildItem C:\\Windows\\System32\\drivers\\xenvbd.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash.ToLower() }"
qvm-start --skip-if-running "$B"
LOOP=$(qvm-run -u root -p "$B" "losetup -D; rm -f /home/user/resize.img; truncate -s 64M /home/user/resize.img; losetup -f --show /home/user/resize.img" | tail -1)
LOOP=${LOOP#/dev/}
echo "BACKEND_LOOP=$LOOP"
qvm-block attach "$W" "$B:$LOOP" || { echo "ATTACH_FAILED"; exit 1; }
WINID=$(xl domid "$W"); BLKID=$(xl domid "$B")
DEVID=$(xenstore-list "/local/domain/$BLKID/backend/vbd/$WINID" | tail -1)
BP="/local/domain/$BLKID/backend/vbd/$WINID/$DEVID"
for _ in $(seq 1 15); do [ "$(xenstore-read "$BP/state" 2>/dev/null || echo 0)" = "4" ] && break; sleep 1; done
echo "XS_BEFORE sector-size=$(xenstore-read "$BP/sector-size") sectors=$(xenstore-read "$BP/sectors") state=$(xenstore-read "$BP/state")"
DISK=""
for _ in $(seq 1 30); do DISK=$(wps "\$d=(Get-Disk | Where-Object Size -eq 67108864 | Select-Object -First 1); if (\$d) { 'DISKNUM=' + \$d.Number }" | sed -n 's/^DISKNUM=\([0-9][0-9]*\)$/\1/p' | tail -1); [ -n "$DISK" ] && break; sleep 2; done
echo "WINDOWS_DISK_NUMBER=$DISK"
[ -n "$DISK" ] || { echo "NO_WINDOWS_DISK"; exit 1; }
wps "Get-Disk -Number $DISK | ForEach-Object { 'WIN_DISK_BEFORE size=' + \$_.Size + ' logical_sector=' + \$_.LogicalSectorSize }"
rw_check "$DISK" 1048576 BEFORE-GROW

echo "--- $(ts) GROWING THE IMAGE IN THE STORAGE QUBE ---"
qvm-run -u root -p "$B" "truncate -s 96M /home/user/resize.img && losetup -c /dev/$LOOP && echo BACKEND_DEVICE_BYTES=\$(blockdev --getsize64 /dev/$LOOP)"
for _ in $(seq 1 20); do [ "$(xenstore-read "$BP/sectors")" = "196608" ] && break; sleep 1; done
echo "XS_AFTER sector-size=$(xenstore-read "$BP/sector-size") sectors=$(xenstore-read "$BP/sectors") state=$(xenstore-read "$BP/state")"
sleep 3
wps "Update-HostStorageCache; Get-Disk -Number $DISK | ForEach-Object { 'WIN_DISK_AFTER size=' + \$_.Size + ' logical_sector=' + \$_.LogicalSectorSize }"
rw_check "$DISK" 83886080 AFTER-GROW
qvm-run -u root -p "$B" "sync; python3 -c \"d=open('/home/user/resize.img','rb'); d.seek(83886080); got=d.read(4096); exp=(b'AFTER-GROW-'*600)[:4096]; print('BACKEND_VERIFY offset=83886080 match=', got==exp)\""
qvm-block detach "$W" "$B:$LOOP" 2>&1 || true
sleep 2
qvm-run -u root -p "$B" "losetup -d /dev/$LOOP" 2>&1 || true
echo "=== $(ts) RESIZE_DONE ==="
