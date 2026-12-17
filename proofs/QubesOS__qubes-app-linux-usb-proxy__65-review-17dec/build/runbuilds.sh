#!/bin/bash
cd /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/build
podman pull -q registry.fedoraproject.org/fedora:41 >/dev/null 2>&1
for v in v4-pr65head v4-head v4-nohold; do
  echo "=== $v $(date -u +%T)"
  nice -n 19 podman run --rm -v /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/build:/b:Z -v /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/build/inner.sh:/inner.sh:ro registry.fedoraproject.org/fedora:41 bash /inner.sh $v > /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/build/$v.out 2>&1; echo "rc=$?"
  tail -3 /srv/lanes/RESUBMIT-V3-app-linux-usb-proxy-2/build/$v.out
done
echo BUILDS-DONE
