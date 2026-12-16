#!/bin/bash
# run-pr20.sh <tag>: qubes.OpenURL requests from e2e-rcaw-mgmt to e2e-rcaw-win; after each request the processes it started
# are listed and ended, so each line shows what that request did. Ends with a full-screen capture.
T=$1; D=/root/e2e/RESUBMIT-CODE-core-agent-windows; R=$D/runs/pr20-$T; rm -rf $R; mkdir -p $R/p
exec > >(tee $R/run.log) 2>&1
W() { bash $D/wrun.sh "$@" | grep -v -E '^(Microsoft Windows|\(c\) Microsoft|C:\\Windows\\System32>|<Objs|$)'; }
echo "=== pr20 $T $(date -u +%FT%TZ) dom0 boot_id=$(cat /proc/sys/kernel/random/boot_id)"
bash $D/guistart.sh >/dev/null
W SYSTEM $D/ps/procs.ps1 kill | grep -E 'killed'
W SYSTEM $D/ps/hash.ps1 | grep -E 'sha256'
long4096="https://www.qubes-os.org/$(head -c 4071 /dev/zero | tr '\0' a)"
long4097="${long4096}a"
i=0
add() { i=$((i + 1)); printf -- "$2" > $R/p/$(printf %02d $i); echo "$1" > $R/p/$(printf %02d $i).name; }
add "https URL + LF" 'https://www.qubes-os.org/doc/\n'
add "http URL, no line end" 'http://example.com/'
add "ftp URL + CRLF" 'ftp://ftp.example.com/pub/\r\n'
add "uppercase scheme + LF" 'HTTPS://WWW.QUBES-OS.ORG/NEWS/\n'
add "two lines, the second a local path" 'https://www.qubes-os.org/intro/\nC:\\Windows\\System32\\calc.exe\n'
add "4096-byte https URL + LF" "${long4096}\\n"
add "4096-byte https URL + CRLF" "${long4096}\\r\\n"
add "empty request" ''
add "LF only" '\n'
add "4097-byte https URL + LF" "${long4097}\\n"
add "4096-byte https URL + bare CR at EOF" "${long4096}\\r"
add "https URL + bare CR at EOF" 'https://www.qubes-os.org/a\r'
add "https URL, NUL, local path" 'https://www.qubes-os.org/\0C:\\Windows\\System32\\calc.exe'
add "https URL with a bare CR" 'https://www.qubes-os.org/a\rb\n'
add "https URL + quote + extra argument + NUL" 'https://www.qubes-os.org/" --new-window\0'
add "https URL with a space" 'https://www.qubes-os.org/a b\n'
add "https URL with a backslash" 'https://www.qubes-os.org/a\\b\n'
add "https URL with non-ASCII bytes" 'https://www.qubes-os.org/\303\251\n'
add "file:// URL of calc.exe" 'file:///C:/Windows/System32/calc.exe'
add "file:// URL of calc.exe + NUL" 'file:///C:/Windows/System32/calc.exe\0'
add "local path of calc.exe + NUL" 'C:\\Windows\\System32\\calc.exe\0'
add "local path of cmd.exe + NUL" 'C:\\Windows\\System32\\cmd.exe\0'
qvm-run -q --pass-io e2e-rcaw-mgmt 'rm -rf p20 && mkdir p20'
for f in $R/p/[0-9][0-9]; do qvm-run -q --pass-io e2e-rcaw-mgmt "cat > p20/$(basename $f)" < $f; done
echo "--- e2e-rcaw-mgmt: qvm-open-in-vm e2e-rcaw-win https://www.qubes-os.org/ (normal use)"
qvm-run -q --pass-io e2e-rcaw-mgmt 's=$(date +%s%N); timeout 60 qvm-open-in-vm e2e-rcaw-win https://www.qubes-os.org/; rc=$?; echo "   qvm-open-in-vm exit code: $rc after $(( ($(date +%s%N) - s) / 1000000 )) ms"'
sleep 4
W SYSTEM $D/ps/procs.ps1 kill | grep -E 'pid=|marker' | cut -c1-200
for f in $R/p/[0-9][0-9]; do
  n=$(basename $f)
  echo "-- $n $(cat $f.name) ($(stat -c %s $f) bytes, first bytes: $(head -c 60 $f | od -An -c | tr -s ' ' | head -2 | tr '\n' ' '))"
  qvm-run -q --pass-io e2e-rcaw-mgmt "s=\$(date +%s%N); timeout 60 qrexec-client-vm e2e-rcaw-win qubes.OpenURL < p20/$n; rc=\$?; echo \"   qrexec-client-vm exit code: \$rc after \$(( (\$(date +%s%N) - s) / 1000000 )) ms\""
  sleep 4
  W SYSTEM $D/ps/procs.ps1 kill | grep -E 'pid=|marker' | cut -c1-200
done
echo "--- the qube still answers: $(timeout 30 qvm-run -u SYSTEM -p e2e-rcaw-win 'cmd /c echo qrexec-ok' < /dev/null 2>&1 | tr -d '\r' | grep -c qrexec-ok)"
flock -w 900 /root/e2e/LOCK.display bash $D/shot.sh $R/screen.png
echo "=== done $(date -u +%FT%TZ)"
