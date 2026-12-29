#!/bin/bash
# usage: build_run.sh [asan|msan]
#
# Extracts the libxl_pci.c functions of every variant straight from git (the
# real code at that commit, unedited), builds harness.c against the real
# libxl_internal.h of the matching Xen tree and runs it.
#
# Variants: <stack>-before is the Qubes stack below 1019 (upstream staging for
# up-), <stack>-p1 has only 1019, <stack>-r1 is the first revision that the
# cross-family review answered (CHANGES_NEEDED), <stack>-after is the current
# revision. r43 is Xen 4.19.6 with the release4.3 stack, main is Xen 4.22.1
# with the main stack, up is upstream staging with the RFC patch.
set -u
W=<workdir>
H=$W/harness
mkdir -p "$H/bin" "$H/out" "$H/run" "$H/inc"
. "$W/work/commits-main.env"
. "$W/work/commits-r43.env"

build_run() {
    local name=$1 tree=$2 commit=$3 flagsfile=$4 upstream=$5 san=$6
    local cc=gcc extra="" sanflags="-fsanitize=address,undefined -fno-sanitize-recover=undefined"
    local full
    full=$(git -C "$W/work/$tree" rev-parse "$commit^{commit}")
    if [ "$san" = msan ]; then
        cc=clang
        sanflags="-fsanitize=memory -fsanitize-memory-track-origins -fno-omit-frame-pointer"
    fi
    [ "$upstream" = yes ] && extra="-DUPSTREAM"
    python3 "$H/extract.py" "$W/work/$tree" "$full" "$H/inc/$name" \
        > "$H/out/$name.extract.log" 2>&1 || {
        echo "EXTRACT FAIL $name"; cat "$H/out/$name.extract.log"; return 1; }
    local bin="$H/bin/h-$name-$san"
    $cc -std=gnu99 -g -O0 $sanflags -Wall -Wextra -Wno-unused-parameter -Wno-sign-compare \
        -Wno-missing-field-initializers -pthread $extra \
        -DFAKE_SYSFS="\"$H/run/$name-$san/sys/bus/pci/devices\"" \
        -DTYPES_INC="\"$H/inc/$name-types.inc\"" \
        -DFUNCS_INC="\"$H/inc/$name-funcs.inc\"" \
        -DGFX_INC="\"$H/inc/$name-gfx.inc\"" \
        $(cat "$flagsfile") -I"$W/work/$tree/tools/libs/light" -I"$W/work/$tree/tools/include" \
        "$H/harness.c" -o "$bin" > "$H/out/$name-$san.build.log" 2>&1
    local brc=$?
    if [ $brc -ne 0 ]; then
        echo "BUILD FAIL $name ($san): see out/$name-$san.build.log"
        head -20 "$H/out/$name-$san.build.log"
        return 1
    fi
    "$bin" > "$H/out/$name-$san.run.log" 2>&1
    local rrc=$?
    printf '%-12s %-5s %s exit=%d  PASS=%d FAIL=%d\n' "$name" "$san" "${full:0:10}" "$rrc" \
        "$(grep -c '^RESULT .* PASS' "$H/out/$name-$san.run.log")" \
        "$(grep -c '^RESULT .* FAIL' "$H/out/$name-$san.run.log")"
    printf '%s %s\n' "$name" "$full" >> "$H/out/variants.$san.txt"
}

san=${1:-asan}
rm -f "$H/out/variants.$san.txt"
R=$W/work/flags-xen-4.19-tree.txt
M=$W/work/flags-xen-4.22-tree.txt
U=$W/work/flags-xen-staging.txt
build_run r43-before xen-4.19-tree stack-r43-below-1019 "$R" no "$san"
build_run r43-p1 xen-4.19-tree "$R43_P1" "$R" no "$san"
build_run r43-r1 xen-4.19-tree r1-fix-w15-4-02-r43-1021 "$R" no "$san"
build_run r43-after xen-4.19-tree "$R43_P2" "$R" no "$san"
build_run main-before xen-4.22-tree stack-main-below-1019 "$M" no "$san"
build_run main-p1 xen-4.22-tree "$MAIN_P1" "$M" no "$san"
build_run main-r1 xen-4.22-tree r1-fix-w15-4-02-main-1021 "$M" no "$san"
build_run main-after xen-4.22-tree "$MAIN_P2" "$M" no "$san"
build_run up-before xen-staging 3f7532382465341db50c4055f23b0012cf10ed5f "$U" yes "$san"
build_run up-r1 xen-staging r1-fix-w15-4-02-staging "$U" yes "$san"
build_run up-after xen-staging fix-w15-4-02-staging "$U" yes "$san"
