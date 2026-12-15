#!/bin/bash
cd /srv/e2e/if3/work
mkdir -p ctr logs
{ echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"; podman build -t localhost/if3-qmgr-test:41 ctr; echo "## build exit $?"; } > logs/image-build.log 2>&1
# baseline: unmodified main, full suite
./ci.sh baseline-main origin/main none
echo IMAGE_AND_BASELINE_DONE >> logs/image-build.log
