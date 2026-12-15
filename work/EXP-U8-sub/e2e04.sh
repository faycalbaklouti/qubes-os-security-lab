#!/bin/bash
# EXP-U8-sub: live check of truncated uncompressed backups on Qubes OS 4.3.2 dom0.
# Runs qvm-backup-restore from: the installed 4.3.36 RPM, and source trees of
# main 9bd168a0, PR #545 head c2630ee, PR #545 + incremental fix.
# Run as root in dom0; restore commands run as the dom0 user.
set -u
W=/var/tmp/e2e-u8sub
U=user
VM=e2e-u8sub-vm
cd $W || exit 1
echo "# host: $(hostname) boot_id: $(cat /proc/sys/kernel/random/boot_id) date: $(date -u +%FT%TZ)"
echo "# $(rpm -q qubes-core-admin-client python3-qubesadmin qubes-core-dom0 | tr '\n' ' ')"
echo "# rpm -V qubes-core-admin-client python3-qubesadmin: '$(rpm -V qubes-core-admin-client python3-qubesadmin)'"
echo "# xen: $(xl info | awk '/xen_version/{print $3}') kernel: $(uname -r)"
echo "# nested lab (KVM, KSM on at L0)"
printf 'e2e-u8sub-pass\n' > $W/pass; chown $U $W/pass
chmod 1777 $W
asuser() { runuser -u $U -- env HOME=/home/$U "$@"; }

echo; echo "## setup: dom0 home gets a 150 MiB file so dom0-home spans two 100 MiB chunks"
asuser mkdir -p /home/$U/e2e-u8sub-data
asuser dd if=/dev/urandom of=/home/$U/e2e-u8sub-data/blob bs=1M count=150 status=none
H_DOM0=$(sha256sum /home/$U/e2e-u8sub-data/blob | cut -d' ' -f1)
echo "dom0 blob sha256 $H_DOM0"

echo; echo "## setup: throwaway qube $VM with a 150 MiB file in its private volume"
qvm-create -q -t debian-13-xfce -l red $VM
qvm-prefs $VM qrexec_timeout 600
qvm-start -q $VM
qvm-run -q -p $VM 'dd if=/dev/urandom of=/home/user/blob bs=1M count=150 status=none; sync; sha256sum /home/user/blob'
qvm-shutdown -q --wait $VM

echo; echo "## backups (uncompressed)"
echo '$ qvm-backup --no-compress -p pass -y dom0.bk dom0'
asuser qvm-backup --no-compress -p $W/pass -y $W/dom0.bk dom0 2>&1 | tail -2
echo "\$ qvm-backup --no-compress -p pass -y vm.bk $VM"
asuser qvm-backup --no-compress -p $W/pass -y $W/vm.bk $VM 2>&1 | tail -2
# A Qubes backup is a series of concatenated tar archives (tar -i to list).
# Rebuild each backup as one tar with the same members in the same order,
# leaving out the second data chunk.
trunc() { # src dst pattern
  local d=$W/x; rm -rf $d; mkdir $d
  tar -xif $W/$1 -C $d
  local m; m=$(tar -tif $W/$1)
  echo "$m" | sed 's/^/    /'
  tar -cf $W/$2 -C $d $(echo "$m" | grep -v "$3")
  echo "  $2 drops: $(echo "$m" | grep "$3")"
  rm -rf $d
}
echo "\$ tar -tif dom0.bk"; trunc dom0.bk dom0-trunc.bk 'dom0-home/.*\.001\.enc$'
echo "\$ tar -tif vm.bk"; trunc vm.bk vm-trunc.bk 'private\.img\.001\.enc$'
echo "control: the same repacking with nothing dropped"; trunc dom0.bk dom0-repacked.bk '^NOTHING$' >/dev/null; trunc vm.bk vm-repacked.bk '^NOTHING$' >/dev/null
chown $U $W/*.bk

run_restore() { # label tree backup extra...
  local label=$1 tree=$2 bk=$3; shift 3
  local out rc
  if [ "$tree" = rpm ]; then
    out=$(echo y | asuser timeout 900 qvm-backup-restore -p $W/pass "$@" $W/$bk 2>&1); rc=$?
  else
    out=$(echo y | asuser env PYTHONPATH=$W/trees/$tree timeout 900 python3 -m qubesadmin.tools.qvm_backup_restore -p $W/pass "$@" $W/$bk 2>&1); rc=$?
  fi
  echo "[$label] $bk exit=$rc"
  echo "$out" | grep -E 'error|ERROR|Failed|Done|Restoring|size' | grep -v '^\s*$' | tail -6 | sed 's/^/    /'
}

for t in rpm main pr545 pr545-plus; do
  echo; echo "## $t"
  run_restore $t $t dom0-trunc.bk
  run_restore $t $t vm-trunc.bk --rename-conflicting
  # what came back
  for d in /home/$U/home-restore-*; do
    [ -d "$d" ] || continue
    f=$(find $d -path "*e2e-u8sub-data/blob" | head -1)
    if [ -n "$f" ] && [ -f "$f" ]; then echo "    restored dom0 blob: $(stat -c %s $f) bytes sha256 $(sha256sum $f | cut -c1-16) (original $H_DOM0)" | cut -c1-200; else echo "    restored dom0 blob: missing"; fi
    rm -rf "$d"
  done
  for q in $(qvm-ls --raw-list | grep "^${VM}-[0-9]"); do
    echo "    restored qube $q private volume usage: $(qvm-volume info $q:private usage 2>&1)"
    qvm-remove -q -f $q
  done
done

echo; echo "## regression: honest (complete) backups with PR #545 + incremental"
run_restore pr545-plus pr545-plus dom0.bk
for d in /home/$U/home-restore-*; do f=$(find $d -path "*e2e-u8sub-data/blob" | head -1); echo "    restored dom0 blob sha256 $(sha256sum $f | cut -d' ' -f1) match=$([ "$(sha256sum $f | cut -d' ' -f1)" = "$H_DOM0" ] && echo yes || echo no)"; rm -rf "$d"; done
run_restore pr545-plus pr545-plus vm.bk --rename-conflicting
for q in $(qvm-ls --raw-list | grep "^${VM}-[0-9]"); do
  qvm-start -q $q; echo "    $q: $(qvm-run -q -p $q 'sha256sum /home/user/blob')"; qvm-shutdown -q --wait $q; qvm-remove -q -f $q
done
for t in rpm pr545-plus; do run_restore $t-repacked $t dom0-repacked.bk; for d in /home/$U/home-restore-*; do f=$(find $d -path "*e2e-u8sub-data/blob" | head -1); echo "    restored dom0 blob match=$([ -n "$f" ] && [ "$(sha256sum $f | cut -d' ' -f1)" = "$H_DOM0" ] && echo yes || echo no)"; rm -rf "$d"; done; done
run_restore pr545-plus-verify pr545-plus vm.bk --verify-only
run_restore pr545-plus-verify pr545-plus dom0.bk --verify-only

echo; echo "## cleanup"
qvm-remove -q -f $VM
rm -rf /home/$U/e2e-u8sub-data $W/*.bk
echo "rpm -V after: '$(rpm -V qubes-core-admin-client python3-qubesadmin)'"
qvm-ls --raw-list | grep e2e-u8sub || echo "no e2e-u8sub qubes left"
echo DONE
