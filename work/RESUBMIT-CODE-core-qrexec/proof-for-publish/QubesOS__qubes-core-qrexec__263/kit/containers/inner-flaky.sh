#!/bin/bash
set -u
exec 2>&1
T=qrexec/tests/socket/agent.py
K=test_connect_socket_tcp_unexpected_host
N=${1:-30}
PATH=$PATH:$HOME/.local/bin
head -2 /etc/os-release
for t in main fixed; do
    cp -a /trees/$t ~/$t; cd ~/$t
    xvfb-run ./run-tests -q $T -k $K > /out/flaky-build-$t.log 2>&1
    pass=0; fail=0
    for i in $(seq $N); do
        if python3 -m pytest -o 'python_files=*.py' -q $T -k $K > /out/flaky-$t-$i.log 2>&1; then pass=$((pass + 1)); else fail=$((fail + 1)); fi
    done
    echo "$t ($(git log -1 --format=%h), tree $(git rev-parse 'HEAD^{tree}')): $K, $N runs: $pass passed, $fail failed"
    grep -h -o 'BrokenPipeError[^$]*\|AssertionError[^$]*' /out/flaky-$t-*.log | sort | uniq -c | head -4
done
echo "FLAKY_DONE"
