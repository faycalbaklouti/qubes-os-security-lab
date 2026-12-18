#!/bin/bash
set -u
E=/srv/e2e/REV-1046-BEN-20261218
ps -eo pid,args | grep '[q]emu-system' | grep -o -- '-name [^ ]*'
if ps -eo args | grep '[q]emu-system' | grep -q -- '-name qubes-r44 '; then echo R44_STILL_RUNNING; exit 1; fi
rm -rf "$E/r44/vm" && rm -f /srv/e2e/p855/IN-USE-AS-BACKING-FILE.REV-1046-BEN-20261218.txt && echo R44_OVERLAY_REMOVED
ls /srv/e2e/p855/ | grep IN-USE
ls -la /srv/e2e/p855/vm/p855.qcow2
