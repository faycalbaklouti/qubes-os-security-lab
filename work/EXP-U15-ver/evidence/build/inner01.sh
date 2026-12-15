set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends build-essential debhelper dh-apparmor fakeroot ca-certificates curl xz-utils >/dev/null 2>&1
echo "container: $(. /etc/os-release; echo $PRETTY_NAME) debhelper=$(dpkg-query -W -f '${Version}' debhelper) dpkg=$(dpkg-query -W -f '${Version}' dpkg)"
cd /w
for v in stock patched; do
  ( cd wf-$v && dpkg-buildpackage -b -us -uc > ../build01-$v.log 2>&1 ) && echo "BUILD_OK $v" || { echo "BUILD_FAIL $v"; tail -20 build01-$v.log; }
done
curl -fsS --max-time 60 https://deb.whonix.org/dists/trixie/main/binary-amd64/Packages.gz | gzip -dc > Packages.whonix
FN=$(awk -v RS= '/^Package: whonix-firewall\n/' Packages.whonix | sed -n 's/^Filename: //p')
SH=$(awk -v RS= '/^Package: whonix-firewall\n/' Packages.whonix | sed -n 's/^SHA256: //p')
mkdir -p official && curl -fsS --max-time 120 -o official/$(basename $FN) https://deb.whonix.org/$FN
echo "official: $FN index-sha256=$SH file-sha256=$(sha256sum official/$(basename $FN) | cut -d' ' -f1)"
rm -rf x && mkdir x
dpkg-deb -x official/$(basename $FN) x/official
dpkg-deb -x whonix-firewall_19.5-1_all.deb x/stock
dpkg-deb -x whonix-firewall_19.5-1+expu15fix1_all.deb x/patched
for d in official stock patched; do ( cd x/$d && find . -type f | sort | xargs sha256sum ) > sums-$d.txt; done
echo "--- official vs my stock rebuild (files that differ):"; diff sums-official.txt sums-stock.txt | grep '^[<>]' | awk '{print $1, $3}' || true
echo "--- my stock rebuild vs patched (files that differ):"; diff sums-stock.txt sums-patched.txt | grep '^[<>]' | awk '{print $1, $3}' || true
for f in official/*.deb whonix-firewall_19.5-1_all.deb whonix-firewall_19.5-1+expu15fix1_all.deb; do echo "$f: $(dpkg-deb -f $f Version) sha256=$(sha256sum $f | cut -c1-64)"; done
echo "--- maintainer scripts identical?"; for d in official stock patched; do mkdir -p c/$d; done
dpkg-deb -e official/*.deb c/official; dpkg-deb -e whonix-firewall_19.5-1_all.deb c/stock; dpkg-deb -e whonix-firewall_19.5-1+expu15fix1_all.deb c/patched
for f in postinst prerm postrm preinst conffiles; do printf "%s: " $f; for d in official stock patched; do [ -f c/$d/$f ] && sha256sum c/$d/$f | cut -c1-12 | tr '\n' ' ' || printf "absent "; done; echo; done
chmod -R a+rX /w
