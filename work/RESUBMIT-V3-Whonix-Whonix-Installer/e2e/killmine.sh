#!/bin/bash
# killmine.sh: stop every process whose working directory is this lane's e2e dir, except the VM itself
E=/srv/qubes-lab/runs/completion-20261212/RESUBMIT-V3-Whonix-Whonix-Installer/e2e
q=$(cat $E/vm/qemu.pid)
for p in $(pgrep -u $(id -u) -f 'chain|wrun|wvm|wizard|wdo|wq.sh|wres|wprep|wsnap'); do
  [ "$p" = "$q" ] && continue
  [ "$(readlink /proc/$p/cwd 2>/dev/null)" = "$E" ] && kill $p && echo "killed $p $(tr '\0' ' ' < /proc/$p/cmdline 2>/dev/null | cut -c1-60)"
done
sleep 2
for p in $(pgrep -u $(id -u) -f 'chain|wrun|wvm|wizard'); do [ "$(readlink /proc/$p/cwd 2>/dev/null)" = "$E" ] && echo "left $p"; done
kill -0 $q && echo "vm alive"
