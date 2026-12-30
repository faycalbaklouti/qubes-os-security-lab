#!/bin/sh
# Checks that the patches of this bundle stack on the open upstream pull requests.
#
# Usage: stack.sh [WORKTREES_DIR]
#
# For each repository the script makes a scratch clone at the base commit, applies the diffs of the open pull
# requests that touch the same repository (pr-*.diff, fetched when the bundle was made) with git apply, applies
# the earlier windows-utils patch (earlier-*.patch) with git am, and then applies every patch of this bundle with
# git am --keep-cr. There is no 3-way fallback, so a patch that needs one fails. The CRLF option is needed for the
# autologon patch, because autologon.c has CRLF line ends.
set -u

HERE=$(cd "$(dirname "$0")" && pwd)
PATCHES=$HERE/../patches
WTS=$(cd "${1:-$HERE/../../worktrees}" && pwd) || exit 2
TMP=$(mktemp -d "${TMPDIR:-/tmp}/qwt-stack.XXXXXX") || exit 2
trap 'rm -rf "$TMP"' EXIT INT TERM
export GIT_AUTHOR_NAME=scratch GIT_AUTHOR_EMAIL=scratch@example.invalid
export GIT_COMMITTER_NAME=scratch GIT_COMMITTER_EMAIL=scratch@example.invalid
status=0

# stack REPO BASE INPUT...
stack() {
    repo=$1 base=$2
    shift 2
    dir=$TMP/$repo
    git clone -q --no-checkout "$WTS/$repo" "$dir" || { status=1; return; }
    git -C "$dir" checkout -q "$base" || { status=1; return; }
    applied=""
    for input in "$@"; do
        case "$input" in
        *.diff)
            git -C "$dir" apply --index "$HERE/$input" > /dev/null 2>&1 || {
                echo "STACK BAD  $repo: $input does not apply to the base"
                status=1
                return
            }
            git -C "$dir" commit -q -m "$input" || { status=1; return; }
            ;;
        *.patch)
            git -C "$dir" am --keep-cr -q "$HERE/$input" > /dev/null 2>&1 || {
                echo "STACK BAD  $repo: $input does not apply"
                git -C "$dir" am --abort > /dev/null 2>&1
                status=1
                return
            }
            ;;
        esac
        applied="$applied $input"
    done
    count=0
    short=${repo#qubes-}
    for patch in "$PATCHES"/*-"$short"-*.patch; do
        if git -C "$dir" am --keep-cr -q "$patch" > /dev/null 2>&1; then
            count=$((count + 1))
        else
            echo "STACK BAD  $repo: $(basename "$patch") does not apply"
            git -C "$dir" am --abort > /dev/null 2>&1
            status=1
            return
        fi
    done
    echo "STACK ok   $repo: $count patches apply on top of: ${applied:-the base commit alone}"
}

stack qubes-core-agent-windows 02d51a15f681 pr-core-agent-windows-19.diff pr-core-agent-windows-20.diff \
    pr-core-agent-windows-21.diff
stack qubes-gui-agent-windows e32cf3a072f7 pr-gui-agent-windows-15.diff pr-gui-agent-windows-16.diff
stack qubes-windows-utils 4bc6bebc827e pr-windows-utils-9.diff pr-windows-utils-11.diff \
    earlier-windows-utils-log-pass-format-string-to-fwprintf.patch
stack xeniface e2ae4b01e407
stack xennet cea857289225
stack qvm-create-windows-qube 03920d6662f4 pr-qvm-create-windows-qube-101.diff

[ "$status" -eq 0 ] && echo "stack.sh: OK" || echo "stack.sh: FAILED"
exit $status
