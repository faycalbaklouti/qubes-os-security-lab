#!/bin/bash
# Stock, fixed and reverted runs of run-cases.sh: run-all.sh MAIN FIX OUTDIR
set -e
MAIN=$1
FIX=$2
OUT=$3
T=/var/lib/openqa/share/tests/qubesos
export GIT_AUTHOR_NAME=test GIT_AUTHOR_EMAIL=test@invalid
export GIT_COMMITTER_NAME=test GIT_COMMITTER_EMAIL=test@invalid

{
    head -n 2 /etc/os-release
    rpm -q openQA openQA-client apache2 nginx unzip python312
    rpm -qa 'postgresql*-server'
    /opt/gitlab-api-venv/bin/pip freeze |
        grep -i -E '^(flask|pyjwt|python-dateutil|requests|uwsgi|werkzeug)='
    echo "--- /etc/nginx/vhosts.d/openqa-assets-by-nginx.conf (port 8081)"
    cat /etc/nginx/vhosts.d/openqa-assets-by-nginx.conf
    echo "--- /etc/nginx/vhosts.d/gitlab-api.conf (port 8082)"
    cat /etc/nginx/vhosts.d/gitlab-api.conf
    echo "--- owners and modes"
    ls -l /etc/openqa/openqa.ini /etc/openqa/database.ini /etc/openqa/client.conf
    ls -ld /var/lib/openqa/db /var/lib/openqa/share/factory/repo $T $T/api
    echo "--- filesystems"
    df --output=source,target /var/lib/openqa/db \
        /var/lib/openqa/share/factory/repo $T/api
} > $OUT/environment.log 2>&1 || true

git -C $T checkout -q --detach $FIX
git -C $T revert --no-edit HEAD > /dev/null
REVERT=$(git -C $T rev-parse HEAD)
echo "tree of main:     $(git -C $T rev-parse $MAIN^{tree})" >> $OUT/environment.log
echo "tree of the fix:  $(git -C $T rev-parse $FIX^{tree})" >> $OUT/environment.log
echo "tree of the fix reverted: $(git -C $T rev-parse $REVERT^{tree})" >> $OUT/environment.log

run() {
    git -C $T checkout -q -- api
    git -C $T checkout -q --detach $2
    rm -rf $T/api/__pycache__
    chown -R geekotest $T
    bash /opt/e2e/start-api.sh
    bash /opt/e2e/run-cases.sh "$1" > $OUT/$3 2>&1
}
run "main $MAIN" $MAIN before-main.log
run "fix $FIX" $FIX after-fix.log
run "fix reverted (same tree as main)" $REVERT reverted.log

# the repository has no CI and no tests; compile and pyflakes, base and fix
{
    for c in $MAIN $FIX; do
        git -C $T checkout -q -- api
        git -C $T checkout -q --detach $c
        echo "$ git log -1 --format=%H; python3.12 -m py_compile api/gitlab_api.py; pyflakes api/gitlab_api.py"
        git -C $T log -1 --format=%H
        (cd $T && /opt/gitlab-api-venv/bin/python -m py_compile api/gitlab_api.py && echo "py_compile: ok")
        (cd $T && /opt/gitlab-api-venv/bin/pyflakes api/gitlab_api.py; echo "pyflakes exit status: $?")
        rm -rf $T/api/__pycache__
    done
} > $OUT/checks.log 2>&1 || true
echo all runs done
