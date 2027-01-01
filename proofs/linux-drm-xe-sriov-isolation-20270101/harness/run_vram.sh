#!/bin/sh
# usage: run_vram.sh TREE OUTDIR
set -u
TREE=$1; OUT=$2; HERE=$(cd "$(dirname "$0")" && pwd)
XE=$TREE/drivers/gpu/drm/xe
mkdir -p "$OUT"
python3 "$HERE/extract.py" functions "$XE/xe_sriov_packet.c" pkt_needs_bo xe_sriov_packet_alloc \
	xe_sriov_packet_free pkt_init xe_sriov_packet_init_from_hdr pkt_hdr_write pkt_data_write \
	xe_sriov_packet_write_single > "$OUT/extracted_packet_body.h" || exit 2
python3 "$HERE/extract.py" functions "$XE/xe_sriov_pf_migration.c" xe_sriov_pf_migration_restore_produce \
	>> "$OUT/extracted_packet_body.h" || exit 2
python3 "$HERE/extract.py" defines "$XE/xe_sriov_packet.c" XE_SRIOV_PACKET_SUPPORTED_VERSION > "$OUT/extracted_packet_defines.h" || exit 2
# xe_sriov_packet_free() is declared by the harness before the model code that uses it
sed -i 's/^void xe_sriov_packet_free(/static void xe_sriov_packet_free(/' "$OUT/extracted_packet_body.h"
cp "$OUT/extracted_packet_body.h" "$OUT/extracted_packet.h"
python3 "$HERE/extract.py" functions "$XE/xe_gt_sriov_pf_migration.c" __pf_save_restore_vram \
	pf_restore_vf_vram_mig_data xe_gt_sriov_pf_migration_restore_produce > "$OUT/extracted_vram.h" || exit 2
python3 "$HERE/extract.py" defines "$XE/xe_gt_sriov_pf_migration.c" PF_VRAM_SAVE_RESTORE_TIMEOUT > "$OUT/extracted_vram_defines.h" || exit 2
CFLAGS="-g -O1 -Wall -Wextra -Werror -fsanitize=address,undefined -fno-sanitize-recover=undefined -fno-omit-frame-pointer"
# -Wno-unused-function: some model functions are not used by every scenario, and the unfixed
# pf_restore_vf_vram_mig_data() is the only user of the drm_exec model in one of them
gcc $CFLAGS -Wno-unused-function -I"$HERE/shim" -I"$XE" -I"$OUT" "$HERE/vram_restore_harness.c" -o "$OUT/vram_restore_harness" || exit 3
rc=0
for s in empty_packet empty_trailer valid_packet produce_ownership; do
	echo "### vram_restore_harness $s"
	ASAN_OPTIONS=detect_leaks=1 "$OUT/vram_restore_harness" $s
	r=$?; echo "### exit=$r"; [ $r -ne 0 ] && rc=1
done
exit $rc
