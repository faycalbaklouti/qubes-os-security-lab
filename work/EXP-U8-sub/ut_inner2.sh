set -u
sudo dnf install -y -q openssl python3-rpm sequoia-sqv python3-xlib python3-tqdm python3-xcffib python3-pyxdg libnotify zstd >/dev/null 2>&1
sudo dnf install -y -q --enablerepo=qubes-host-r4.3-current-testing scrypt >/dev/null 2>&1
pip3 install -q --user pylint 2>/dev/null || sudo pip3 install -q pylint 2>/dev/null
export PATH="$HOME/.local/bin:$PATH"
python3 --version; pylint --version | head -1; rpm -q scrypt
for t in main pr545 pr545-plus; do
  rm -rf /tmp/$t; cp -a /w/$t /tmp/$t; cd /tmp/$t; rm -f .git
  echo "######## $t"
  ENABLE_SLOW_TESTS=1 PYTHONPATH=test-packages:. python3 -m unittest discover -s qubesadmin/tests -t . -p '*.py' > /tmp/$t.ut 2>&1; echo "unittest exit=$?"
  grep -E "^(Ran|OK|FAILED)" /tmp/$t.ut
  grep -E "^(FAIL|ERROR):" /tmp/$t.ut | head -10
  echo "-- pylint (CI command)"
  PYTHONPATH=test-packages pylint --extension-pkg-whitelist=rpm,lxml qubesadmin 2>&1 | grep -vE "^\*+|^$" | tail -6
done
