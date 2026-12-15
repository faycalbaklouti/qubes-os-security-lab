#!/bin/bash
# Run the cases against the trigger API that is checked out in
# /var/lib/openqa/tests/qubesos: run-cases.sh LABEL
#
# Each case sets what the stand-in for GitHub and GitLab answers, sends the
# request the API gets in production (a signed GitHub webhook, or the CI
# job's call to /api/run_test), and then looks at the server.

T=/var/lib/openqa/tests/qubesos
R=/var/lib/openqa/factory/repo
A=/opt/e2e/archives
F=/run/fake-forge
LOG=/var/log/gitlab-api.log
. /etc/default/gitlab-api

show() {
    printf '$ %s\n' "$*"
    eval "$*" 2>&1
}

# status of GET $1 from the three web server set-ups
http() {
    printf 'Apache: %s | nginx: %s | nginx with the /assets location: %s\n' \
        "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1$1")" \
        "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:8080$1")" \
        "$(curl -s -o /dev/null -w '%{http_code}' "http://127.0.0.1:8081$1")"
}

jobs() {
    curl -s http://127.0.0.1/api/v1/jobs |
        python3.12 -c 'import json, sys; print(len(json.load(sys.stdin)["jobs"]))'
}

# POST a GitHub webhook to the API: webhook EVENT BODY
webhook() {
    local sig offset
    sig=$(printf '%s' "$2" | openssl dgst -sha256 -hmac "$GITHUB_WEBHOOK_KEY" | sed 's/.* //')
    offset=$(stat -c %s $LOG)
    curl -s -o /dev/null -w 'HTTP %{http_code}\n' -X POST \
        -H 'Content-Type: application/json' -H "X-GitHub-Event: $1" \
        -H "X-Hub-Signature-256: sha256=$sig" --data-binary "$2" \
        http://127.0.0.1:8082/api/github-event
    service_log $offset
}

# a maintainer comments "openQArun" on pull request $1 of qubes-core-admin
comment() {
    webhook issue_comment '{"action":"created","comment":{"body":"openQArun","user":{"login":"maintainer"},"issue_url":"https://api.github.com/repos/QubesOS/qubes-core-admin/issues/'$1'"},"repository":{"full_name":"QubesOS/qubes-core-admin"}}'
}

# GitHub reports that the pipeline of commit $1 has finished
pipeline_finished() {
    webhook status '{"context":"continuous-integration/pullrequest","sha":"'$1'","repository":{"full_name":"QubesOS/qubes-core-admin"}}'
}

# the publish job of qubes-continuous-integration calls /api/run_test
ci_job() {
    local offset
    offset=$(stat -c %s $LOG)
    curl -s -o /dev/null -w 'HTTP %{http_code}\n' -X POST \
        -H 'Content-Type: application/json' -H 'JOB-TOKEN: test' --data-binary \
        '{"PULL_REQUESTS":"https://github.com/QubesOS/qubes-core-admin/pull/1/commits/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa","REPO_JOB":"https://gitlab.com/QubesOS/qubes-continuous-integration/-/jobs/3"}' \
        http://127.0.0.1:8082/api/run_test
    service_log $offset
}

# the last line the service logged for the request (the response it gave,
# or the exception), without uwsgi's own request line
service_log() {
    sleep 0.3
    tail -c +$(($1 + 1)) $LOG | grep -a -v -E '^(  |Traceback|\[pid: |\{|cannot set deployments|[[:space:]]*$)' |
        tail -n 1 | cut -c1-200 | sed 's/^/service log: /'
}

start() {
    echo
    echo "=== $1"
    rm -rf "$R"/* "$R"/.[!.]* 2> /dev/null
    rm -f /var/lib/openqa/db/api-command-*
    [ -e /var/lib/openqa/db/db.lock ] ||
        setpriv --reuid=geekotest --regid=nogroup --clear-groups touch /var/lib/openqa/db/db.lock
    git -C $T checkout -q -- api
    chown -R geekotest $T/api
    echo success > $F/job-status
    before=$(jobs)
}

finish() {
    echo "openQA jobs scheduled: $(($(jobs) - before))"
    show "find $R -mindepth 1 -maxdepth 1 -printf '%M %u:%g %f\\n'"
    show "find $R -type l -printf '%P -> %l\\n' | sort"
    show "ls -A /var/lib/openqa/db"
    show "git -C $T status --short --untracked-files=no"
    b=$(ls $R | head -n 1)
}

# sha256 over the file contents, and over type, mode, path and link target
# of every entry; main leaves an empty "repo" directory, which is left out
tree_hashes() {
    show "cd $R/$b && find . -type f | sort | xargs sha256sum | sha256sum && find . -mindepth 1 ! -path ./repo -printf '%y %m %P %l\\n' | sort | sha256sum"
}

echo "### $1"
show "git -C $T log -1 --format='commit %H%ntree %T%n%s'"
show "ps -o user:12,group:8,args -p \$(pgrep -n -x uwsgi)"
show "grep Umask /proc/\$(pgrep -n -x uwsgi)/status"

start "openQArun while the build still runs, then the build finishes: real archive of QubesOS/qubes-core-admin job 18945262303 (Fedora dom0 packages)"
cp $A/qubes-core-admin-18945262303.zip $F/archive.zip
echo running > $F/job-status
show "comment 2"
show "ls -A /var/lib/openqa/db"
echo success > $F/job-status
show "pipeline_finished bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
finish
show "http /assets/repo/$b/key.pub"
show "http /assets/repo/$b/host/repodata/repomd.xml"
tree_hashes

start "openQArun: real archive of QubesOS/qubes-core-qrexec job 18935130851 (Fedora, Debian and Arch packages)"
cp $A/qubes-core-qrexec-18935130851.zip $F/archive.zip
show "comment 1"
finish
show "http /assets/repo/$b/vm/archlinux/pkgs/qubes-test.db.tar.gz"
show "http /assets/repo/$b/vm/archlinux/pkgs/qubes-test.db"
show "curl -s http://127.0.0.1:8081/assets/repo/$b/vm/archlinux/pkgs/qubes-test.db | cmp - $R/$b/vm/archlinux/pkgs/qubes-test.db.tar.gz && echo same content"
tree_hashes

start "the CI job calls /api/run_test: real archive of QubesOS/qubes-continuous-integration job 18933142895"
cp $A/qubes-continuous-integration-18933142895.zip $F/archive.zip
show "ci_job"
finish
show "http /assets/repo/$b/vm/archlinux/pkgs/qubes-test.db"
tree_hashes

start "openQArun: archive whose only entry is the link repo -> /var/lib/openqa/db, while a command of another pull request is queued there"
echo running > $F/job-status
show "comment 2"
show "ls -A /var/lib/openqa/db"
echo success > $F/job-status
python3.12 /opt/e2e/mkzip.py repo-is-link-to-state-dir $F/archive.zip
show "comment 1"
finish
if [ -n "$b" ]; then
    show "http /assets/repo/$b/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb"
    show "curl -s http://127.0.0.1/assets/repo/$b/api-command-bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb | cut -c1-100"
fi

start "openQArun: archive whose only entry is the link repo -> /var/lib/openqa/share/tests/qubesos/api (the directory of the API itself)"
python3.12 /opt/e2e/mkzip.py repo-is-link-to-api-dir $F/archive.zip
show "comment 1"
finish
[ -n "$b" ] && show "http /assets/repo/$b/gitlab_api.py"

start "openQArun: archive with repo/key.pub and the links repo/database.ini, repo/openqa.ini (to the files in /etc/openqa) and repo/etc -> /etc"
python3.12 /opt/e2e/mkzip.py links-to-server-files $F/archive.zip
show "comment 1"
finish
if [ -n "$b" ]; then
    show "http /assets/repo/$b/openqa.ini"
    show "http /assets/repo/$b/database.ini"
    show "http /assets/repo/$b/etc/passwd"
    show "curl -s http://127.0.0.1:8080/assets/repo/$b/database.ini"
    show "curl -s http://127.0.0.1:8081/assets/repo/$b/etc/passwd | head -n 2"
fi

start "openQArun: archive with the link leak -> /etc/openqa/openqa.ini followed by the entry leak/x, which unzip cannot write"
python3.12 /opt/e2e/mkzip.py link-then-unzip-error $F/archive.zip
show "comment 1"
finish
[ -n "$b" ] && show "http /assets/repo/$b/leak"

start "openQArun: archive without a repo directory"
python3.12 /opt/e2e/mkzip.py no-repo-directory $F/archive.zip
show "comment 1"
finish
