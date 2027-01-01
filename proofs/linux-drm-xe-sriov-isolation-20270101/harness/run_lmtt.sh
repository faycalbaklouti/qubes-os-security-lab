#!/bin/sh
# usage: run_lmtt.sh TREE OUTDIR   (TREE = kernel source tree, built with ASan+UBSan, -Wall -Wextra -Werror)
set -u
TREE=$1; OUT=$2; HERE=$(cd "$(dirname "$0")" && pwd)
XE=$TREE/drivers/gpu/drm/xe
mkdir -p "$OUT"
python3 "$HERE/extract.py" functions "$XE/xe_lmtt.c" lmtt_page_size lmtt_pt_alloc lmtt_pt_free \
	lmtt_invalidate_hw xe_lmtt_invalidate_hw lmtt_destroy_pt lmtt_drop_pages __lmtt_alloc_range \
	lmtt_alloc_range xe_lmtt_prepare_pages xe_lmtt_drop_pages lmtt_fini_pd > "$OUT/extracted_lmtt.h" || exit 2
python3 "$HERE/extract.py" functions "$XE/xe_mert.c" xe_mert_invalidate_lmtt xe_mert_irq_handler > "$OUT/extracted_mert.h" || exit 2
python3 "$HERE/extract.py" defines "$XE/regs/xe_mert_regs.h" MERT_TLB_INV_DESC_A MERT_TLB_INV_DESC_A_VALID > "$OUT/extracted_mert_defines.h" || exit 2
# the unfixed xe_lmtt_drop_pages() returns void
DEFS=
grep -q '^int xe_lmtt_drop_pages' "$OUT/extracted_lmtt.h" && DEFS=-DDROP_REPORTS_RESULT
# xe_lmtt_ml.c does not include anything heavy once xe_macros.h is the shim, build a private copy
cp "$XE/xe_lmtt_ml.c" "$OUT/xe_lmtt_ml.c"
CFLAGS="-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer"
# -Wno-unused-function: the unfixed lmtt_drop_pages() calls lmtt_invalidate_hw() directly, so
# xe_lmtt_invalidate_hw() is unused there
gcc $CFLAGS -Wno-unused-function $DEFS -I"$HERE/shim" -I"$XE" -I"$OUT" \
	"$HERE/lmtt_harness.c" "$OUT/xe_lmtt_ml.c" -o "$OUT/lmtt_harness" || exit 3
rc=0
for s in alloc_failure mert_invalidate mert_invalidation_timeout guc_invalidation_timeout \
	mert_late_ack_keeps_tables mert_fresh_request_after_pde_frees_tables fini_frees_kept_tables; do
	echo "### lmtt_harness $s"
	ASAN_OPTIONS=detect_leaks=1 "$OUT/lmtt_harness" $s
	r=$?; echo "### exit=$r"; [ $r -ne 0 ] && rc=1
done
exit $rc
