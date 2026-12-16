#!/bin/bash
## usage (inside the CI container): build-debs.sh <tree name>...  -- dpkg-buildpackage -b of each tree, file sums of each .deb
set -o errexit -o nounset -o pipefail
echo "container: $(. /etc/os-release; echo "$PRETTY_NAME") debhelper=$(dpkg-query -W -f '${Version}' debhelper)"
for t in "$@"; do
  rm -rf "/b/$t" && mkdir -p "/b/$t" && cp -a "/trees/$t" "/b/$t/whonix-firewall"
  ( cd "/b/$t/whonix-firewall" && dpkg-buildpackage -b -us -uc > "/out/debs/build-$t.log" 2>&1 ) || { echo "BUILD_FAIL $t"; tail -20 "/out/debs/build-$t.log"; exit 1; }
  mkdir -p "/out/debs/$t" && mv /b/"$t"/whonix-firewall_*.deb "/out/debs/$t/"
  ( mkdir -p "/b/x/$t" && dpkg-deb -x /out/debs/"$t"/*.deb "/b/x/$t" && cd "/b/x/$t" && find . -type f | sort | xargs sha256sum ) > "/out/debs/sums-$t.txt"
  echo "BUILD_OK $t: $(dpkg-deb -f /out/debs/"$t"/*.deb Version) $(sha256sum /out/debs/"$t"/*.deb | cut -c1-64)"
done
