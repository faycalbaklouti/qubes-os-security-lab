#!/bin/bash
set -eu
R=/root/e2e/RESUBMIT-CODE-mgmt-salt
cd $R/.new
for f in *.sh *.py qubes.SaltLinuxVM; do
  [ "$f" = install-new.sh ] && continue
  if ! cmp -s "$f" "$R/$f"; then mv -f "$f" "$R/$f"; echo "updated $f"; fi
done
for f in rpms/*.rpm; do
  if ! cmp -s "$f" "$R/$f"; then mv -f "$f" "$R/$f"; echo "updated $f"; fi
done
S=$R/rpms/stock/qubes-mgmt-salt-admin-tools-4.2.4-1.fc41.noarch.rpm
if cmp -s $R/rpms/stock/.new.rpm $S; then rm -f $R/rpms/stock/.new.rpm; else mv -f $R/rpms/stock/.new.rpm $S; echo "updated stock rpm"; fi
echo INSTALL_NEW_DONE
