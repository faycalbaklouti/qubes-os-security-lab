#!/bin/bash
cd /srv/e2e/if3/work
{ echo "## host: $(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) $(date -u +%FT%TZ)"
  for x in "r4.3/10996-clear-threads 1.0.if3.10996" "r4.3/10433-name-dot 1.0.if3.10433"; do set -- $x
    podman run --rm --network=none -v /srv/e2e/if3/work:/w:Z localhost/if3-qmgr-test:41 bash /w/rpm-build.sh $1 $2; echo "## rpm build $1 exit $?"; done
  mkdir -p stock && cd stock
  for u in https://yum.qubes-os.org/r4.3/current/dom0/fc41/rpm/qubes-manager-4.3.25-1.fc41.noarch.rpm https://yum.qubes-os.org/r4.3/current-testing/dom0/fc41/rpm/qubes-manager-4.3.25-1.fc41.noarch.rpm https://yum.qubes-os.org/r4.3/security-testing/dom0/fc41/rpm/qubes-manager-4.3.25-1.fc41.noarch.rpm; do
    curl -fsS -o qubes-manager-4.3.25-1.fc41.noarch.rpm "$u" && { echo "downloaded $u"; break; } || echo "not at $u"; done
  ls -la /srv/e2e/if3/work/rpms /srv/e2e/if3/work/stock; sha256sum /srv/e2e/if3/work/rpms/*.rpm /srv/e2e/if3/work/stock/*.rpm
  echo RPM_BUILDS_DONE; } > logs/rpm-build.log 2>&1
