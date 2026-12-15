#!/bin/bash
set -u
cd /src
for t in main fix; do
  cd /src/$t
  sed '/^init-hook/d' .pylintrc > /tmp/pylintrc-$t
  pylint --version | head -1 > /out/pylint-$t.txt
  pylint --rcfile=/tmp/pylintrc-$t qubessalt qubesctl ssh-wrapper >> /out/pylint-$t.txt 2>&1
  echo "exit $?" >> /out/pylint-$t.txt
done
