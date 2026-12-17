#!/bin/bash
# make -C src (-Werror), bash -n and py_compile on a git archive of each
# commit, so every commit is shown to build on its own.
# Usage: build-checks.sh <checkout> <commit>...
set -u
checkout=$1; shift
echo "# make -C src, bash -n and py_compile from git archive of each commit," \
    "on the build machine ($(. /etc/os-release; echo "$PRETTY_NAME"), $(cc --version | head -1)), $(date -u +%FT%TZ)"
for commit in "$@"; do
    work=$(mktemp -d)
    git -C "$checkout" archive "$commit" | tar -x -C "$work"
    echo "### $(git -C "$checkout" log --format='%h %s' -1 "$commit") (tree $(git -C "$checkout" rev-parse "$commit^{tree}"))"
    (
        cd "$work" || exit 1
        echo '$ make -C src'
        make -C src 2>&1 | sed "s|$work|<src>|g" | grep -E '^cc |error|warning|Leaving'
        echo "exit ${PIPESTATUS[0]}"
        echo '$ bash -n gpg-client-wrapper'
        bash -n gpg-client-wrapper; echo "exit $?"
        echo '$ python3 -m py_compile tests/splitgpg/tests.py'
        python3 -m py_compile tests/splitgpg/tests.py; echo "exit $?"
    )
    rm -rf "$work"
done
