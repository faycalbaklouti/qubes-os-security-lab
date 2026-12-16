#!/bin/bash
# Live regression run against a real Gentoo mirror set with GENTOO_DISTFILES
# (no --add-host), in a fresh privileged executor container (the builder runs
# its containers privileged, which tar needs for the device nodes in a stage3),
# with an existing root GnuPG home.
# usage: live-runs.sh <e2e dir> <executor image>
set -u
E=$1
IMG=$2
run() {
    local name=$1 tree=$2 distfiles=$3
    {
        echo "### arm: $name"
        echo "### tree: $tree ($(git -C "$E/trees/$tree" log -1 --format='%h %s'))"
        echo "### image: $IMG"
        echo "### GENTOO_DISTFILES: ${distfiles:-unset (script default)}"
        echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        if [ -n "$distfiles" ]; then
            podman run --rm --privileged --user root --cpus 4 -e GENTOO_DISTFILES="$distfiles" -v "$E:$E:ro" "$IMG" \
                bash "$E/attack-run.sh" "$E/trees/$tree" "$E/www-forged-noasc" existing
        else
            podman run --rm --privileged --user root --cpus 4 -v "$E:$E:ro" "$IMG" \
                bash "$E/attack-run.sh" "$E/trees/$tree" "$E/www-forged-noasc" existing
        fi
    } > "$E/logs/$name.log" 2>&1
    echo "DONE $name"
}
run L3-fix-mirror-osuosl head https://gentoo.osuosl.org
echo "LIVE_RUNS_FINISHED"
