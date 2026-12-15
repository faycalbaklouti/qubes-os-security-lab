#!/bin/bash
## usage (inside the container): build-debs.sh  -- builds /trees/{master,pr22-rev,pr23-rev} as shipped
set -o errexit -o nounset -o pipefail
echo "container: $(. /etc/os-release; echo $PRETTY_NAME) debhelper=$(dpkg-query -W -f '${Version}' debhelper) dpkg=$(dpkg-query -W -f '${Version}' dpkg)"
for t in master pr22-rev pr23-rev; do
  rm -rf /b/$t && mkdir -p /b/$t && cp -a /trees/$t /b/$t/whonix-firewall
  ( cd /b/$t/whonix-firewall && dpkg-buildpackage -b -us -uc > /out/debs/build-$t.log 2>&1 ) && echo "BUILD_OK $t" || { echo "BUILD_FAIL $t"; tail -20 /out/debs/build-$t.log; exit 1; }
  mkdir -p /out/debs/$t && mv /b/$t/whonix-firewall_*.deb /out/debs/$t/
  ( mkdir -p /b/x/$t && dpkg-deb -x /out/debs/$t/*.deb /b/x/$t && cd /b/x/$t && find . -type f | sort | xargs sha256sum ) > /out/debs/sums-$t.txt
  echo "$t: $(dpkg-deb -f /out/debs/$t/*.deb Version) $(sha256sum /out/debs/$t/*.deb | cut -c1-64)"
done
for repo in trixie trixie-proposed-updates trixie-testers trixie-developers; do
  curl -fsS --max-time 60 https://deb.whonix.org/dists/$repo/main/binary-amd64/Packages.gz 2>/dev/null | gzip -dc > /b/P.$repo || continue
  awk -v RS= '/^Package: whonix-firewall\n/' /b/P.$repo | grep -E '^(Version|Filename|SHA256):' | tr '\n' ' ' | sed "s/^/$repo: /"; echo
done
FN=$(awk -v RS= '/^Package: whonix-firewall\nVersion: 3:19.6-1\n/' /b/P.* | sed -n 's/^Filename: //p' | head -1)
if [ -n "$FN" ]; then
  mkdir -p /out/debs/official && curl -fsS --max-time 120 -o /out/debs/official/$(basename $FN) https://deb.whonix.org/$FN
  ( mkdir -p /b/x/official && dpkg-deb -x /out/debs/official/*.deb /b/x/official && cd /b/x/official && find . -type f | sort | xargs sha256sum ) > /out/debs/sums-official.txt
  echo "official $FN sha256 $(sha256sum /out/debs/official/*.deb | cut -c1-64)"
  echo "--- official vs stock rebuild (files that differ):"; diff /out/debs/sums-official.txt /out/debs/sums-master.txt | grep '^[<>]' || echo "(none)"
else
  echo "no 3:19.6-1 in the Whonix repositories checked"
fi
echo "--- stock vs pr22-rev (files that differ):"; diff /out/debs/sums-master.txt /out/debs/sums-pr22-rev.txt | grep '^[<>]' || true
echo "--- stock vs pr23-rev (files that differ):"; diff /out/debs/sums-master.txt /out/debs/sums-pr23-rev.txt | grep '^[<>]' || true
