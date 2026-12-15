#!/bin/bash
# EXP-U15-ver: build security-misc the way it ships (dpkg-buildpackage on Debian 13): stock and patched variants.
set -eu
B=/srv/qubes-lab/runs/EXP-U15-ver/build; cd $B
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
[ -d sm-git ] || git clone -q https://github.com/Kicksecure/security-misc.git sm-git
rm -rf sm-stock sm-f02 sm-f04 sm-head sm-f05
for v in stock f02 f04; do git clone -q sm-git sm-$v && git -C sm-$v checkout -q 54.2-1; done
for v in head f05; do git clone -q sm-git sm-$v && git -C sm-$v checkout -q 3e4f1daed7ed948a8f8736bf43e70fae9c16368c; done
echo "54.2-1 = $(git -C sm-stock rev-parse HEAD); head = $(git -C sm-head rev-parse HEAD)"
git -C sm-f02 apply --index $B/p02.patch
git -C sm-f04 apply --index $B/p04.patch
git -C sm-f05 apply --index $B/p05.patch
python3 - <<'PY'
import datetime, email.utils
now = email.utils.format_datetime(datetime.datetime.now(datetime.timezone.utc))
for d, suffix, what in (("sm-f02", "expu15f02", "pam_only_if_su: also match the su-l PAM service"),
                        ("sm-f04", "expu15f04", "fm_shim_frontend: reject newlines in the resolved path too"),
                        ("sm-f05", "expu15f05", "remount-secure: fix level 1, the --check default and remountsecure=N")):
    p = "/srv/qubes-lab/runs/EXP-U15-ver/build/%s/debian/changelog" % d
    s = open(p).read()
    first = s.splitlines()[0]
    ver = first.split("(")[1].split(")")[0]
    entry = ("security-misc (%s+%s) unstable; urgency=medium\n\n  * %s (test build)\n\n"
             " -- faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>  %s\n\n" % (ver, suffix, what, now))
    open(p, "w").write(entry + s)
    print(d, "->", ver + "+" + suffix)
PY
head -1 sm-stock/debian/changelog sm-head/debian/changelog | grep security-misc
cat > inner02.sh <<'EOS'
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
EOS
nice -n 10 podman run --rm -v $B:/w docker.io/library/debian:trixie bash /w/inner02.sh 2>&1 | tail -60
echo BUILD02_DONE
