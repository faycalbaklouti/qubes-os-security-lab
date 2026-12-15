#!/bin/bash
set -euo pipefail
D=$(cd "$(dirname "$0")" && pwd)
BASE=fb2b66d8a11b8d11ded97decce978ce9b18c6f28
TREE=38f107f496626a5c92541174a4bcc3f8f54e8b49
BRANCH=fix/active-template-pre-set
REF_REPO=${CORE_ADMIN_REPO:-/srv/qubes-lab/repos/qubes-core-admin}
UPSTREAM=https://github.com/QubesOS/qubes-core-admin
PROOF=QubesOS__qubes-core-admin__deferred-template-tags
ME_NAME=faycalbaklouti
ME_MAIL=133955468+faycalbaklouti@users.noreply.github.com

usage() {
  echo "usage: $0 proof https://github.com/faycalbaklouti/qubes-os-security-lab/blob/<sha>/proofs/$PROOF/README.md"
  echo "       $0 issue <QubesOS/qubes-issues number>"
  exit 2
}

case "${1:-}" in
proof)
  url=${2:-}
  [[ $url =~ ^https://github\.com/faycalbaklouti/qubes-os-security-lab/blob/[0-9a-f]{40}/proofs/$PROOF/README\.md$ ]] || usage
  for f in issue.md pr.md; do
    grep -q PROOF_URL "$D/$f" || { echo "$f has no PROOF_URL to fill"; exit 1; }
  done
  dir=${url%/README.md}
  for f in issue.md pr.md; do
    sed -i -e "s|TRACKER_PROOF_URL|$dir|g" -e "s|PROOF_URL|$url|g" "$D/$f"
  done
  if grep -n PROOF_URL "$D/issue.md" "$D/pr.md"; then echo "a proof placeholder is left"; exit 1; fi
  sha256sum "$D/issue.md" "$D/pr.md"
  ;;
issue)
  n=${2:-}
  [[ $n =~ ^[1-9][0-9]*$ ]] || usage
  if grep -q PROOF_URL "$D/pr.md"; then echo "fill the proof link first: $0 proof <permalink>"; exit 1; fi
  [ -e "$D/fix.bundle" ] && { echo "fix.bundle exists already: the PR is finalized"; exit 1; }
  grep -q ISSUE_NUMBER "$D/pr.md" || { echo "pr.md has no ISSUE_NUMBER to fill"; exit 1; }
  tmp=$(mktemp -d)
  trap 'rm -rf "$tmp"' EXIT
  if [ -d "$REF_REPO/.git" ] && git -C "$REF_REPO" cat-file -e "$BASE^{commit}" 2>/dev/null; then
    git clone -q --shared --no-checkout "$REF_REPO" "$tmp/repo"
  else
    git init -q "$tmp/repo"
    git -C "$tmp/repo" fetch -q --depth=1 "$UPSTREAM" "$BASE"
  fi
  R="$tmp/repo"
  git -C "$R" update-ref refs/u36/base "$BASE"
  git -C "$R" bundle verify -q "$D/fix-unfinalized.bundle"
  git -C "$R" fetch -q "$D/fix-unfinalized.bundle" "+refs/heads/$BRANCH:refs/u36/old"
  old=$(git -C "$R" rev-parse refs/u36/old)
  [ "$(git -C "$R" rev-parse "$old^{tree}")" = "$TREE" ] || { echo "bundle head tree is not $TREE"; exit 1; }
  [ "$(git -C "$R" rev-parse "$old^")" = "$BASE" ] || { echo "bundle head is not one commit on $BASE"; exit 1; }
  git -C "$R" log -1 --format=%B "$old" | sed "s|^Fixes QubesOS/qubes-issues#ISSUE_NUMBER$|Fixes QubesOS/qubes-issues#$n|" > "$tmp/msg"
  grep -qx "Fixes QubesOS/qubes-issues#$n" "$tmp/msg" || { echo "the commit message has no issue line to fill"; exit 1; }
  new=$(GIT_AUTHOR_NAME="$(git -C "$R" log -1 --format=%an "$old")" \
        GIT_AUTHOR_EMAIL="$(git -C "$R" log -1 --format=%ae "$old")" \
        GIT_AUTHOR_DATE="$(git -C "$R" log -1 --format=%aI "$old")" \
        GIT_COMMITTER_NAME=$ME_NAME GIT_COMMITTER_EMAIL=$ME_MAIL \
        git -C "$R" commit-tree "$TREE" -p "$BASE" -F "$tmp/msg")
  git -C "$R" update-ref "refs/heads/$BRANCH" "$new"
  [ "$(git -C "$R" rev-parse "$new^{tree}")" = "$TREE" ] || { echo "new commit changed the tree"; exit 1; }
  git -C "$R" bundle create -q "$tmp/fix.bundle" "$BASE..refs/heads/$BRANCH"
  git -C "$R" format-patch -1 "$new" --stdout > "$tmp/fix.patch"
  sed "s|QubesOS/qubes-issues#ISSUE_NUMBER|QubesOS/qubes-issues#$n|g" "$D/pr.md" > "$tmp/pr.md"
  if grep -n -E "ISSUE_NUMBER|PROOF_URL" "$tmp/pr.md" "$tmp/fix.patch"; then echo "a placeholder is left"; exit 1; fi
  cp "$tmp/fix.bundle" "$D/fix.bundle"
  cp "$tmp/fix.patch" "$D/fix.patch"
  cp "$tmp/pr.md" "$D/pr.md"
  echo "head_commit $new"
  echo "tree_hash $TREE"
  sha256sum "$D/pr.md" "$D/fix.bundle"
  ;;
*)
  usage
  ;;
esac
