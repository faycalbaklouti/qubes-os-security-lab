#!/bin/bash
# EXP-U15-ver: build whonix-firewall the way it ships (dpkg-buildpackage on Debian 13), stock and patched.
set -eu
B=/srv/qubes-lab/runs/EXP-U15-ver/build; mkdir -p $B && cd $B
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
[ -d wf-git ] || git clone -q https://github.com/Whonix/whonix-firewall.git wf-git
rm -rf wf-stock wf-patched
git -C wf-git worktree prune
git clone -q wf-git wf-stock && git -C wf-stock checkout -q 19.5-1
git clone -q wf-git wf-patched && git -C wf-patched checkout -q 19.5-1
echo "tag 19.5-1 = $(git -C wf-stock rev-parse HEAD)"
git -C wf-patched apply --index $B/0001-lockdown.patch
python3 - <<'PY'
import datetime, email.utils
p = "/srv/qubes-lab/runs/EXP-U15-ver/build/wf-patched/debian/changelog"
s = open(p).read()
first = s.splitlines()[0]
assert first.startswith("whonix-firewall (3:19.5-1)"), first
entry = ("whonix-firewall (3:19.5-1+expu15fix1) unstable; urgency=medium\n\n"
         "  * enable-firewall: load the lockdown ruleset in one transaction (test build)\n\n"
         " -- faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>  " + email.utils.format_datetime(datetime.datetime.now(datetime.timezone.utc)) + "\n\n")
open(p, "w").write(entry + s)
PY
head -1 wf-stock/debian/changelog wf-patched/debian/changelog
cat > inner01.sh <<'EOS'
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
EOS
nice -n 10 podman run --rm -v $B:/w docker.io/library/debian:trixie bash /w/inner01.sh 2>&1 | tail -40
ls -la $B/*.deb
