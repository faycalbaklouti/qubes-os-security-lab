#!/bin/bash
L=/srv/e2e/if2/build/logs/builds.log
{
echo "## $(date -u +%FT%TZ) host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id)"
/srv/e2e/if2/build/prep.sh || exit 1
for x in "qubes-utils-if2.0stock qubes-utils if2.0stock" "qubes-utils-if2.1fix qubes-utils if2.1fix" "qubes-core-agent-if2.1fix qubes-core-agent if2.1fix"; do
  set -- $x
  podman exec if2-f44-build bash /build/build-in.sh $1 $2 $3 || { echo "BUILD_FAILED $1"; exit 1; }
done
echo BUILD_ALL_DONE
} 2>&1 | tee -a $L
