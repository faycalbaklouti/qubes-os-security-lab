#!/usr/bin/env bash
set -euo pipefail
export GIT_MASTER=1 LC_ALL=C

source_repo=/srv/lanes/RESUBMIT-V3-core-admin-6/work/qubes-core-admin
main=5bf99a91701c47b12c34daf10fa8546f6db46e24
release=a1bc31ab89204764f3124dc09e092e6e95d0c1dc
file=qubes/vm/qubesvm.py
scratch=$(mktemp -d /tmp/rev-1018-backport.XXXXXXXX)
repo=$scratch/history
work=$scratch/replay

cleanup() {
    if test -e "$work/.git"; then
        if git -C "$work" rev-parse --verify -q CHERRY_PICK_HEAD >/dev/null; then
            git -C "$work" cherry-pick --abort
        fi
        git -C "$repo" worktree remove "$work"
    fi
    if test -d "$repo"; then
        rm -r -- "$repo"
    fi
    rmdir -- "$scratch"
    test ! -e "$scratch"
    printf 'Temporary worktree and scratch clone removed.\n'
}
trap cleanup EXIT

printf 'WORKING: REV-1018-BEN-SOL - docstring backport replay\n'
git --version
git clone -q --shared --no-checkout -- "$source_repo" "$repo"
git -C "$repo" config user.name faycalbaklouti
git -C "$repo" config user.email 133955468+faycalbaklouti@users.noreply.github.com
upstream=https://github.com/QubesOS/qubes-core-admin.git
git -C "$repo" remote set-url origin "$upstream"
git -C "$repo" fetch -q --no-tags origin main release4.3
git -C "$repo" merge-base --is-ancestor "$main" origin/main
git -C "$repo" merge-base --is-ancestor "$release" origin/release4.3
printf '\n=== Upstream refs and commit parents ===\n'
git -C "$repo" rev-parse origin/main origin/release4.3
git -C "$repo" show -s --format='%H %P%n%B' "$main" "$release"
printf '\n=== Original and recorded backport diffs ===\n'
git -C "$repo" show --format=medium "$main" "$release"
git -C "$repo" worktree add --detach "$work" "$release^"
for strategy in default ort recursive; do
    args=()
    if test "$strategy" != default; then
        args+=(--strategy="$strategy")
    fi
    printf '\n$ git cherry-pick -x'
    printf ' %s' "${args[@]}" "$main"
    printf '\n'
    result=0
    git -C "$work" -c rerere.enabled=false -c commit.gpgSign=false \
        cherry-pick -x "${args[@]}" "$main" || result=$?
    printf 'exit=%d\n' "$result"
    if test "$result" -eq 0; then
        git -C "$work" diff --stat "$release" HEAD
        git -C "$work" show --format= --stat HEAD
        git -C "$work" diff "$release" HEAD -- "$file"
        git -C "$work" restore --source="$release^" --staged --worktree -- .
        git -C "$work" switch --detach "$release^"
    else
        git -C "$work" status --short
        git -C "$work" ls-files -u
        printf '\n=== Stopped worktree vs release parent ===\n'
        git -C "$work" diff --ours -- "$file"
        printf '\n=== Index vs published backport, outside the conflict ===\n'
        git -C "$work" diff --cached --exit-code "$release" -- . ":(exclude)$file"
        git -C "$work" cherry-pick --abort
    fi
    test -z "$(git -C "$work" status --porcelain)"
    test "$(git -C "$work" rev-parse HEAD)" = "$(git -C "$work" rev-parse "$release^")"
done
