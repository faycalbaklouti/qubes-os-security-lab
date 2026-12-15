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
