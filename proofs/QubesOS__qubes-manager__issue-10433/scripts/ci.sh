#!/bin/bash
# host driver: ci.sh <logname> <ref> <patch-or-none> [pytest selection...]
set -u
cd /srv/e2e/if3/work
LOG=logs/$1.log; shift
mkdir -p logs
{ echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; echo "## ci.sh $*"; } > $LOG
podman run --rm --network=none -v /srv/e2e/if3/work:/w:Z localhost/if3-qmgr-test:41 bash /w/in-ctr-test.sh "$@" >> $LOG 2>&1
echo "## exit $? $(date -u +%FT%TZ)" >> $LOG
