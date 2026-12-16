#!/bin/bash
# All runs for the proof page, on the trees main, fix and fix-reverted.
# usage: final-runs.sh <e2e dir> <qb dir> <builderv2 checkout> <python> <image>
set -u
E=$1
Q=$2
B=$3
PY=$4
IMG=$5
out="$E/final-logs"
mkdir -p "$out"

attack() {
    local name=$1 tree=$2 www=$3 home=$4
    {
        echo "### arm: $name"
        echo "### tree: $tree ($(git -C "$E/trees/$tree" log -1 --format='%h %s'), tree $(git -C "$E/trees/$tree" rev-parse --short 'HEAD^{tree}'))"
        echo "### image: $IMG"
        echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        podman run --rm --user root --add-host distfiles.gentoo.org:127.0.0.1 -v "$E:$E:ro" "$IMG" \
            bash "$E/attack-run.sh" "$E/trees/$tree" "$E/www-$www" "$home"
    } > "$out/$name.log" 2>&1
    echo "DONE $name"
}

attack attack-B1-main-forged-digests main forged-real-asc existing
attack attack-B2-fix-no-asc fix forged-noasc existing
attack attack-B3-fix-forged-digests-as-asc fix forged-clearsigned-asc existing
attack attack-B4-fix-real-asc fix forged-real-asc existing
attack attack-B5-fix-reverted-forged-digests fix-reverted forged-real-asc existing
attack attack-B6-fix-name-dash-h fix dash-h existing
attack attack-B7-fix-name-dash-help fix dash--help existing
attack attack-A1-main-new-container main forged-real-asc fresh
attack attack-A2-fix-new-container fix forged-real-asc fresh

bash "$E/live-runs.sh" "$E" "$IMG" > /dev/null
mv "$E/logs/mirror-fix-osuosl.log" "$out/"
echo "DONE mirror-fix-osuosl"

for variant in gnupg-home new-container; do
    case $variant in
        gnupg-home) image="$IMG-sudofix-gnupghome" ;;
        new-container) image="$IMG-sudofix" ;;
    esac
    for tag in main fix; do
        sed -i "s#image: .*#image: \"$image\"#" "$Q/$tag.yml"
    done
    bash "$Q/prep-runs.sh" "$Q" "$B" "$PY" "$variant" main fix > /dev/null
    for tag in main fix; do
        tlog=$(ls -t "$Q/$tag/artifacts/logs/"*-gentoo-minimal.log | head -1)
        {
            cat "$Q/$tag-prep-$variant.log"
            echo
            echo "### qubes-builderv2 template log ($(basename "$tlog"))"
            cat "$tlog"
        } > "$out/qb-$tag-$variant.log"
        echo "DONE qb-$tag-$variant"
    done
done
for tag in main fix; do
    sed -i "s#image: .*#image: \"$IMG-sudofix-gnupghome\"#" "$Q/$tag.yml"
done
echo "loop devices left: $(losetup -l -n -O NAME,BACK-FILE | grep -c 'gentoo-minimal.img')"
echo "FINAL_RUNS_FINISHED"
