#!/bin/bash
# EXP-U15-ver, finding 04: upstream's CI recipe for ci/tests/fm_shim_frontend/test_property.py in a Debian 13 container.
set -u
B=/srv/qubes-lab/runs/EXP-U15-ver/build; cd $B
echo "host=$(hostname) boot_id=$(cat /proc/sys/kernel/random/boot_id) date=$(date -u +%FT%TZ)"
rm -rf u04 && mkdir u04
[ -d hs-git ] || git clone -q https://github.com/Kicksecure/helper-scripts.git hs-git
echo "helper-scripts HEAD $(git -C hs-git rev-parse HEAD)"
for v in base testonly fixed; do git clone -q sm-git u04/$v && git -C u04/$v checkout -q 3e4f1daed7ed948a8f8736bf43e70fae9c16368c; done
echo "security-misc base $(git -C u04/base rev-parse HEAD)"
git -C u04/fixed apply --index $B/p04.patch
git -C u04/testonly apply --index --include='ci/tests/*' $B/p04.patch
git -C u04/testonly status --short; git -C u04/fixed status --short
cat > inner-u04.sh <<'EOS'
set -u
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq >/dev/null
apt-get install -y -qq --no-install-recommends python3 python3-pytest python3-hypothesis python3-pyqt5 python3-pyqt5.sip git >/dev/null 2>&1
git config --global --add safe.directory '*'
echo "container: $(. /etc/os-release; echo $PRETTY_NAME) $(python3 -V) pytest=$(dpkg-query -W -f '${Version}' python3-pytest) hypothesis=$(dpkg-query -W -f '${Version}' python3-hypothesis)"
HS=/w/hs-git/usr/lib/python3/dist-packages
export QT_QPA_PLATFORM=offscreen
for v in base testonly fixed; do
  cd /w/u04/$v
  bash ci/codeql-prepare.sh 2>&1 | tail -2
  echo "===== $v: PYTHONPATH=usr/lib/python3/dist-packages python3 -m pytest --import-mode=importlib -q ci/tests/fm_shim_frontend/test_property.py"
  PYTHONPATH=usr/lib/python3/dist-packages:$HS python3 -m pytest --import-mode=importlib -q -p no:cacheprovider ci/tests/fm_shim_frontend/test_property.py 2>&1 | tail -25
  echo "exit ${PIPESTATUS[0]}"
done
chmod -R a+rX /w/u04
EOS
nice -n 10 podman run --rm -v $B:/w docker.io/library/debian:trixie bash /w/inner-u04.sh 2>&1 | tail -90
echo UNIT04_DONE
