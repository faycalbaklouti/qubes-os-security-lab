sudo dnf install -y -q openssl python3-rpm sequoia-sqv python3-xlib libnotify zstd xorg-x11-server-Xvfb >/dev/null 2>&1
sudo dnf install -y -q --enablerepo=qubes-host-r4.3-current-testing scrypt >/dev/null 2>&1
export PATH="$HOME/.local/bin:$PATH"
for t in main pr545-plus; do
  rm -rf /tmp/$t; cp -a /w/$t /tmp/$t; cd /tmp/$t; rm -f .git
  pip3 install --quiet --user --group=dev --group=build . >/dev/null 2>&1
  echo "######## $t ENABLE_SLOW_TESTS=1 xvfb-run ./run-tests"
  ENABLE_SLOW_TESTS=1 xvfb-run ./run-tests > /tmp/$t.ut 2>&1; echo "run-tests exit=$?"
  grep -E "^(Ran|OK|FAILED)" /tmp/$t.ut
  grep -E "^(FAIL|ERROR):" /tmp/$t.ut | head -10
done
