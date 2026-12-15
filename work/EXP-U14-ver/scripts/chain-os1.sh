#!/bin/bash
# chain-os1.sh: official 4.3.24 check, back to the stock packages, qmemman check, preload on stock (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver; O=$D/official
CONF=/etc/qubes/qmemman.conf
$D/u.sh xdotool key Escape key Escape
# 1. the official package of the version named in qubes-issues#10754
{ for r in $O/*.rpm; do echo "\$ rpm -K $(basename $r)"; rpm -K $r | sed 's/^.*\//  /'; done; } > $D/install-official-4.3.24.log 2>&1
bash $U/install-rpm.sh $O/qubes-desktop-linux-manager-4.3.24-1.fc41.noarch.rpm >> $D/install-official-4.3.24.log 2>&1
bash $U/run-t03.sh issue-10754 > $D/t03-official-4.3.24.log 2>&1
echo STAGE1 > $D/chain-os1.stage
# 2. back to the stock packages of R4.3.2
bash $U/install-rpm.sh $O/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm $O/qubes-manager-4.3.25-1.fc41.noarch.rpm > $D/install-stock.log 2>&1
{ echo "\$ rpm -V qubes-desktop-linux-manager qubes-manager"; rpm -V qubes-desktop-linux-manager qubes-manager && echo "  (no differences)"; } >> $D/install-stock.log 2>&1
echo STAGE2 > $D/chain-os1.stage
# 3. does qmemman itself accept a [global] section without vm-min-mem?
{
  echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  rpm -q qubes-core-dom0
  cp -a $CONF $D/qmemman.conf.pre-restart
  echo "\$ systemctl is-active qubes-qmemman"; systemctl is-active qubes-qmemman | sed 's/^/  /'
  echo "\$ sed -i 's/^vm-min-mem/#vm-min-mem/' $CONF; grep -n 'vm-min-mem = \|dom0-mem-boost = ' $CONF"
  sed -i 's/^vm-min-mem/#vm-min-mem/' $CONF; grep -n 'vm-min-mem = \|dom0-mem-boost = ' $CONF | sed 's/^/  /'
  echo "\$ systemctl restart qubes-qmemman"; systemctl restart qubes-qmemman; sleep 5
  echo "\$ systemctl is-active qubes-qmemman"; systemctl is-active qubes-qmemman | sed 's/^/  /'
  echo "\$ systemctl show qubes-qmemman -p ActiveState -p SubState -p NRestarts -p ExecMainStatus"; systemctl show qubes-qmemman -p ActiveState -p SubState -p NRestarts -p ExecMainStatus | sed 's/^/  /'
  echo "\$ journalctl -u qubes-qmemman --since -20s | grep -ci 'traceback\|NoOptionError\|error'"; journalctl -u qubes-qmemman --since "-20s" --no-pager | grep -ci 'traceback\|NoOptionError\|error' | sed 's/^/  /'
  cp -a $D/qmemman.conf.pre-restart $CONF
  echo "\$ (file restored) systemctl restart qubes-qmemman"; systemctl restart qubes-qmemman; sleep 5
  echo "\$ systemctl is-active qubes-qmemman"; systemctl is-active qubes-qmemman | sed 's/^/  /'
  echo "  $CONF sha256 $(sha256sum < $CONF | cut -c1-16) (same as installed: $(sha256sum < $D/qmemman.conf.orig | cut -c1-16))"
} > $D/qmemman-commented-key.log 2>&1
echo STAGE3 > $D/chain-os1.stage
# 4. preloaded disposable on the stock widget code
bash $U/run-t03.sh preload > $D/t03-before-preload.log 2>&1
echo DONE > $D/chain-os1.stage
