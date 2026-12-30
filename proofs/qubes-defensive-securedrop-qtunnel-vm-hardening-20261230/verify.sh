#!/bin/bash
# Applies the patches to a clone of each repository at its base commit and runs the
# harnesses before and after. Usage: REPOS_ROOT=/path/to/repos bash verify.sh
#
# A harness must fail on the base commit and pass with the patches. The repository
# directories below REPOS_ROOT are only read. Run it as root on a host with
# python3, gpg2, file, cargo, unshare, chattr and network access for cargo.
set -u
here=$(cd "$(dirname "$0")" && pwd)
repos_root=$(cd "${REPOS_ROOT:-./repos}" && pwd)
work=$(mktemp -d)
trap 'chattr -R -f -i "$work" 2>/dev/null; rm -rf "$work"' EXIT
export CARGO_TARGET_DIR=${CARGO_TARGET_DIR:-$work/cargo-target}
export GIT_COMMITTER_NAME=faycalbaklouti
export GIT_COMMITTER_EMAIL=133955468+faycalbaklouti@users.noreply.github.com
problems=0

declare -A harnesses=(
    [securedrop-workstation]="securedrop-workstation.py"
    [securedrop-client]="securedrop-client-export.py securedrop-client-log.py securedrop-client-proxy.sh"
    [Qubes-tunnel]="Qubes-tunnel.sh"
    [Qubes-VM-hardening]="Qubes-VM-hardening.sh"
)

run_harness() {
    local dir=$1 name=$2
    case "$name" in
        *.py) python3 "$here/harnesses/$name" "$dir" 2>&1 ;;
        *.sh) bash "$here/harnesses/$name" "$dir" 2>&1 ;;
    esac
}

for repo in $(python3 -c 'import json,sys; print(" ".join(t["repo"] for t in json.load(open(sys.argv[1]))))' "$here/trees.json"); do
    field() { python3 -c 'import json,sys; print([t for t in json.load(open(sys.argv[1])) if t["repo"] == sys.argv[2]][0][sys.argv[3]])' "$here/trees.json" "$repo" "$1"; }
    base=$(field base_commit)
    tree=$(field head_tree)
    echo "=== $repo at $base"
    clone=$work/$repo
    git clone -q "$repos_root/$repo" "$clone" && git -C "$clone" checkout -q "$base" || { echo "cannot clone $repo"; problems=$((problems + 1)); continue; }

    for name in ${harnesses[$repo]}; do
        echo "--- before the patches: $name"
        run_harness "$clone" "$name"
        status=$?
        if [ "$status" -eq 0 ]; then echo "PROBLEM: $name passes on the base commit"; problems=$((problems + 1)); fi
    done

    echo "--- applying the patches"
    git -C "$clone" -c user.name=faycalbaklouti -c user.email="$GIT_COMMITTER_EMAIL" am --committer-date-is-author-date -q "$here"/patches/"$repo"/*.patch || { echo "PROBLEM: git am failed"; problems=$((problems + 1)); continue; }
    git -C "$clone" log --reverse --format='applied: %s' "$base"..HEAD

    for name in ${harnesses[$repo]}; do
        echo "--- after the patches: $name"
        run_harness "$clone" "$name"
        status=$?
        if [ "$status" -ne 0 ]; then echo "PROBLEM: $name fails with the patches"; problems=$((problems + 1)); fi
    done

    got=$(git -C "$clone" rev-parse 'HEAD^{tree}')
    if [ "$got" = "$tree" ]; then echo "tree: $got matches trees.json"; else echo "PROBLEM: tree $got differs from $tree"; problems=$((problems + 1)); fi
    authors=$(git -C "$clone" log --format='%an <%ae>' "$base"..HEAD | sort -u)
    echo "author: $authors"
    [ "$authors" = "faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>" ] || { echo "PROBLEM: unexpected author"; problems=$((problems + 1)); }
    if git -C "$clone" log --format=%B "$base"..HEAD | grep -Eqi '^[A-Za-z-]+-by:|^Co-authored-by'; then echo "PROBLEM: a commit has a trailer"; problems=$((problems + 1)); else echo "trailers: none"; fi
done

echo "=== problems: $problems"
[ "$problems" -eq 0 ]
