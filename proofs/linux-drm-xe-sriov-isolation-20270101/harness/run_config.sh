#!/bin/sh
# usage: run_config.sh TREE OUTDIR
set -u
TREE=$1; OUT=$2; HERE=$(cd "$(dirname "$0")" && pwd)
XE=$TREE/drivers/gpu/drm/xe
mkdir -p "$OUT"
# pf_release_retained_lmem() and pf_retire_vf_lmem() are new in the fix
python3 "$HERE/extract.py" functions "$XE/xe_gt_sriov_pf_config.c" pf_sanitize_lmem pf_release_vf_config_lmem \
	pf_release_retained_lmem? pf_force_lmtt_invalidate pf_reset_vf_lmtt pf_update_vf_lmtt pf_retire_vf_lmem? \
	pf_provision_vf_lmem pf_release_vf_config xe_gt_sriov_pf_config_release_locked \
	xe_gt_sriov_pf_config_restore fini_config > "$OUT/extracted_config.h" || exit 2
# the unfixed pf_release_vf_config() returns void
DEFS=
grep -q '^static int pf_release_vf_config' "$OUT/extracted_config.h" && DEFS=-DRELEASE_REPORTS
python3 "$HERE/extract.py" functions "$XE/xe_sriov_pf_provision.c" pf_unprovision_vfs pf_unprovision_all_vfs \
	pf_reprovision_default pf_reset_provisioning > "$OUT/extracted_provision.h" || exit 2
python3 "$HERE/extract.py" defines "$XE/xe_gt_sriov_pf_config.c" 'PF_LMEM_SANITIZE_TIMEOUT?' > "$OUT/extracted_defines.h" || exit 2
# -Wno-unused-function: pf_sanitize_lmem() is not called by the unfixed provisioning path, and
# some of the model functions are not used by the unfixed code
CFLAGS="-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer"
gcc $CFLAGS -Wno-unused-function $DEFS -I"$HERE/shim" -I"$OUT" "$HERE/config_harness.c" -o "$OUT/config_harness" || exit 3
rc=0
for s in provision_clears_lmem provision_fails_on_error_fence provision_timeout_keeps_memory_until_clear_done \
	release_unmaps_before_free release_keeps_lmem_if_invalidation_times_out \
	provision_rebuild_failure_on_second_tile provision_keeps_lmem_if_unmap_fails \
	release_and_provision_report_a_kept_lmem restore_does_not_start_after_a_kept_lmem \
	reset_provisioning_reports_a_kept_lmem fini_releases_a_kept_lmem; do
	echo "### config_harness $s"
	ASAN_OPTIONS=detect_leaks=1 "$OUT/config_harness" $s
	r=$?; echo "### exit=$r"; [ $r -ne 0 ] && rc=1
done
exit $rc
