#!/bin/bash
set -u
exec 2>&1
LABEL=$1; WANT_FUZZ=${2:-nofuzz}
OUT=/out
head -2 /etc/os-release
cp -a /src /home/tester/src && chown -R tester:tester /home/tester/src
su - tester -c "git config --global --add safe.directory '*'"
echo "tree $LABEL: commit $(git -c safe.directory='*' -C /home/tester/src log -1 --format='%H %s'), tree $(git -c safe.directory='*' -C /home/tester/src rev-parse 'HEAD^{tree}'), status [$(git -c safe.directory='*' -C /home/tester/src status --short | tr '\n' ' ')]"
echo "python $(python3 --version) | $(su - tester -c 'python3 -m pytest --version') | vchan-socket $(pkg-config --modversion vchan-socket) ($(cat /opt/vchan-socket.commit))"
su - tester -c "cd /home/tester/src && timeout 1500 xvfb-run ./run-tests" > $OUT/run-tests-$LABEL.log 2>&1
rc=$?
echo "xvfb-run ./run-tests ($LABEL): exit code $rc, $(grep -E '^=+ .*(passed|failed|error)' $OUT/run-tests-$LABEL.log | tail -n 1)"
grep -E '^(FAILED|ERROR) ' $OUT/run-tests-$LABEL.log | sed 's/ - .*//' | sort > $OUT/run-tests-$LABEL.failed
echo "failed or errored tests: $(wc -l < $OUT/run-tests-$LABEL.failed)"
su - tester -c "cd /home/tester/src && env TERM=dumb ./run-vim-tests" > $OUT/run-vim-tests-$LABEL.log 2>&1
echo "env TERM=dumb ./run-vim-tests ($LABEL): exit code $?, $(tail -n 1 $OUT/run-vim-tests-$LABEL.log | cut -c1-120)"
if [ "$WANT_FUZZ" = fuzz ]; then
  su - tester -c "cd /home/tester/src && timeout 1500 make -C fuzz test" > $OUT/fuzz-test-$LABEL.log 2>&1
  echo "make -C fuzz test ($LABEL): exit code $?, $(grep -c '^Done ' $OUT/fuzz-test-$LABEL.log) fuzzers finished"
  grep -E '^Done |SUMMARY|ERROR' $OUT/fuzz-test-$LABEL.log | head -8
fi
echo "F41_DONE $LABEL"
