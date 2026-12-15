set -u
gpg --version | head -1; python3 --version
cp -a /src /w && cd /w && ENABLE_SLOW_TESTS=1 USER=root timeout 600 ./run-tests.sh > /out/deb12-fix-tests.log 2>&1; echo "fix full suite exit=$?"; grep -E '^(Ran|OK|FAILED)' /out/deb12-fix-tests.log; grep -E '(FAIL|ERROR):' /out/deb12-fix-tests.log | head
cp -a /src-base /wb && cd /wb && USER=root timeout 150 python3 -m unittest -v splitgpg2.test_server.TC_Server.test_015_key_usage > /out/deb12-base-test015.log 2>&1; echo "base test_015 exit=$?"; grep -E '^(AssertionError|Ran|OK|FAILED)' /out/deb12-base-test015.log
