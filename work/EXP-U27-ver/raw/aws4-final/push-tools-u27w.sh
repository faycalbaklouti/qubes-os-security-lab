#!/bin/bash
# EXP-U27-ver: copy the tools into the dom0 of lab u27w
set -u
W=/srv/qubes-lab/runs/EXP-U27-ver; D0=/srv/e2e/u27w/d0; T=/root/completion-20261212/EXP-U27-ver/tools
timeout 30 $D0 "mkdir -p $T /root/completion-20261212/EXP-U27-ver/runs" < /dev/null
for f in $W/tools/*; do timeout 30 $D0 "cat > $T/$(basename $f)" < $f; done
timeout 30 $D0 "cd $T && sha256sum *" < /dev/null > $W/logs/tools-in-dom0-u27w.sha256
( cd $W/tools && sha256sum * ) | diff - $W/logs/tools-in-dom0-u27w.sha256 && echo TOOLS_IDENTICAL_IN_DOM0
