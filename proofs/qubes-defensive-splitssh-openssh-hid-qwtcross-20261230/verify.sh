#!/bin/bash
# Runs every check of this bundle before and after the fixes. The exit status is
# 0 only when each "before" run fails and each "after" run passes.
#
# "before" is the base commit of trees.json. "after" is the base with every
# patch of patches/<repository>/, applied with git am. The tree of each result
# is compared with trees.json. The checks are the programs in harnesses/: the
# eight repositories have no unit tests of their own that run without Qubes OS
# or Windows, so the harnesses run the real scripts, Makefiles, patches and
# Cython code against stand-ins for the services around them.
#
# Patches of files with CRLF line ends need git am --keep-cr, which this script uses.
#
# The checkouts in REPOS_DIR are only read: each run uses a shared clone in a
# scratch directory that is removed at the end, and TMPDIR points into it.
#
# REPOS_DIR        checkouts of the repositories of trees.json, directory
#                  names as the keys of trees.json; REPOS_ROOT is read when
#                  REPOS_DIR is unset (default: the directory repos two levels
#                  above this script). A repository missing there is also
#                  looked for in the directory repos next to REPOS_DIR.
# VERIFY_TMP       directory for the scratch files, must allow running programs,
#                  is created when missing and removed again when it was
#                  created here (default: TMPDIR, else /tmp)
# PWSH             PowerShell 7 executable (default: pwsh, else
#                  /tmp/pwsh7/pwsh/pwsh when that exists)
# OPENSSH_TARBALL  openssh-9.3p1.tar.gz   } optional local copies, otherwise the
# U2F_SDIST        python-u2flib-host-3.0.3.tar.gz } files in /tmp/dl, otherwise
# LOCKFILE_SDIST   lockfile-0.11.0.tar.gz  } the harness downloads them over https
#
# Needs: root (the split-ssh harness starts scripts as root and runs ssh-agent
# as the user daemon), git, gpg and gpgv, make, patch, gcc with AddressSanitizer
# and UBSan, Cython 3, python3 with lxml and the Python headers, shellcheck,
# xmllint, xz, socat, mingw-w64 gcc, PowerShell 7, and network access to
# cdn.openbsd.org and files.pythonhosted.org unless the three files above are
# given.
exec < /dev/null
DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$DIR" || exit 1
REPOS_DIR="${REPOS_DIR:-${REPOS_ROOT:-$(cd "$DIR/../../repos" 2>/dev/null && pwd || echo /path/to/repos)}}"
WORK=""
CREATED_TMP=""
cleanup() {
    [ -z "$WORK" ] || rm -rf "$WORK"
    [ -z "$CREATED_TMP" ] || rmdir "$CREATED_TMP" 2>/dev/null
}
trap cleanup EXIT
if [ -n "$VERIFY_TMP" ]; then
    [ -d "$VERIFY_TMP" ] || CREATED_TMP="$VERIFY_TMP"
    mkdir -p "$VERIFY_TMP" || exit 1
fi
WORK="$(mktemp -d "${VERIFY_TMP:-${TMPDIR:-/tmp}}/verifyXXXXXXXXXX")" || exit 1
export TMPDIR="$WORK/tmp"
mkdir "$TMPDIR" || exit 1
chmod 755 "$WORK" "$TMPDIR"
export PYTHONDONTWRITEBYTECODE=1 NO_COLOR=1
PWSH="${PWSH:-pwsh}"
if ! command -v "$PWSH" > /dev/null 2>&1 && [ -x /tmp/pwsh7/pwsh/pwsh ]; then
    PWSH=/tmp/pwsh7/pwsh/pwsh
fi
export PWSH
[ -n "$OPENSSH_TARBALL" ] || [ ! -f /tmp/dl/openssh-9.3p1.tar.gz ] || export OPENSSH_TARBALL=/tmp/dl/openssh-9.3p1.tar.gz
[ -n "$U2F_SDIST" ] || [ ! -f /tmp/dl/python-u2flib-host-3.0.3.tar.gz ] || export U2F_SDIST=/tmp/dl/python-u2flib-host-3.0.3.tar.gz
[ -n "$LOCKFILE_SDIST" ] || [ ! -f /tmp/dl/lockfile-0.11.0.tar.gz ] || export LOCKFILE_SDIST=/tmp/dl/lockfile-0.11.0.tar.gz
GIT_ID=(-c user.name=verify -c user.email=verify@example.invalid -c commit.gpgsign=false)
MISMATCHES=0

json() { python3 -c "import json,sys; d=json.load(open('$DIR/trees.json')); $1"; }
base_of() { json "print(d['$1']['base_commit'])"; }
tip_tree_of() { json "print(d['$1']['tip_tree'])"; }
patches_of() { json "
for c in d['$1']['commits']:
    print('$DIR/' + c['patch'])"; }
section() { printf '\n######## %s\n' "$*"; }

# repo_path REPO: the checkout of REPO in REPOS_DIR or in the repos directory next to it
repo_path() {
    local d
    for d in "$REPOS_DIR/$1" "$(dirname "$REPOS_DIR")/repos/$1"; do
        [ -d "$d/.git" ] || [ -f "$d/.git" ] || continue
        echo "$d"
        return 0
    done
    echo "no checkout of $1 in $REPOS_DIR" >&2
    return 1
}
# checkout REPO NAME KIND: shared clone at the base, with every patch when KIND is all
checkout() {
    local repo="$1" name="$2" p src
    src="$(repo_path "$repo")" || exit 1
    git clone -q --shared --no-checkout "$src" "$WORK/$name" || exit 1
    git -C "$WORK/$name" checkout -q --detach "$(base_of "$repo")" || exit 1
    [ "$3" = all ] || return 0
    for p in $(patches_of "$repo"); do
        git -C "$WORK/$name" "${GIT_ID[@]}" am -q --keep-cr --whitespace=nowarn "$p" || { echo "cannot apply $p"; exit 1; }
    done
}
tree_check() {
    local got want
    got="$(git -C "$WORK/$2" rev-parse 'HEAD^{tree}')"
    want="$(tip_tree_of "$1")"
    if [ "$got" = "$want" ]; then echo "$1: tree $got matches trees.json"; else
        echo "$1: tree $got, trees.json has $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# expect fail|pass LABEL COMMAND...
expect() {
    local want="$1" label="$2" rc
    shift 2
    "$@"
    rc=$?
    if { [ "$want" = pass ] && [ "$rc" -eq 0 ]; } || { [ "$want" = fail ] && [ "$rc" -ne 0 ]; }; then
        echo ">>> $label: exit status $rc, as expected ($want)"
    else
        echo ">>> $label: exit status $rc, expected $want"
        MISMATCHES=$((MISMATCHES + 1))
    fi
}
# harness TREE-DIR FILE: runs a harness, keeps the result lines, hides scratch paths
harness() {
    local out rc
    out="$(REPO_DIR="$WORK/$1" timeout 900 python3 "harnesses/$2" 2>&1)"
    rc=$?
    printf '%s\n' "$out" | sed -e "s|$DIR/||g" -e "s|$WORK|<scratch>|g" \
        | grep -E '(\.\.\. |^ +(ok|FAIL) |^(ok|FAIL|ERROR)$|^Ran |^OK|^FAILED|^(FAIL|ERROR): |^AssertionError)' \
        | cut -c1-230 | sed 's/^/    /'
    return "$rc"
}

# check REPO HARNESS: before and after runs
check() {
    local repo="$1" file="$2"
    section "$repo"
    checkout "$repo" "$repo-before" none
    checkout "$repo" "$repo-after" all
    tree_check "$repo" "$repo-after"
    expect fail "$repo before" harness "$repo-before" "$file"
    expect pass "$repo after" harness "$repo-after" "$file"
}

# count_shellcheck TREE FILE...: number of shellcheck findings
count_shellcheck() { local t="$1"; shift; ( cd "$WORK/$t" && shellcheck -x "$@" 2>/dev/null | grep -c '^In '; true ); }

check qubes-app-linux-split-ssh split_ssh_harness.py
section "qubes-app-linux-split-ssh: syntax and shellcheck"
for f in src/split-ssh src/start-agent src/start-forwarder; do
    expect pass "sh -n $f" sh -n "$WORK/qubes-app-linux-split-ssh-after/$f"
done
before="$(count_shellcheck qubes-app-linux-split-ssh-before src/split-ssh src/start-agent src/start-forwarder qubes-rpc/qubes.SshAgent)"
after="$(count_shellcheck qubes-app-linux-split-ssh-after src/split-ssh src/start-agent src/start-forwarder qubes-rpc/qubes.SshAgent)"
echo "shellcheck findings: $before before, $after after"
[ "$after" -le "$before" ] || MISMATCHES=$((MISMATCHES + 1))

check qubes-linux-scrypt scrypt_makefile_harness.py
check qubes-openssh openssh_harness.py
section "qubes-openssh: shell script"
expect pass "bash -n ssh-host-keys-migration.sh" bash -n "$WORK/qubes-openssh-after/ssh-host-keys-migration.sh"
before="$(count_shellcheck qubes-openssh-before ssh-host-keys-migration.sh)"
after="$(count_shellcheck qubes-openssh-after ssh-host-keys-migration.sh)"
echo "shellcheck findings: $before before, $after after"
[ "$after" -le "$before" ] || MISMATCHES=$((MISMATCHES + 1))
check qubes-python-u2flib-host u2flib_harness.py
check qubes-python-hid hid_harness.py
check qubes-python-lockfile lockfile_harness.py
check qubes-windows-tools-cross qwt_harness.py
section "qubes-windows-tools-cross: WiX source"
expect pass "xmllint --noout qubes-tools-combined.wxs" xmllint --noout "$WORK/qubes-windows-tools-cross-after/qubes-tools-combined.wxs"
check qubes-builder-windows builder_windows_harness.py

section "summary"
if [ "$MISMATCHES" -eq 0 ]; then echo "every before run failed and every after run passed"; else
    echo "$MISMATCHES unexpected results"
fi
exit "$([ "$MISMATCHES" -eq 0 ] && echo 0 || echo 1)"
