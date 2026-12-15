#!/bin/bash
# Finding 1, end to end on a dom0 installed from the official R4.3.2 ISO:
# the UpdateVM pushes a package to dom0 through the real qubes.ReceiveUpdates
# service, three times:
#   unsigned  the package with its signature removed (control)
#   otherkey  the package re-signed with a throwaway key that dom0 does not trust (control)
#   signed    the package as published, signed with the
#             "Qubes OS Devel Host Packages Signing Key"
# Nothing is installed.  The update cache is emptied again at the end.
set -u
D=/root/completion-20261212/EXP-U9
P=qubes-release-notes-4.4-0.1.9.fc41.noarch.rpm
U=/var/lib/qubes/updates
cd "$D" || exit 1
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
cat /etc/qubes-release
rpm -q qubes-release qubes-release-notes anaconda-core qubes-core-dom0-linux rpm
UVM=$(qubes-prefs updatevm)
echo "updatevm=$UVM"
[ -n "$UVM" ] || { echo "no updatevm"; exit 1; }
if pgrep -f "qubes-dom0-update|qubes-receive-updates" >/dev/null; then echo "an update is running, not touching the cache"; exit 1; fi
if [ -e "$U/rpm" ] || [ -e "$U/repodata" ]; then echo "update cache not empty, not touching it"; ls -la "$U"; exit 1; fi
echo
echo "### dom0 RPM keyring"
rpm -q gpg-pubkey --qf '%{VERSION}-%{RELEASE}  %{SUMMARY}\n'
echo
echo "### copy both packages into the UpdateVM"
# the shared lab is slow: retry until the qube answers
for try in 1 2 3 4 5 6; do
  qvm-run --no-gui --pass-io "$UVM" 'mkdir -p /tmp/exp-u9/unsigned /tmp/exp-u9/otherkey /tmp/exp-u9/signed && echo ready' </dev/null 2>/dev/null | grep -q ready && break
  sleep 20
done
for run in unsigned otherkey signed; do
  for try in 1 2 3 4 5 6; do
    qvm-run --no-gui --pass-io "$UVM" "cat > /tmp/exp-u9/$run/$P && echo copied" < "$D/$run/$P" 2>/dev/null | grep -q copied && break
    sleep 20
  done
done
n=$(qvm-run --no-gui --pass-io "$UVM" 'ls /tmp/exp-u9/*/*.rpm | wc -l' </dev/null 2>/dev/null)
[ "$n" = 3 ] || { echo "could not copy the packages into $UVM (got ${n:-0} of 3), stopping"; exit 1; }
qvm-run --no-gui --pass-io "$UVM" 'cd /tmp/exp-u9 && sha256sum */*.rpm' </dev/null
qvm-run --no-gui --pass-io "$UVM" 'cd /tmp/exp-u9 && for f in */*.rpm; do rpm -qp --nosignature --qf "$f  signed: %{RSAHEADER:pgpsig}%{DSAHEADER:pgpsig}\\n" $f; done' </dev/null
echo
for run in unsigned otherkey signed; do
  echo "### run: $run -- in $UVM: qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/exp-u9/$run/$P"
  qvm-run --no-gui --pass-io "$UVM" "/usr/lib/qubes/qrexec-client-vm dom0 qubes.ReceiveUpdates /usr/lib/qubes/qfile-agent /tmp/exp-u9/$run/$P; echo \"exit status in UpdateVM: \$?\"" </dev/null 2>&1
  echo "--- dom0: $U after the call"
  ls -la "$U" "$U/rpm" 2>&1
  if [ -e "$U/errors" ]; then echo "--- dom0: $U/errors"; cat "$U/errors"; fi
  echo
done
echo "### dom0: the accepted file"
sha256sum "$U/rpm/$P"
rpm -qp --qf '%{NEVRA}  signed: %{RSAHEADER:pgpsig}%{DSAHEADER:pgpsig}\n' "$U/rpm/$P" 2>&1
echo
echo "### dom0: what the next update would do (preview only, answered no)"
timeout 120 dnf --assumeno upgrade 2>&1 | grep -v '^$' | head -30
echo
echo "### clean up"
rm -f -- "$U/rpm/$P"
rmdir -- "$U/rpm"
rm -rf -- "$U/repodata"
rm -f -- "$U/errors"
qvm-run --no-gui --pass-io "$UVM" 'rm -rf /tmp/exp-u9' </dev/null
ls -la "$U"
rpm -q qubes-release qubes-release-notes
