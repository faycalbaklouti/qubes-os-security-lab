#!/bin/bash
# memshot.sh: the first Global Config memory scenario once more on both builds, with the page
# scrolled to the memory fields before the screenshot (lane EXP-U14-ver)
U=/home/user/exp-u14-ver; D=/root/completion-20261212/EXP-U14-ver; R=$D/rpms; O=$D/official
rm -f /home/user/exp-u14-ver-shots/REQ
{
  echo "# stock"; bash $U/run-t04.sh before-scrolled mem
  echo; echo "# fix build"
  rpm -Uvh --oldpackage $R/qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41.noarch.rpm 2>&1 | tail -1
  echo "$(date -u +%FT%TZ) EXP-U14-ver installed: qubes-desktop-linux-manager-4.3.26-1.0.u14fix.fc41.noarch.rpm (memory screenshot)" >> $D/SWAP.log
  bash $U/run-t04.sh after-scrolled mem
  echo; echo "# back to the official package"
  rpm -Uvh --oldpackage $O/qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm 2>&1 | tail -1
  echo "$(date -u +%FT%TZ) EXP-U14-ver installed: qubes-desktop-linux-manager-4.3.26-1.fc41.noarch.rpm (official, restored)" >> $D/SWAP.log
  rpm -q qubes-desktop-linux-manager qubes-manager
  echo "\$ rpm -V qubes-desktop-linux-manager qubes-manager"; rpm -V qubes-desktop-linux-manager qubes-manager && echo "  (no differences)"
} > $D/memory-field-screenshots.log 2>&1
echo DONE > $D/memshot.stage
