#!/bin/bash
# EXP-U15-ver: build whonix-firewall the way it ships (dpkg-buildpackage on Debian 13): stock tag and tag + fix (v2).
set -eu
BASE=${1:?base tag, e.g. 19.5-1}
B=/srv/qubes-lab/runs/EXP-U15-ver/build; cd $B
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ) base=$BASE"
git -C wf-git fetch -q --tags origin
rm -rf wf3-stock wf3-patched out-wf3 && mkdir -p out-wf3
git clone -q wf-git wf3-stock && git -C wf3-stock checkout -q $BASE
git clone -q wf-git wf3-patched && git -C wf3-patched checkout -q $BASE
echo "tag $BASE = $(git -C wf3-stock rev-parse HEAD)"
git -C wf3-patched apply --index $B/0001-lockdown-v2.patch
BASE=$BASE python3 - <<'PY'
import datetime, email.utils, os
base = os.environ["BASE"]
p = "/srv/qubes-lab/runs/EXP-U15-ver/build/wf3-patched/debian/changelog"
s = open(p).read()
first = s.splitlines()[0]
assert first.startswith("whonix-firewall (3:%s)" % base), first
entry = ("whonix-firewall (3:%s+expu15fix2) unstable; urgency=medium\n\n"
         "  * enable-firewall: apply the lockdown in one transaction when possible (test build)\n\n"
         " -- faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>  " % base + email.utils.format_datetime(datetime.datetime.now(datetime.timezone.utc)) + "\n\n")
open(p, "w").write(entry + s)
PY
head -1 wf3-stock/debian/changelog wf3-patched/debian/changelog | grep whonix
cat > inner03.sh <<'EOS'
set -eu
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends build-essential debhelper dh-apparmor fakeroot ca-certificates curl xz-utils >/dev/null 2>&1
echo "container: $(. /etc/os-release; echo $PRETTY_NAME) debhelper=$(dpkg-query -W -f '${Version}' debhelper) dpkg=$(dpkg-query -W -f '${Version}' dpkg)"
cd /w
mkdir -p keep && mv -f whonix-firewall_*.deb whonix-firewall_*.buildinfo whonix-firewall_*.changes keep/ 2>/dev/null || true
for v in stock patched; do
  ( cd wf3-$v && dpkg-buildpackage -b -us -uc > ../build03-$v.log 2>&1 ) && echo "BUILD_OK $v" || { echo "BUILD_FAIL $v"; tail -20 build03-$v.log; }
  mkdir -p out-wf3/$v && mv -f whonix-firewall_*.deb whonix-firewall_*.buildinfo whonix-firewall_*.changes out-wf3/$v/
done
curl -fsS --max-time 60 https://deb.whonix.org/dists/trixie/main/binary-amd64/Packages.gz | gzip -dc > Packages.whonix
FN=$(awk -v RS= '/^Package: whonix-firewall\n/' Packages.whonix | sed -n 's/^Filename: //p')
SH=$(awk -v RS= '/^Package: whonix-firewall\n/' Packages.whonix | sed -n 's/^SHA256: //p')
mkdir -p official && curl -fsS --max-time 120 -o official/$(basename $FN) https://deb.whonix.org/$FN
echo "official (stable repo today): $FN index-sha256=$SH file-sha256=$(sha256sum official/$(basename $FN) | cut -d' ' -f1)"
rm -rf x3 && mkdir x3
dpkg-deb -x official/$(basename $FN) x3/official
dpkg-deb -x out-wf3/stock/whonix-firewall_*.deb x3/stock
dpkg-deb -x out-wf3/patched/whonix-firewall_*.deb x3/patched
for d in official stock patched; do ( cd x3/$d && find . -type f | sort | xargs sha256sum ) > sums3-$d.txt; done
echo "--- official vs my stock rebuild (files that differ):"; diff sums3-official.txt sums3-stock.txt | grep '^[<>]' | awk '{print $1, $3}' || true
echo "--- my stock rebuild vs patched (files that differ):"; diff sums3-stock.txt sums3-patched.txt | grep '^[<>]' | awk '{print $1, $3}' || true
for f in official/$(basename $FN) out-wf3/stock/*.deb out-wf3/patched/*.deb; do echo "$f: $(dpkg-deb -f $f Version) sha256=$(sha256sum $f | cut -c1-64)"; done
echo "--- maintainer scripts identical?"; rm -rf c3; for d in official stock patched; do mkdir -p c3/$d; done
dpkg-deb -e official/$(basename $FN) c3/official; dpkg-deb -e out-wf3/stock/*.deb c3/stock; dpkg-deb -e out-wf3/patched/*.deb c3/patched
for f in postinst prerm postrm preinst conffiles; do printf "%s: " $f; for d in official stock patched; do [ -f c3/$d/$f ] && sha256sum c3/$d/$f | cut -c1-12 | tr '\n' ' ' || printf "absent "; done; echo; done
echo "--- patched enable-firewall, lockdown function"; sed -n '/^firewall_lockdown/,/^}/p' x3/patched/usr/libexec/whonix-firewall/enable-firewall | head -24
chmod -R a+rX /w
EOS
nice -n 10 podman run --rm -v $B:/w docker.io/library/debian:trixie bash /w/inner03.sh 2>&1 | tail -60
echo BUILD03_DONE
