#!/bin/sh
# Dump the landed commits (read-only on the clones) into the lane's raw/diffs directory.
set -eu
LANE=/srv/qubes-lab/runs/completion-20261212/UPSTREAM-DELTA-REVIEW-20261214
R=/srv/qubes-lab/repos
mkdir -p "$LANE/raw/diffs"
dump() {
    repo=$1; range=$2
    for sha in $(git -C "$R/$repo" rev-list --reverse "$range"); do
        short=$(git -C "$R/$repo" rev-parse --short=12 "$sha")
        git -C "$R/$repo" show --format=fuller --stat=200 --patch -m --first-parent "$sha" > "$LANE/raw/diffs/$repo-$short.patch"
        printf '%s %s %s lines\n' "$repo" "$short" "$(wc -l < "$LANE/raw/diffs/$repo-$short.patch")"
        git -C "$R/$repo" show --format='%H%n  author: %an <%ae> %aI%n  commit: %cn %cI%n  parents: %P%n  subject: %s' --stat=160 --no-patch "$sha"
        git -C "$R/$repo" show --format= --stat=160 "$sha" | tail -40
        echo
    done
}
dump qubes-core-admin d6f47cb426bf..e4f81ba169bc
dump qubes-core-vchan-xen 6a629c8bd911..866285adb878
dump qubes-desktop-linux-manager c3585049d551..364dc8a94d3d
dump qubes-mirage-firewall 1c582c82f6da..80bdb8849977
