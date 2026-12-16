set -x
sudo dnf install -y -q python3-pip xdg-utils GraphicsMagick >/dev/null 2>&1
cp -r /w/core-admin-client ~/core-admin-client; cp -r /w/linux-utils ~/linux-utils
pip3 install --quiet -r /w/arms4/final/ci/requirements.txt 2>&1 | tail -2
(cd ~/core-admin-client; if [ -f setup.py ]; then python3 setup.py egg_info >/dev/null; else python3 -m pip install --quiet --no-deps -e .; fi)
export PYTHONPATH=~/core-admin-client:~/linux-utils/imgconverter
python3 --version
for a in base fix final reverted mut-noklass mut-noautoclean mut-belowqueue; do
  rm -rf ~/src; cp -r /w/arms4/$a ~/src; cd ~/src
  { echo "== ARM $a"; python3 -m pylint qubesappmenus; echo "PYLINT_RC=$?"; python3 -m pylint --disable=all --enable=E,W qubesappmenusext; echo "PYLINT_EXT_RC=$?"; python3 -m coverage run -m unittest -v qubesappmenus.tests 2>&1; echo "TEST_RC=$?"; } > /w/ci4/ci-$a.log 2>&1
  cd /
done
