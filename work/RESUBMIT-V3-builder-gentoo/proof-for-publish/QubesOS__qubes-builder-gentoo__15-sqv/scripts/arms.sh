#!/bin/bash
# Every arm on the proof page. Trees are git worktrees under <e2e dir>/trees.
# usage: arms.sh <e2e dir> <image with sqv> <stock image> <arm name>...
set -u
E=$1
IMG=$2
STOCK=$3
shift 3
out="$E/logs"
mkdir -p "$out"
arm() {
    local name=$1 tree=$2 root=$3 home=$4 image=$5
    local net=(--add-host distfiles.gentoo.org:127.0.0.1)
    local where="$E/$root"
    if [ "$root" = live ]; then
        net=()
        where=live
    fi
    {
        echo "### arm: $name"
        echo "### tree: $tree ($(git -C "$E/trees/$tree" log -1 --format='%h %s'), tree $(git -C "$E/trees/$tree" rev-parse --short 'HEAD^{tree}'))"
        echo "### image: $image"
        echo "### web root: $root${GENTOO_DISTFILES:+, GENTOO_DISTFILES=$GENTOO_DISTFILES}"
        echo "### date: $(date -u +%Y-%m-%dT%H:%M:%SZ)"
        podman run --rm --privileged --user root --cpus 4 "${net[@]}" \
            ${GENTOO_DISTFILES:+-e GENTOO_DISTFILES="$GENTOO_DISTFILES"} \
            -v "$E:$E:ro" -v "$E/scripts/chroot-stub:/usr/sbin/chroot:ro" \
            "$image" bash "$E/scripts/run-arm.sh" "$E/trees/$tree" "$where" "$home"
    } > "$out/arm-$name.log" 2>&1
    echo "DONE $name"
}
for a in "$@"; do
    case $a in
        A1) arm A1-main-forged-digests main www-forged existing "$IMG" ;;
        A2) arm A2-final-forged-digests final www-forged fresh "$IMG" ;;
        A3) arm A3-final-no-asc final www-forged-noasc fresh "$IMG" ;;
        A4) arm A4-final-digests-as-asc final www-forged-digests-as-asc fresh "$IMG" ;;
        A5) arm A5-final-name-dash-help final www-dash-help fresh "$IMG" ;;
        A6) arm A6-reverted-forged-digests fix-reverted www-forged existing "$IMG" ;;
        A7) arm A7-final-image-without-sqv final www-real fresh "$STOCK" ;;
        T1) arm T1-final-tampered-stage3 final www-tampered-stage3 fresh "$IMG" ;;
        T2) arm T2-final-tampered-portage final www-tampered-portage fresh "$IMG" ;;
        T3) arm T3-final-wrong-portage-signature final www-wrong-gpgsig fresh "$IMG" ;;
        F1) arm F1-main-new-container main www-real fresh "$IMG" ;;
        R1) arm R1-main-real-files main www-real existing "$IMG" ;;
        R2) arm R2-final-real-files final www-real fresh "$IMG" ;;
        R3) arm R3-final-old-key-file final-oldkeys www-real fresh "$IMG" ;;
        C1) arm C1-commit1-real-files c1 www-real existing "$IMG" ;;
        L1) arm L1-final-live-distfiles final live fresh "$IMG" ;;
        L2) GENTOO_DISTFILES=https://gentoo.osuosl.org arm L2-final-live-mirror final live fresh "$IMG" ;;
        *) echo "unknown arm $a" ;;
    esac
done
echo "ARMS_FINISHED"
