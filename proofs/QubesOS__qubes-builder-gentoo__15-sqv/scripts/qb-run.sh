#!/bin/bash
# qubes-builderv2 "template prep" for gentoo-minimal on one builder-gentoo
# tree, with the podman executor. The run is stopped once the template log
# shows the first package build after the Portage step (">>> Emerging"), or
# when qb exits by itself; then the executor container is removed and the loop
# device that prepare-image attached for the template image is detached.
# usage: qb-run.sh <qb dir> <builderv2 checkout> <python> <tag> <max seconds>
set -u
Q=$1
B=$2
PY=$3
tag=$4
max=$5
img=$(sed -n 's/^ *image: "\(.*\)"/\1/p' "$Q/$tag.yml")
log="$Q/$tag-prep.log"
img_loops() {
    losetup -l -n -O NAME,BACK-FILE | awk '$2 ~ /gentoo-minimal\.img/ {print $1}' | sort
}
before=$(img_loops)
{
    echo "### qb template prep, tree: $tag ($(git -C "$Q/$tag/artifacts/sources/builder-gentoo" log -1 --format='%h %s'), tree $(git -C "$Q/$tag/artifacts/sources/builder-gentoo" rev-parse --short 'HEAD^{tree}'))"
    echo "### builderv2: $(git -C "$B" log -1 --format='%h %s')"
    echo "### executor image: $img"
    echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
} > "$log"
(cd "$B" && exec "$PY" ./qb --builder-conf "$Q/$tag.yml" -t gentoo-minimal template prep) >> "$log" 2>&1 &
qb=$!
start=$(date +%s)
reason="qb exited by itself"
while kill -0 "$qb" 2>/dev/null; do
    tlog=$(ls -t "$Q/$tag/artifacts/logs/"*-gentoo-minimal.log 2>/dev/null | head -1)
    if [ -n "$tlog" ] && grep -q '>>> Emerging' "$tlog"; then
        reason="stopped by this script at the first package build (>>> Emerging)"
        break
    fi
    if [ $(( $(date +%s) - start )) -ge "$max" ]; then
        reason="stopped by this script after $max seconds"
        break
    fi
    sleep 10
done
if kill -0 "$qb" 2>/dev/null; then
    kill -INT "$qb"
    sleep 15
    kill -9 "$qb" 2>/dev/null
fi
wait "$qb" 2>/dev/null
rc=$?
{
    echo "### $reason, qb exit code: $rc, $(( $(date +%s) - start )) s"
    for c in $(podman ps -a --format '{{.ID}} {{.Image}}' | awk -v i="$img" '$2 == i || $2 == "localhost/" i {print $1}'); do
        echo "### removing executor container $c"
        podman rm -f "$c" > /dev/null
    done
    for dev in $(comm -13 <(echo "$before") <(img_loops)); do
        echo "### detaching loop device left by prepare-image: $dev"
        losetup -d "$dev"
    done
    tlog=$(ls -t "$Q/$tag/artifacts/logs/"*-gentoo-minimal.log 2>/dev/null | head -1)
    echo
    echo "### qubes-builderv2 template log ($(basename "$tlog"))"
    cat "$tlog"
} >> "$log" 2>&1
echo "QB_RUN_DONE $tag"
