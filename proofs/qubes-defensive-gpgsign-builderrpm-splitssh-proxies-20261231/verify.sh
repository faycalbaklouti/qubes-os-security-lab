#!/bin/bash
# Checks every claim of this bundle against the base commits.
#
# For the eight repositories the script
#   1. applies the patches with "git am" to a clone of the base commit,
#      once for every number of applied patches, and compares every tree with
#      trees.json,
#   2. checks the author of every patch and that none has a Co-authored-by
#      trailer,
#   3. runs the harness (or, for qubes-app-linux-input-proxy and
#      qubes-builderv2-github, their unit tests) on every state: the cases that
#      a fix is for must fail before it and pass after it, and exactly those
#      named below,
#   4. checks the syntax and the shellcheck, black and pylint results of the
#      changed files, builds the C code and runs the libFuzzer target of the
#      input-proxy receiver on its seed corpus,
#   5. runs the scripts in harnesses/evidence/, which show what two findings
#      without a full patch depend on.
#
# The checkouts under QUBES_REPOS_DIR are only read. The script works in a
# temporary directory that it removes when it ends.
#
# QUBES_REPOS_DIR  directory with checkouts of the eight repositories at or
#                  after their base commits (default: the work/ directory next
#                  to this one)
# QUBES_DEPS_DIR   directory with qubes-builderv2 (a checkout without its
#                  submodule, named qubes-builderv2) and venv (a virtual
#                  environment with pytest, PyGithub, pathspec and
#                  pytest-asyncio); default: _deps in the work/ directory. The
#                  unit tests of qubes-builderv2-github are skipped, and say
#                  so, without them.
#
# Needs: git, python3, bash, gcc, make, gpg, rpm, rpmbuild, rpm2cpio, cpio,
# gawk, curl, wget, ssh-keygen, ssh-agent and ssh-add. Optional (a check is skipped, and
# says so, without them): shellcheck, black, pylint, clang (with libFuzzer).
# The group agent of the split-ssh harness needs root.
#
# Exit status: 0 if every check gives the expected result, and then the last
# line of the output is "ALL CHECKS PASSED".

OUT="$(cd "$(dirname "$0")" && pwd)"
REPOS_DIR="${QUBES_REPOS_DIR:-$OUT/../work}"
DEPS_DIR="${QUBES_DEPS_DIR:-$OUT/../work/_deps}"
BUILDERV2_URL="$DEPS_DIR/qubes-builderv2"
VENV_PYTHON="$DEPS_DIR/venv/bin/python"
RUN="$(mktemp -d /tmp/verify-bundle.XXXXXX)" || exit 1
# the harness of split-ssh runs commands as another user in this directory
chmod 755 "$RUN"
mkdir "$RUN/tmp" "$RUN/home"
# gpg homes of the harnesses and everything git writes stay inside $RUN
export TMPDIR="$RUN/tmp" HOME="$RUN/home" LC_ALL=C PYTHONDONTWRITEBYTECODE=1

cleanup() {
    local pid
    for pid in $(ps -eo pid=,args= | awk -v run="$RUN" 'index($0, run) && ($2 ~ /gpg-agent$/ || $2 ~ /ssh-agent$/) { print $1 }'); do
        kill "$pid" 2> /dev/null
    done
    rm -rf "$RUN"
}
trap cleanup EXIT

AUTHOR='faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>'
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
FAILURES=0

section() { printf '\n######## %s\n' "$*"; }
ok() { echo "ok: $*"; }
fail() { echo "FAIL: $*"; FAILURES=$((FAILURES + 1)); }
skip() { echo "SKIP: $*"; }
json() { python3 -c "import json; d=json.load(open('$OUT/trees.json')); $1"; }

for tool in git python3 bash gcc make gpg rpm rpmbuild rpm2cpio cpio gawk curl wget ssh-keygen ssh-agent ssh-add; do
    command -v "$tool" > /dev/null || { echo "missing tool: $tool"; exit 2; }
done

# clone_at NAME DIR N: clone of the base commit of NAME with its first N patches applied
clone_at() {
    local name="$1" dir="$2" count="$3" base patch i=0
    base="$(json "print(d['$name']['base_commit'])")"
    git clone -q --shared --no-checkout "$REPOS_DIR/$name" "$RUN/$dir" || { fail "cannot clone $name"; return 1; }
    git -C "$RUN/$dir" checkout -q --detach "$base" || { fail "$name has no commit $base"; return 1; }
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$i" -lt "$count" ]] || break
        git -C "$RUN/$dir" "${GIT_ID[@]}" am -q --whitespace=nowarn "$OUT/$patch" ||
            { fail "cannot apply $patch"; return 1; }
        i=$((i + 1))
    done
}

# clones_for NAME SHORT COUNT: clones SHORT-0 (base) to SHORT-COUNT (all patches)
clones_for() {
    local n
    for ((n = 0; n <= $3; n++)); do clone_at "$1" "$2-$n" "$n" || return 1; done
}

# check_trees NAME DIR: every tree after a patch is the one in trees.json
check_trees() {
    local name="$1" dir="$2" want got n count
    count="$(json "print(len(d['$name']['commits']))")"
    for ((n = 1; n <= count; n++)); do
        want="$(json "print(d['$name']['commits'][$n - 1]['tree'])")"
        got="$(git -C "$RUN/$dir" rev-parse "HEAD~$((count - n))^{tree}")"
        if [[ "$want" == "$got" ]]; then
            ok "$name: tree after patch $n is $got"
        else
            fail "$name: tree after patch $n is $got, trees.json has $want"
        fi
    done
    want="$(json "print(d['$name']['head_tree'])")"
    got="$(git -C "$RUN/$dir" rev-parse 'HEAD^{tree}')"
    if [[ "$want" == "$got" ]]; then ok "$name: head tree $got"; else fail "$name: head tree $got, trees.json has $want"; fi
}

# check_authors NAME: author of every patch, and no Co-authored-by anywhere
check_authors() {
    local name="$1" patch bad=0
    for patch in $(json "
for c in d['$name']['commits']: print(c['patch'])"); do
        [[ "$(sed -n 's/^From: //p' "$OUT/$patch" | head -n 1)" == "$AUTHOR" ]] || { fail "author of $patch"; bad=1; }
        if grep -qi 'co-authored-by:' "$OUT/$patch"; then fail "Co-authored-by in $patch"; bad=1; fi
    done
    [[ "$bad" -eq 0 ]] && ok "$name: every patch is by $AUTHOR and has no Co-authored-by trailer"
}

# expect_cases LABEL HARNESS DIR GROUP EXPECTED: the cases of the harness group
# that fail are the ones in EXPECTED (names, sorted, each followed by ;)
expect_cases() {
    local label="$1" harness="$2" dir="$3" group="$4" want="$5" log got passed
    log="$RUN/log-$RANDOM"
    bash "$harness" "$RUN/$dir" "$group" > "$log" 2> /dev/null
    if grep -q '^SKIP' "$log"; then
        skip "$label: $(grep '^SKIP' "$log" | head -n 1)"
        return
    fi
    got="$(sed -n 's/^FAIL \(.*\): got .*/\1/p' "$log" | sort | tr '\n' ';')"
    passed="$(grep -c '^PASS' "$log")"
    if [[ "$got" == "$want" ]]; then
        ok "$label: ${want:+fails in }${want:-passes} [$passed cases pass]"
    else
        fail "$label: failing cases are '$got', expected '$want'"
    fi
}

section "qubes-app-linux-gpg-sign"
N=qubes-app-linux-gpg-sign
clones_for $N gs 4 || true
if [[ -d "$RUN/gs-4" ]]; then
    check_trees $N gs-4
    check_authors $N
    expect_cases "qubes-app-linux-gpg-sign: base, group unchanged" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-0 unchanged ''
    expect_cases "qubes-app-linux-gpg-sign: base, group config" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-0 config 'local-user in gpg.conf: only the requested key signs;output in gpg.conf: no file is written;output in gpg.conf: the second call succeeds;output in gpg.conf: the signature is on stdout;'
    expect_cases "qubes-app-linux-gpg-sign: base, group clean" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-0 clean 'make clean removes every file that make all builds;make install after make clean installs no binary;'
    expect_cases "qubes-app-linux-gpg-sign: base, group flags" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-0 flags 'LDFLAGS reach the linker;'
    expect_cases "qubes-app-linux-gpg-sign: base, group script" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-0 script 'no file calls the removed qubes.GpgSign service;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 1 (ignore gpg.conf when signing), group unchanged" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-1 unchanged ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 1 (ignore gpg.conf when signing), group config" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-1 config ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 1 (ignore gpg.conf when signing), group clean" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-1 clean 'make clean removes every file that make all builds;make install after make clean installs no binary;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 1 (ignore gpg.conf when signing), group flags" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-1 flags 'LDFLAGS reach the linker;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 1 (ignore gpg.conf when signing), group script" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-1 script 'no file calls the removed qubes.GpgSign service;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 2 (remove the service binaries in make clean), group unchanged" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-2 unchanged ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 2 (remove the service binaries in make clean), group config" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-2 config ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 2 (remove the service binaries in make clean), group clean" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-2 clean ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 2 (remove the service binaries in make clean), group flags" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-2 flags 'LDFLAGS reach the linker;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 2 (remove the service binaries in make clean), group script" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-2 script 'no file calls the removed qubes.GpgSign service;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 3 (use LDFLAGS when linking), group unchanged" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-3 unchanged ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 3 (use LDFLAGS when linking), group config" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-3 config ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 3 (use LDFLAGS when linking), group clean" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-3 clean ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 3 (use LDFLAGS when linking), group flags" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-3 flags ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 3 (use LDFLAGS when linking), group script" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-3 script 'no file calls the removed qubes.GpgSign service;'
    expect_cases "qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group unchanged" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-4 unchanged ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group config" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-4 config ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group clean" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-4 clean ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group flags" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-4 flags ''
    expect_cases "qubes-app-linux-gpg-sign: after patch 4 (remove the client script for qubes.GpgSign), group script" "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" gs-4 script ''
fi

section "qubes-builder-rpm"
N=qubes-builder-rpm
clones_for $N br 5 || true
if [[ -d "$RUN/br-5" ]]; then
    check_trees $N br-5
    check_authors $N
    expect_cases "qubes-builder-rpm: base, group changelog" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-0 changelog '%(...) in a subject is not run;%(...) in an author name is not run;%(...) in the URL is not run;a % in a subject stays in the changelog;an unclosed %{ in a subject stays in the changelog;an unclosed %{ in a subject: rpm reads the spec;'
    expect_cases "qubes-builder-rpm: base, group srpm" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-0 srpm 'srpm_packages returns the package list of the SRPM;'
    expect_cases "qubes-builder-rpm: base, group exist" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-0 exist 'REPO_PROXY: a file that only the proxy answers for is found;REPO_PROXY: the request went to the proxy;an answer without a reason phrase is a found file;'
    expect_cases "qubes-builder-rpm: base, group sanitize" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-0 sanitize 'an underscore stays;plus signs stay;'
    expect_cases "qubes-builder-rpm: base, group chroot" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-0 chroot 'no mirror: no temporary file is left;'
    expect_cases "qubes-builder-rpm: after patch 1 (escape % in the generated changelog), group changelog" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-1 changelog ''
    expect_cases "qubes-builder-rpm: after patch 1 (escape % in the generated changelog), group srpm" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-1 srpm 'srpm_packages returns the package list of the SRPM;'
    expect_cases "qubes-builder-rpm: after patch 1 (escape % in the generated changelog), group exist" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-1 exist 'REPO_PROXY: a file that only the proxy answers for is found;REPO_PROXY: the request went to the proxy;an answer without a reason phrase is a found file;'
    expect_cases "qubes-builder-rpm: after patch 1 (escape % in the generated changelog), group sanitize" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-1 sanitize 'an underscore stays;plus signs stay;'
    expect_cases "qubes-builder-rpm: after patch 1 (escape % in the generated changelog), group chroot" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-1 chroot 'no mirror: no temporary file is left;'
    expect_cases "qubes-builder-rpm: after patch 2 (fix the package list of an SRPM), group changelog" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-2 changelog ''
    expect_cases "qubes-builder-rpm: after patch 2 (fix the package list of an SRPM), group srpm" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-2 srpm ''
    expect_cases "qubes-builder-rpm: after patch 2 (fix the package list of an SRPM), group exist" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-2 exist 'REPO_PROXY: a file that only the proxy answers for is found;REPO_PROXY: the request went to the proxy;an answer without a reason phrase is a found file;'
    expect_cases "qubes-builder-rpm: after patch 2 (fix the package list of an SRPM), group sanitize" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-2 sanitize 'an underscore stays;plus signs stay;'
    expect_cases "qubes-builder-rpm: after patch 2 (fix the package list of an SRPM), group chroot" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-2 chroot 'no mirror: no temporary file is left;'
    expect_cases "qubes-builder-rpm: after patch 3 (check the sources file with curl), group changelog" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-3 changelog ''
    expect_cases "qubes-builder-rpm: after patch 3 (check the sources file with curl), group srpm" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-3 srpm ''
    expect_cases "qubes-builder-rpm: after patch 3 (check the sources file with curl), group exist" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-3 exist ''
    expect_cases "qubes-builder-rpm: after patch 3 (check the sources file with curl), group sanitize" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-3 sanitize 'an underscore stays;plus signs stay;'
    expect_cases "qubes-builder-rpm: after patch 3 (check the sources file with curl), group chroot" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-3 chroot 'no mirror: no temporary file is left;'
    expect_cases "qubes-builder-rpm: after patch 4 (keep underscores and plus signs in source file names), group changelog" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-4 changelog ''
    expect_cases "qubes-builder-rpm: after patch 4 (keep underscores and plus signs in source file names), group srpm" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-4 srpm ''
    expect_cases "qubes-builder-rpm: after patch 4 (keep underscores and plus signs in source file names), group exist" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-4 exist ''
    expect_cases "qubes-builder-rpm: after patch 4 (keep underscores and plus signs in source file names), group sanitize" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-4 sanitize ''
    expect_cases "qubes-builder-rpm: after patch 4 (keep underscores and plus signs in source file names), group chroot" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-4 chroot 'no mirror: no temporary file is left;'
    expect_cases "qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group changelog" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-5 changelog ''
    expect_cases "qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group srpm" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-5 srpm ''
    expect_cases "qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group exist" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-5 exist ''
    expect_cases "qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group sanitize" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-5 sanitize ''
    expect_cases "qubes-builder-rpm: after patch 5 (do not leave a temporary file for CentOS Stream builds), group chroot" "$OUT/harnesses/qubes-builder-rpm/scripts.sh" br-5 chroot ''
fi

section "qubes-app-linux-usb-proxy"
N=qubes-app-linux-usb-proxy
clones_for $N up 2 || true
if [[ -d "$RUN/up-2" ]]; then
    check_trees $N up-2
    check_authors $N
    expect_cases "qubes-app-linux-usb-proxy: base, group export" "$OUT/harnesses/qubes-app-linux-usb-proxy/scripts.sh" up-0 export 'bound to usbip-host, QUBES_USB_RESET: one reset;bound to usbip-host, usb-reset-on-attach: one reset;'
    expect_cases "qubes-app-linux-usb-proxy: base, group import" "$OUT/harnesses/qubes-app-linux-usb-proxy/scripts.sh" up-0 import 'attach and detach: the state file is gone at the end;attach timeout: the state file is gone;'
    expect_cases "qubes-app-linux-usb-proxy: after patch 1 (reset a device that stays bound to usbip-host), group export" "$OUT/harnesses/qubes-app-linux-usb-proxy/scripts.sh" up-1 export ''
    expect_cases "qubes-app-linux-usb-proxy: after patch 1 (reset a device that stays bound to usbip-host), group import" "$OUT/harnesses/qubes-app-linux-usb-proxy/scripts.sh" up-1 import 'attach and detach: the state file is gone at the end;attach timeout: the state file is gone;'
    expect_cases "qubes-app-linux-usb-proxy: after patch 2 (remove the state file when usb-import ends), group export" "$OUT/harnesses/qubes-app-linux-usb-proxy/scripts.sh" up-2 export ''
    expect_cases "qubes-app-linux-usb-proxy: after patch 2 (remove the state file when usb-import ends), group import" "$OUT/harnesses/qubes-app-linux-usb-proxy/scripts.sh" up-2 import ''
fi

section "qubes-app-linux-split-ssh"
N=qubes-app-linux-split-ssh
clones_for $N ss 3 || true
if [[ -d "$RUN/ss-3" ]]; then
    check_trees $N ss-3
    check_authors $N
    expect_cases "qubes-app-linux-split-ssh: base, group agent" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-0 agent 'a home without ~/.ssh: identities.d belongs to the user;a home without ~/.ssh: ~/.ssh belongs to the user;a link to a directory of root: start-agent fails;a link to a directory of root: the directory keeps its owner and mode;'
    expect_cases "qubes-app-linux-split-ssh: base, group enroll" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-0 enroll 'enroll at the end of input: succeeds;enroll with y: the agent holds the key and its certificate;enroll with y: the certificate is in the identities directory;'
    expect_cases "qubes-app-linux-split-ssh: after patch 1 (create the agent key directory as the user), group agent" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-1 agent ''
    expect_cases "qubes-app-linux-split-ssh: after patch 1 (create the agent key directory as the user), group enroll" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-1 enroll 'enroll at the end of input: succeeds;enroll with y: the agent holds the key and its certificate;enroll with y: the certificate is in the identities directory;'
    expect_cases "qubes-app-linux-split-ssh: after patch 2 (do not stop at the end of input in enroll), group agent" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-2 agent ''
    expect_cases "qubes-app-linux-split-ssh: after patch 2 (do not stop at the end of input in enroll), group enroll" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-2 enroll 'enroll with y: the agent holds the key and its certificate;enroll with y: the certificate is in the identities directory;'
    expect_cases "qubes-app-linux-split-ssh: after patch 3 (enroll the certificate of a key), group agent" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-3 agent ''
    expect_cases "qubes-app-linux-split-ssh: after patch 3 (enroll the certificate of a key), group enroll" "$OUT/harnesses/qubes-app-linux-split-ssh/scripts.sh" ss-3 enroll ''
fi

section "qubes-video-companion"
N=qubes-video-companion
clones_for $N vc 4 || true
if [[ -d "$RUN/vc-4" ]]; then
    check_trees $N vc-4
    check_authors $N
    expect_cases "qubes-video-companion: base, group detach" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-0 detach 'a process that ignores SIGTERM: the detach fails;a process that ignores SIGTERM: the detach says why;a process that is gone: the entry of the webcam is cleared;a process that needs time to exit: it has exited when the detach returns;'
    expect_cases "qubes-video-companion: base, group destroy" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-0 destroy 'notify-send missing: the removal is retried and succeeds;'
    expect_cases "qubes-video-companion: base, group receiver" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-0 receiver 'instance argument without a plus sign: the qrexec argument is empty;'
    expect_cases "qubes-video-companion: after patch 1 (clear the QubesDB entry of a webcam whose process died), group detach" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-1 detach 'a process that ignores SIGTERM: the detach fails;a process that ignores SIGTERM: the detach says why;a process that needs time to exit: it has exited when the detach returns;'
    expect_cases "qubes-video-companion: after patch 1 (clear the QubesDB entry of a webcam whose process died), group destroy" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-1 destroy 'notify-send missing: the removal is retried and succeeds;'
    expect_cases "qubes-video-companion: after patch 1 (clear the QubesDB entry of a webcam whose process died), group receiver" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-1 receiver 'instance argument without a plus sign: the qrexec argument is empty;'
    expect_cases "qubes-video-companion: after patch 2 (wait for webcam.py to exit on detach), group detach" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-2 detach ''
    expect_cases "qubes-video-companion: after patch 2 (wait for webcam.py to exit on detach), group destroy" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-2 destroy 'notify-send missing: the removal is retried and succeeds;'
    expect_cases "qubes-video-companion: after patch 2 (wait for webcam.py to exit on detach), group receiver" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-2 receiver 'instance argument without a plus sign: the qrexec argument is empty;'
    expect_cases "qubes-video-companion: after patch 3 (retry the device removal when notify-send is missing), group detach" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-3 detach ''
    expect_cases "qubes-video-companion: after patch 3 (retry the device removal when notify-send is missing), group destroy" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-3 destroy ''
    expect_cases "qubes-video-companion: after patch 3 (retry the device removal when notify-send is missing), group receiver" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-3 receiver 'instance argument without a plus sign: the qrexec argument is empty;'
    expect_cases "qubes-video-companion: after patch 4 (do not take the qube name for a resolution), group detach" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-4 detach ''
    expect_cases "qubes-video-companion: after patch 4 (do not take the qube name for a resolution), group destroy" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-4 destroy ''
    expect_cases "qubes-video-companion: after patch 4 (do not take the qube name for a resolution), group receiver" "$OUT/harnesses/qubes-video-companion/scripts.sh" vc-4 receiver ''
fi

section "qubes-secpack"
N=qubes-secpack
clones_for $N sp 3 || true
if [[ -d "$RUN/sp-3" ]]; then
    check_trees $N sp-3
    check_authors $N
    expect_cases "qubes-secpack: base, group combine" "$OUT/harnesses/qubes-secpack/utils.sh" sp-0 combine 'a comment before the first transaction is skipped;a file as input and output: the combined transaction replaces it;a file of comments only is kept when it is also the output;a malformed second transaction: the file is kept when it is also the output;a malformed second transaction: the output is not created;an empty line before the first transaction is skipped;an input of comments only is a usage error and creates no output;'
    expect_cases "qubes-secpack: base, group freshness" "$OUT/harnesses/qubes-secpack/utils.sh" sp-0 freshness 'an orphan comes first: the block printed;'
    expect_cases "qubes-secpack: after patch 1 (skip comments before the first transaction), group combine" "$OUT/harnesses/qubes-secpack/utils.sh" sp-1 combine 'a file as input and output: the combined transaction replaces it;a file of comments only is kept when it is also the output;a malformed second transaction: the file is kept when it is also the output;a malformed second transaction: the output is not created;an input of comments only is a usage error and creates no output;'
    expect_cases "qubes-secpack: after patch 1 (skip comments before the first transaction), group freshness" "$OUT/harnesses/qubes-secpack/utils.sh" sp-1 freshness 'an orphan comes first: the block printed;'
    expect_cases "qubes-secpack: after patch 2 (open the output file after combining the transactions), group combine" "$OUT/harnesses/qubes-secpack/utils.sh" sp-2 combine ''
    expect_cases "qubes-secpack: after patch 2 (open the output file after combining the transactions), group freshness" "$OUT/harnesses/qubes-secpack/utils.sh" sp-2 freshness 'an orphan comes first: the block printed;'
    expect_cases "qubes-secpack: after patch 3 (print a main chain block in proof_of_freshness), group combine" "$OUT/harnesses/qubes-secpack/utils.sh" sp-3 combine ''
    expect_cases "qubes-secpack: after patch 3 (print a main chain block in proof_of_freshness), group freshness" "$OUT/harnesses/qubes-secpack/utils.sh" sp-3 freshness ''
fi

section "qubes-builderv2-github: unit tests"
N=qubes-builderv2-github
clones_for $N bg 4 || true
if [[ -d "$RUN/bg-4" ]]; then
    check_trees $N bg-4
    check_authors $N
    if [[ -x "$VENV_PYTHON" && -d "$BUILDERV2_URL" ]]; then
        # expect_pytest LABEL DIR EXPECTED: the unit tests of the head, run on DIR
        expect_pytest() {
            local label="$1" dir="$2" want="$3" log got
            log="$RUN/log-$RANDOM"
            [[ "$dir" == bg-4 ]] || cp "$RUN/bg-4/tests/test_unit.py" "$RUN/$dir/tests/test_unit.py"
            (cd "$RUN/$dir" && CI_QUBES_BUILDER_URL="$BUILDERV2_URL" "$VENV_PYTHON" -m pytest -q tests/test_unit.py -p no:cacheprovider) > "$log" 2>&1
            got="$(sed -n 's/^FAILED tests\/test_unit.py::\([^ ]*\).*/\1/p' "$log" | sort | tr '\n' ';')"
            if [[ "$got" == "$want" ]]; then
                ok "$label: ${want:+fails in }${want:-passes} [$(tail -n 1 "$log" | sed 's/ in [0-9.]*s.*$//')]"
            else
                fail "$label: failing tests are '$got', expected '$want'"
                tail -n 15 "$log"
            fi
        }
        expect_pytest "qubes-builderv2-github: base, with the new tests" bg-0 'test_action_component_build_keeps_a_result_per_distribution;test_report_parse_build_log_path_rejects_unsafe_paths;'
        expect_pytest "qubes-builderv2-github: after patch 1 (results per distribution)" bg-1 'test_report_parse_build_log_path_rejects_unsafe_paths;'
        expect_pytest "qubes-builderv2-github: after patch 3 (log paths)" bg-3 ''
        expect_pytest "qubes-builderv2-github: all patches" bg-4 ''
        # test_command.py runs github-command.py with /usr/bin/python3, which needs PyGithub
        site_packages="$(compgen -G "$DEPS_DIR/venv/lib/python*/site-packages" | head -n 1)"
        for dir in bg-0 bg-4; do
            (cd "$RUN/$dir" && PYTHONPATH="$site_packages" CI_QUBES_BUILDER_URL="$BUILDERV2_URL" "$VENV_PYTHON" -m pytest -q tests/test_command.py -p no:cacheprovider) > "$RUN/test-command.log" 2>&1
            if [[ "$(tail -n 1 "$RUN/test-command.log" | sed 's/ in [0-9.]*s.*$//')" == "8 passed" ]]; then
                ok "qubes-builderv2-github: tests/test_command.py passes with the venv on PYTHONPATH, $([[ "$dir" == bg-0 ]] && echo "base commit" || echo "all patches") [8 passed]"
            else
                fail "qubes-builderv2-github: tests/test_command.py on $dir"; tail -n 15 "$RUN/test-command.log"
            fi
        done
    else
        skip "qubes-builderv2-github: the unit tests need $VENV_PYTHON and $BUILDERV2_URL"
    fi
fi

section "qubes-app-linux-input-proxy: unit tests"
N=qubes-app-linux-input-proxy
clones_for $N ip 5 || true
if [[ -d "$RUN/ip-5" ]]; then
    check_trees $N ip-5
    check_authors $N
    # expect_unittest LABEL DIR EXPECTED: the unit tests of the head, run on DIR
    expect_unittest() {
        local label="$1" dir="$2" want="$3" log got
        log="$RUN/log-$RANDOM"
        mkdir -p "$RUN/$dir/tests"
        [[ "$dir" == ip-5 ]] || cp "$RUN/ip-5/tests/test_receiver.py" "$RUN/$dir/tests/test_receiver.py"
        (cd "$RUN/$dir" && python3 -m unittest tests.test_receiver) > "$log" 2>&1
        got="$(sed -n 's/^\(FAIL\|ERROR\): \([a-z0-9_]*\) (tests.test_receiver.\([A-Za-z0-9_]*\)\..*/\3.\2/p' "$log" | sort | tr '\n' ';')"
        if [[ "$got" == "$want" ]]; then
            ok "$label: ${want:+fails in }${want:-passes} [$(grep -E '^(Ran|OK|FAILED)' "$log" | sed 's/ in [0-9.]*s$//' | tr '\n' ' ')]"
        else
            fail "$label: failing tests are '$got', expected '$want'"
            tail -n 15 "$log"
        fi
    }
    expect_unittest "qubes-app-linux-input-proxy: base, with the new tests" ip-0 'TC_00_Receiver.test_003_stream_ends_in_hello;TC_00_Receiver.test_004_stream_ends_after_hello;TC_00_Receiver.test_005_stream_ends_in_device_description;TC_00_Receiver.test_006_stream_ends_in_longer_device_description;TC_00_Receiver.test_008_stream_ends_in_event;TC_00_Receiver.test_009_verbose_takes_no_argument;TC_00_Receiver.test_010_vendor_and_product_are_16_bit_hex_numbers;'
    expect_unittest "qubes-app-linux-input-proxy: after patch 1 (cut streams)" ip-1 'TC_00_Receiver.test_009_verbose_takes_no_argument;TC_00_Receiver.test_010_vendor_and_product_are_16_bit_hex_numbers;'
    expect_unittest "qubes-app-linux-input-proxy: after patch 3 (-v)" ip-3 'TC_00_Receiver.test_010_vendor_and_product_are_16_bit_hex_numbers;'
    expect_unittest "qubes-app-linux-input-proxy: after patch 4 (vendor and product IDs)" ip-4 ''
    expect_unittest "qubes-app-linux-input-proxy: all patches" ip-5 ''
    if (cd "$RUN/ip-5" && make -C src CC='gcc -fsanitize=address,undefined' all > "$RUN/ip-gcc.log" 2>&1); then
        ok "input-proxy: make -C src builds with gcc, ASan, UBSan and the -Werror of its Makefile"
    else
        fail "input-proxy: make -C src with gcc"; tail -n 10 "$RUN/ip-gcc.log"
    fi
    make -C "$RUN/ip-5/src" clean > /dev/null 2>&1
    if command -v clang > /dev/null; then
        if make -C "$RUN/ip-5/src" CC='clang -fsanitize=address,undefined' all > "$RUN/ip-clang.log" 2>&1; then
            ok "input-proxy: make -C src builds with clang, ASan, UBSan and the -Werror of its Makefile"
        else
            fail "input-proxy: make -C src with clang"; tail -n 10 "$RUN/ip-clang.log"
        fi
        # the libFuzzer target of the receiver, as in the repository's guide
        make -C "$RUN/ip-5/src" clean > /dev/null 2>&1
        if (cd "$RUN/ip-5/fuzz" && CC=clang CXX=clang++ CFLAGS='-g -O1 -fsanitize=fuzzer-no-link,address -DFUZZING_BUILD_MODE_UNSAFE_FOR_PRODUCTION' CXXFLAGS=-fsanitize=address LIB_FUZZING_ENGINE=-fsanitize=fuzzer make input-proxy-receiver_fuzzer > "$RUN/ip-fuzz-build.log" 2>&1); then
            if (cd "$RUN/ip-5/fuzz" && ASAN_OPTIONS=detect_leaks=1 ./input-proxy-receiver_fuzzer -runs=20000 seed-corpus-in > "$RUN/ip-fuzz.log" 2>&1); then
                ok "input-proxy: the fuzzer target runs 20000 times on the seed corpus without a finding [$(grep '^Done' "$RUN/ip-fuzz.log" | sed 's/ in [0-9]* second.*//')]"
            else
                fail "input-proxy: the fuzzer found something"; tail -n 15 "$RUN/ip-fuzz.log"
            fi
        else
            skip "input-proxy: clang has no libFuzzer here"
        fi
    else
        skip "clang is not installed"
    fi
fi

section "the code as it ships"
if [[ -d "$RUN/gs-4" ]]; then
    if make -C "$RUN/gs-4" clean all > "$RUN/gs-build.log" 2>&1 && [[ -x "$RUN/gs-4/_build/qubes.GpgBinarySign" ]]; then
        ok "gpg-sign: make clean all builds the three services"
    else
        fail "gpg-sign: make clean all"; tail -n 10 "$RUN/gs-build.log"
    fi
    if command -v clang > /dev/null; then
        if CC=clang bash "$OUT/harnesses/qubes-app-linux-gpg-sign/signer.sh" "$RUN/gs-4" all > "$RUN/gs-clang.log" 2>&1; then
            ok "gpg-sign: the whole harness passes with clang, ASan and UBSan [$(grep -c '^PASS' "$RUN/gs-clang.log") cases pass]"
        else
            fail "gpg-sign: harness with clang"; grep '^FAIL' "$RUN/gs-clang.log"
        fi
    else
        skip "clang is not installed"
    fi
fi

# check_syntax DIR FILE...: the files parse with the shell or Python of their first line
check_syntax() {
    local dir="$1" file shell
    shift
    for file in "$@"; do
        case "$(head -n 1 "$RUN/$dir/$file")" in
            *bash*) shell="bash" ;;
            *python*) shell="python" ;;
            *) shell="sh" ;;
        esac
        if [[ "$shell" == python ]]; then
            if python3 -c "import ast, sys; ast.parse(open(sys.argv[1]).read())" "$RUN/$dir/$file"; then ok "$file: parses"; else fail "$file: syntax"; fi
        elif "$shell" -n "$RUN/$dir/$file"; then
            ok "$file: $shell -n"
        else
            fail "$file: $shell -n"
        fi
    done
}
# same_findings BASE HEAD FILE...: shellcheck gives the same findings before and after
same_findings() {
    local base="$1" head="$2" file before after
    shift 2
    for file in "$@"; do
        before="$(cd "$RUN/$base" && shellcheck -x -e SC1117 -f gcc "$file" 2> /dev/null | sed -E 's/^[^ ]* //' | sort | tr '\n' ';')"
        after="$(cd "$RUN/$head" && shellcheck -x -e SC1117 -f gcc "$file" 2> /dev/null | sed -E 's/^[^ ]* //' | sort | tr '\n' ';')"
        if [[ "$before" == "$after" ]]; then ok "$file: shellcheck reports the same findings before and after"; else fail "$file: shellcheck findings changed: '$before' -> '$after'"; fi
    done
}

section "changed files"
check_syntax br-5 scripts/generate-changelog scripts/functions.sh scripts/prepare-chroot-base
check_syntax up-2 src/usb-export src/usb-import
check_syntax ss-3 src/split-ssh src/start-agent
check_syntax vc-4 qubes-rpc/services/qvc.WebcamDetach receiver/qubes-video-companion receiver/destroy.py
check_syntax sp-3 utils/multisigntx-combine utils/proof_of_freshness.py
if command -v shellcheck > /dev/null; then
    same_findings br-0 br-5 scripts/generate-changelog scripts/functions.sh scripts/prepare-chroot-base
    same_findings up-0 up-2 src/usb-export src/usb-import
    same_findings ss-0 ss-3 src/split-ssh src/start-agent
    same_findings vc-0 vc-4 qubes-rpc/services/qvc.WebcamDetach receiver/qubes-video-companion
    if shellcheck "$OUT"/harnesses/*/*.sh; then ok "harness scripts: shellcheck is clean"; else fail "harness scripts: shellcheck"; fi
else
    skip "shellcheck is not installed"
fi
if command -v black > /dev/null; then
    if (cd "$RUN/bg-4" && black -l80 --check githubbuilder/command_report.py githubbuilder/action.py tests/test_unit.py > "$RUN/black.log" 2>&1); then
        ok "builderv2-github: black -l80 is clean on the changed files"
    else
        fail "builderv2-github: black"; cat "$RUN/black.log"
    fi
    if (cd "$RUN/ip-5" && black -l80 --check tests/test_receiver.py > "$RUN/black.log" 2>&1); then
        ok "input-proxy: black -l80 is clean on the new test module"
    else
        fail "input-proxy: black"; cat "$RUN/black.log"
    fi
else
    skip "black is not installed"
fi
if python3 -m pylint --version > /dev/null 2>&1; then
    pylint_rating() { (cd "$RUN/$1" && PYTHONPATH=ci/test-packages python3 -m pylint receiver/destroy.py 2>&1 | sed -n 's/^Your code has been rated at \([0-9.]*\)\/10.*/\1/p'); }
    if [[ "$(pylint_rating vc-0)" == "$(pylint_rating vc-4)" ]]; then ok "video-companion: pylint rates receiver/destroy.py $(pylint_rating vc-4)/10 before and after"; else fail "video-companion: pylint rating changed"; fi
else
    skip "pylint is not installed"
fi

section "evidence for the findings without a full patch"
run_evidence() { # LABEL WANT CMD...
    local label="$1" want="$2" got
    shift 2
    got="$("$@" 2> /dev/null | tail -n 1)"
    if [[ "$got" == "$want" ]]; then ok "$label"; else fail "$label: got '$got', expected '$want'"; fi
}
if [[ -d "$RUN/gs-0" && -d "$RUN/gs-4" ]]; then
    run_evidence "gpg-sign: pinentry-mode loopback and passphrase-file in gpg.conf sign before the first patch" works \
        bash "$OUT/harnesses/evidence/gpg-sign-passphrase-file.sh" "$RUN/gs-0"
    run_evidence "gpg-sign: they do not after it (the cost of ignoring gpg.conf)" fails \
        bash "$OUT/harnesses/evidence/gpg-sign-passphrase-file.sh" "$RUN/gs-4"
fi
if [[ -d "$RUN/bg-4" ]]; then
    if bash "$OUT/harnesses/evidence/update-qubes-builder.sh" "$RUN/bg-4" > "$RUN/evidence.log" 2>&1; then
        ok "builderv2-github: update-qubes-builder merges only commits of the maintainers' keyring [$(grep -c '^PASS' "$RUN/evidence.log") cases pass]"
    else
        fail "builderv2-github: update-qubes-builder"; grep '^FAIL' "$RUN/evidence.log"
    fi
fi

section "the bundle itself"
if grep -rInE 'HUN[T]-W4[1]|FI[X]-W4[1]|qubes-la[b]|aw[s][0-9]|/sr[v]/lanes|/tmp/deep-race[s]|([0-9]{1,3}\.){3}[0-9]{1,3}' "$OUT" --include='*.sh' --include='*.md' --include='*.json' --include='*.patch' --exclude=verification.log --exclude=style-check.log > "$RUN/leaks.log"; then
    fail "lane ids, lab names or addresses in the bundle"; cat "$RUN/leaks.log"
else
    ok "no lane ids, lab names or addresses in the scripts, patches, README and trees.json (verify.sh included)"
fi

section "result"
if [[ "$FAILURES" -eq 0 ]]; then
    echo "ALL CHECKS PASSED"
else
    echo "$FAILURES CHECKS FAILED"
fi
[[ "$FAILURES" -eq 0 ]]
