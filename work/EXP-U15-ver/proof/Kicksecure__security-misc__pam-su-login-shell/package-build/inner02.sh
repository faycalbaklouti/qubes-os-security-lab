set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends build-essential debhelper dh-apparmor dh-exec config-package-dev po-debconf fakeroot ca-certificates curl xz-utils >/dev/null 2>&1
cd /w
for v in stock f02 f04 head f05; do
  mkdir -p out-sm-$v
  ( cd sm-$v && dpkg-buildpackage -b -us -uc > ../build02-$v.log 2>&1 ) && echo "BUILD_OK $v" || { echo "BUILD_FAIL $v"; tail -25 build02-$v.log; }
  mv -f security-misc*.deb security-misc*.buildinfo security-misc*.changes out-sm-$v/ 2>/dev/null || true
done
curl -fsS --max-time 60 https://deb.kicksecure.com/dists/trixie/main/binary-amd64/Packages.gz | gzip -dc > Packages.kicksecure
FN=$(awk -v RS= '/^Package: security-misc-shared\n/' Packages.kicksecure | sed -n 's/^Filename: //p')
SH=$(awk -v RS= '/^Package: security-misc-shared\n/' Packages.kicksecure | sed -n 's/^SHA256: //p')
mkdir -p official && curl -fsS --max-time 180 -o official/$(basename $FN) https://deb.kicksecure.com/$FN
echo "official: $FN index-sha256=$SH file-sha256=$(sha256sum official/$(basename $FN) | cut -d' ' -f1)"
rm -rf xs && mkdir xs
dpkg-deb -x official/$(basename $FN) xs/official
for v in stock f02 f04 head f05; do dpkg-deb -x out-sm-$v/security-misc-shared_*.deb xs/$v; done
for d in official stock f02 f04 head f05; do ( cd xs/$d && find . -type f | sort | xargs -d '\n' sha256sum ) > sums-sm-$d.txt; done
echo "--- official 54.2-1 vs my stock rebuild (files that differ):"; diff sums-sm-official.txt sums-sm-stock.txt | grep '^[<>]' | cut -c1,68- | sort -u || true
echo "--- stock vs f02:"; diff sums-sm-stock.txt sums-sm-f02.txt | grep '^>' | cut -c68- || true
echo "--- stock vs f04:"; diff sums-sm-stock.txt sums-sm-f04.txt | grep '^>' | cut -c68- || true
echo "--- head vs f05:"; diff sums-sm-head.txt sums-sm-f05.txt | grep '^>' | cut -c68- || true
for v in stock f02 f04 head f05; do for f in out-sm-$v/security-misc-shared_*.deb; do echo "$f: $(dpkg-deb -f $f Version) sha256=$(sha256sum $f | cut -c1-64)"; done; done
chmod -R a+rX /w
