#!/usr/bin/env bash
set -euo pipefail
HERE=$(cd "$(dirname "$0")" && pwd)
W=${WIN_QUBE:-win11}
B=${STORAGE_QUBE:-storage}
LD=$HERE/logs
mkdir -p "$LD"
LOG="$LD/run-${1:-ref}-regression.log"
exec > >(tee "$LOG") 2>&1

ts() { date -u +%FT%TZ; }
enc() { printf '%s' "$1" | iconv -f UTF-8 -t UTF-16LE | base64 -w0; }
wps() { qvm-run -u SYSTEM -p "$W" "powershell -NoProfile -NonInteractive -ExecutionPolicy Bypass -OutputFormat Text -EncodedCommand $(enc "\$ProgressPreference='SilentlyContinue'; $1")" 2>&1 | tr -d '\r'; }

echo "=== ${1:-ref} regression (genuine 4096B-sector & 512B-sector disks) $(ts) ==="
echo "HOST=$(hostname) BOOT_ID=$(cat /proc/sys/kernel/random/boot_id) KSM_RUN=$(cat /sys/kernel/mm/ksm/run)"
wps "Get-ChildItem C:\Windows\System32\drivers\xenvbd.sys | ForEach-Object { 'DRIVER ' + \$_.Name + ' ver=' + \$_.VersionInfo.FileVersion + ' sha256=' + (Get-FileHash \$_.FullName).Hash.ToLower() }"

for SEC in 4096 512; do
  echo "=== $(ts) TESTING INITIAL sector-size=$SEC ==="
  qvm-shutdown --wait "$B" 2>&1 || true
  qvm-start --skip-if-running "$B"
  LOOP=$(qvm-run -u root -p "$B" "losetup -D; rm -f /home/user/reg-${SEC}.img; truncate -s 64M /home/user/reg-${SEC}.img; losetup -b ${SEC} -f --show /home/user/reg-${SEC}.img" | tail -1)
  LOOP=${LOOP#/dev/}
  echo "BACKEND_LOOP=$LOOP sector=$SEC"
  qvm-block attach "$W" "$B:$LOOP"
  WINID=$(xl domid "$W"); BLKID=$(xl domid "$B")
  DEVID=$(xenstore-list "/local/domain/$BLKID/backend/vbd/$WINID" | tail -1)
  BP="/local/domain/$BLKID/backend/vbd/$WINID/$DEVID"
  for _ in $(seq 1 15); do [ "$(xenstore-read "$BP/state" 2>/dev/null || echo 0)" = "4" ] && break; sleep 1; done
  echo "XS sector-size=$(xenstore-read "$BP/sector-size") sectors=$(xenstore-read "$BP/sectors") state=$(xenstore-read "$BP/state")"
  DISK=""
  for _ in $(seq 1 30); do DISK=$(wps "\$d=(Get-Disk | Where-Object Size -eq 67108864 | Select-Object -First 1); if (\$d) { 'DISKNUM=' + \$d.Number }" | sed -n 's/^DISKNUM=\([0-9][0-9]*\)$/\1/p' | tail -1); [ -n "$DISK" ] && break; sleep 2; done
  echo "WINDOWS_DISK_NUMBER=$DISK"
  [ -n "$DISK" ] || { echo "NO_DISK_$SEC"; exit 1; }
  wps "Get-Disk -Number $DISK | Format-List Number,FriendlyName,Size,LogicalSectorSize,PhysicalSectorSize | Out-String"
  wps "
\$h = [IO.File]::Open('\\\\.\\PhysicalDrive$DISK', [IO.FileMode]::Open, [IO.FileAccess]::ReadWrite, [IO.FileShare]::ReadWrite)
\$buf = [Text.Encoding]::ASCII.GetBytes(('REG-OK-SEC-$SEC-' * 300).Substring(0, 4096))
\$h.Seek(4096, [IO.SeekOrigin]::Begin) | Out-Null
\$h.Write(\$buf, 0, 4096)
\$h.Flush()
\$rb = New-Object byte[] 4096
\$h.Seek(4096, [IO.SeekOrigin]::Begin) | Out-Null
\$n = \$h.Read(\$rb, 0, 4096)
\$h.Close()
\$eq = ([BitConverter]::ToString(\$buf) -eq [BitConverter]::ToString(\$rb))
'WIN_RW_CHECK sector=$SEC read_bytes=' + \$n + ' match=' + \$eq
"
  qvm-run -u root -p "$B" "blockdev --flushbufs /dev/$LOOP 2>/dev/null || true; sync; python3 -c \"d=open('/home/user/reg-${SEC}.img','rb').read(8192); exp=(b'REG-OK-SEC-${SEC}-'*300)[:4096]; print('BACKEND_VERIFY sector=${SEC} match=', d[4096:8192]==exp, 'head_zero=', all(b==0 for b in d[:4096]))\""
  qvm-block detach "$W" "$B:$LOOP"
  sleep 2
  qvm-run -u root -p "$B" "losetup -d /dev/$LOOP" || true
done

echo "=== $(ts) SYSTEM DISK C: + QREXEC SANITY ==="
wps "Set-Content C:\sgtest\reg_c_check.txt 'REG_C_OK'; Get-Content C:\sgtest\reg_c_check.txt; Remove-Item C:\sgtest\reg_c_check.txt -Force"
echo "=== $(ts) REGRESSION_DONE ==="
