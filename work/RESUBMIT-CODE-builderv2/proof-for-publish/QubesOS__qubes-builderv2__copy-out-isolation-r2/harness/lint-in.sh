#!/bin/bash
# Runs in a fedora:40 container: the lint, mypy and shellcheck jobs of .gitlab-ci.yml on main and on the branch
set -u
dnf -y -q install python3-mypy python3-pip ShellCheck git >/dev/null 2>&1
python3 -m pip install -q types-PyYAML types-python-dateutil black >/dev/null 2>&1
echo "$(black --version | head -1); $(mypy --version); ShellCheck $(shellcheck --version | sed -n 2p)"
for t in stock ${LINT_B:-fixed}; do
    rm -rf /tmp/$t; mkdir /tmp/$t; tar -C /tmp/$t -xzf /trees/qb-$t.tgz; cd /tmp/$t || exit 1
    echo "===== [$t] $(cat .tree-label)"
    echo "\$ black -l80 --diff --check --extend-exclude artifacts/ qubesbuilder"
    black -l80 --diff --check --extend-exclude artifacts/ qubesbuilder 2>&1 | tail -2
    echo "\$ black -l80 --diff --check tests/test_executors.py"
    black -l80 --diff --check tests/test_executors.py 2>&1 | tail -2
    echo "\$ mypy --install-types --non-interactive --junit-xml mypy.xml qubesbuilder"
    mypy --install-types --non-interactive --junit-xml mypy.xml qubesbuilder > /tmp/mypy-$t.txt 2>&1
    echo "rc=$?; $(tail -1 /tmp/mypy-$t.txt); lines in executors/: $(grep -c 'qubesbuilder/executors/' /tmp/mypy-$t.txt)"
    grep ': error:' /tmp/mypy-$t.txt
    echo "\$ shellcheck -x -e SC1117 \$(grep -l '^#!/bin/\(ba\)\?sh' \$(git ls-files))"
    shellcheck -x -e SC1117 $(grep -l '^#!/bin/\(ba\)\?sh' $(cat .ls-files)) > /tmp/sc-$t.txt 2>&1
    echo "rc=$?; output lines: $(wc -l < /tmp/sc-$t.txt)"
done
for k in mypy sc; do
    if [ "$(sha256sum < /tmp/$k-stock.txt)" = "$(sha256sum < /tmp/$k-${LINT_B:-fixed}.txt)" ]; then echo "$k output identical on both trees"; else echo "$k output differs"; fi
done
