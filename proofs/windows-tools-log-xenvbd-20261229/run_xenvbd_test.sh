#!/bin/sh
# Pre-fix (base commit) vs post-fix (worktree HEAD) run of test_xenvbd_fixes.c.
# An optional third argument adds an informational run of an earlier draft of the series.
# Usage: run_xenvbd_test.sh /path/to/xenvbd-worktree BASE_REV [DRAFT_REV]
set -u
WT=${1:?worktree}
BASE=${2:?base rev}
DRAFT=${3:-}
HERE=$(cd "$(dirname "$0")" && pwd)
TMP=$(mktemp -d /tmp/xenvbd-test.XXXXXX)
trap 'rm -rf "$TMP"' EXIT
X=$HERE/extract_c.py

mkdir -p "$TMP/xen/io"
cp "$WT/include/xen/io/blkif.h" "$WT/include/xen/io/ring.h" "$TMP/xen/io/"
printf '#include <stdint.h>\ntypedef uint32_t grant_ref_t;\n' > "$TMP/xen/grant_table.h"
: > "$TMP/xen/xen-compat.h"

VARIANTS="pre:$BASE post:HEAD"
[ -n "$DRAFT" ] && VARIANTS="$VARIANTS draft:$DRAFT"

for pair in $VARIANTS; do
    v=${pair%%:*}
    rev=${pair#*:}
    mkdir -p "$TMP/$v"
    for f in granter.c ring.c adapter.c srbext.h; do
        git -C "$WT" show "$rev:src/xenvbd/$f" > "$TMP/$v/$f"
    done
    S=$TMP/$v
    {
        python3 $X $S/srbext.h --struct 'typedef struct _XENVBD_SRBEXT' --struct 'typedef struct _XENVBD_REQUEST' \
            --struct 'typedef struct _XENVBD_BOUNCE' --struct 'typedef struct _XENVBD_SEGMENT' \
            --line '^#define XENVBD_MAX_SEGMENTS_PER_PAGE'
        echo '#pragma pack(push, 1)'
        python3 $X $S/srbext.h --struct 'typedef struct _BLKIF_SEGMENT'
        echo '#pragma pack(pop)'
        python3 $X $S/srbext.h --struct 'typedef struct _XENVBD_INDIRECT'
        python3 $X $S/granter.c --struct 'struct _XENVBD_GRANTER'
        python3 $X $S/ring.c --line '^#define (XENVBD_|SECTORS_PER_PAGE|MAX_NAME_LEN)' \
            --struct 'typedef enum _XENVBD_STAT' --struct 'typedef struct _XENVBD_BLKIF_RING'
    } > "$TMP/types_$v.inc"
    {
        python3 $X $S/granter.c --fn GranterGet --fn GranterPut --fn GranterReference \
            --fn GranterDisconnect --fn GranterDestroy
        python3 $X $S/adapter.c --fn AdapterGetBounce --fn AdapterPutBounce --fn-opt AdapterQuarantineBounce \
            --fn AdapterGetNextSGEntry
        python3 $X $S/ring.c --fn __Priority --fn BlkifRingGetIndirect --fn BlkifRingPutIndirect \
            --fn BlkifRingPutSegment --fn BlkifRingPutRequest --fn BlkifRingRequestCtor \
            --fn BlkifRingPrepareSegment --fn __BlkifRingInsertRequest --fn-opt __BlkifRingAcquireId \
            --fn __BlkifRingPostRequests --fn __BlkifRingGetSubmittedRequest \
            --fn __BlkifRingCompleteResponse \
            --fn-opt BlkifRingFreePages --fn BlkifRingDisconnect
    } > "$TMP/funcs_$v.inc"
    gcc -Wall -Wextra -Werror -g -O0 -fno-omit-frame-pointer \
        -fsanitize=address,undefined -fno-sanitize-recover=undefined \
        -I"$TMP/xen/io" -DVARIANT_NAME="\"$v-fix\"" \
        -DTYPES_INC="\"$TMP/types_$v.inc\"" -DFUNCS_INC="\"$TMP/funcs_$v.inc\"" \
        -o "$TMP/test_$v" "$HERE/test_xenvbd_fixes.c" || exit 3
done

# Cases that show a defect: they fail on the base and must pass on the fix.
DEFECTS="put_segment_revoke_fails put_segment_revoke_fails_oom put_indirect_revoke_fails \
disconnect_revoke_fails granter_teardown_revoke_fails bounce_zeroed subpage_read_not_granted \
subpage_split_not_granted request_id_not_pointer \
write_subpage_2x512 read_subpage_2x512 write_page_end_then_start read_page_end_then_start \
write_page_end_then_offset read_page_end_then_offset \
write_page_end_then_long_offset read_page_end_then_long_offset write_4x1024 read_4x1024 \
write_split_full_page read_split_full_page"
# Cases for behaviour that must not change: they pass on both.
REGRESSIONS="disconnect_normal granter_teardown_normal full_page_direct request_id_reuse \
write_full_pages read_full_pages"

export ASAN_OPTIONS=detect_leaks=0
status=0
for pair in $VARIANTS; do
    v=${pair%%:*}
    rev=${pair#*:}
    if [ $v = draft ]; then
        echo "=== draft-fix: an earlier draft of patch 2 (informational, not part of the series) ==="
        echo "(same bounce and slot id changes, but the old rule that joins two scatter/gather entries whatever their offsets)"
    else
        echo "=== $v-fix: xenvbd $(git -C "$WT" rev-parse --short "$rev") ==="
    fi
    for c in $DEFECTS $REGRESSIONS; do
        out=$("$TMP/test_$v" $c 2>&1)
        rc=$?
        printf '%s\n' "$out" | grep -v '^SUMMARY\|^    #[0-9]\|^$\|^=\+[0-9]*=\+$\|^Shadow\|^  0x\|^=>\|^==ABORTING\|^  [A-Z][A-Za-z ]*: *[0-9a-fx]\|^0x\|^freed by\|^previously' | cut -c1-170 | head -24
        echo "  exit code: $rc"
        [ $v = draft ] && continue
        case " $DEFECTS " in
            *" $c "*)
                [ $v = pre ] && [ $rc -eq 0 ] && status=1
                [ $v = post ] && [ $rc -ne 0 ] && status=1 ;;
            *)
                [ $rc -ne 0 ] && status=1 ;;
        esac
    done
done
exit $status
