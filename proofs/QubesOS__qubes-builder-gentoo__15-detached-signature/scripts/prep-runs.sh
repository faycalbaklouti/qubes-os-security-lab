#!/bin/bash
# qubes-builderv2 template prep for gentoo-minimal on each builder-gentoo tree,
# with the podman executor. prepare-image doesn't detach its loop device when a
# stage script fails, so loop devices this run attached are detached at the end.
# usage: prep-runs.sh <qb dir> <builderv2 checkout> <python> <log suffix> <tree>...
set -u
Q=$1
B=$2
PY=$3
suffix=$4
shift 4
img_loops() {
    losetup -l -n -O NAME,BACK-FILE | awk '$2 == "/builder/build/prepared_images/gentoo-minimal.img" {print $1}' | sort
}
for tag in "$@"; do
    log="$Q/$tag-prep-$suffix.log"
    before=$(img_loops)
    {
        echo "### qb template prep, tree: $tag ($(git -C "$Q/$tag/artifacts/sources/builder-gentoo" log -1 --format='%h %s'))"
        echo "### builderv2: $(git -C "$B" log -1 --format='%h %cd')"
        echo "### executor image: $(grep -o 'image: .*' "$Q/$tag.yml")"
        echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        cd "$B" && "$PY" ./qb --builder-conf "$Q/$tag.yml" -t gentoo-minimal template prep
        echo "### qb exit code: $?"
        for dev in $(comm -13 <(echo "$before") <(img_loops)); do
            echo "### detaching loop device left by prepare-image: $dev"
            losetup -d "$dev"
        done
    } > "$log" 2>&1
    echo "DONE $tag"
done
echo "PREP_RUNS_FINISHED"
