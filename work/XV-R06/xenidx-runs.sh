#!/bin/sh
# XV-R06: similar and query runs for the eight leads of XF44-0117-R2 (r44, k=15).
X=/srv/lanes/xenwave
PY="$X/venv/bin/python $X/xenidx.py"
export XENIDX_THREADS=4
run() {
    printf '\n### %s\n' "$*"
    $PY "$@" 2>&1
}
{
date -u +%FT%TZ
echo "# X44-0117R2-01"
run similar r44:xen/arch/x86/mm/hap/hap.c:hap_update_paging_modes -k 15
run query --tree r44 "guest CR3 frame number taken from all 64 bits in one place and from the low 32 bits in PAE mode in another" -k 15
run query --tree r44 "allocating p2m lookup that can populate a populate-on-demand entry while the paging lock is held" -k 15
echo "# X44-0117R2-02"
run similar r44:xen/arch/x86/mm/hap/guest_walk.c:hap_p2m_ga_to_gfn -k 15
run query --tree r44 "PAE page directory pointer table indexed with a nine-bit index taken from a linear address above 4 GiB" -k 15
run query --tree r44 "32-bit guest linear address advanced by a page or a byte count past 4 GiB without truncation before translation" -k 15
echo "# X44-0117R2-03"
run similar r44:xen/arch/x86/hvm/emulate.c:hvmemul_linear_to_phys -k 15
run query --tree r44 "page fault error code containing internal synthetic flag bits injected into the guest without masking" -k 15
run query --tree r44 "early error exit of a guest page walk that keeps input-only flags in the returned error code" -k 15
echo "# X44-0117R2-04"
run similar r44:xen/arch/x86/mm/guest_walk.c:set_ad_bits -k 15
run query --tree r44 "write accessed and dirty bits into a guest page table page without checking that the p2m type allows writes" -k 15
run query --tree r44 "map a guest frame for writing without rejecting read-only or ioreq-server p2m types" -k 15
echo "# X44-0117R2-05"
run similar r44:xen/arch/x86/mm/p2m.c:p2m_get_page_from_gfn -k 15
run query --tree r44 "lock the p2m passed as argument but release the host p2m of the domain instead" -k 15
run query --tree r44 "nested p2m lookup that takes one p2m lock and drops a different one" -k 15
echo "# X44-0117R2-06"
run similar r44:xen/arch/x86/hvm/dm.c:track_dirty_vram -k 15
run query --tree r44 "allocate per-domain state after an unlocked is_dying check so it is stored after teardown already freed it" -k 15
run query --tree r44 "device model operation allocates a structure under the paging lock without checking whether the domain is dying" -k 15
echo "# X44-0117R2-07"
run similar r44:xen/arch/x86/mm/hap/hap.c:hap_track_dirty_vram -k 15
run query --tree r44 "record a new range under a lock, drop the lock, then change p2m types so concurrent calls can apply changes out of order" -k 15
run query --tree r44 "end of a guest frame range computed as start plus count without an overflow check" -k 15
echo "# X44-0117R2-08"
run similar r44:xen/arch/x86/mm/p2m.c:p2m_log_dirty_range -k 15
run query --tree r44 "loop over up to a gigabyte of guest frames under the p2m lock without a preemption check" -k 15
run query --tree r44 "domain paused while a long non-preemptible loop changes p2m entry types one frame at a time" -k 15
date -u +%FT%TZ
} > /srv/lanes/XV-R06/tmp/xenidx-runs.txt 2>&1
echo XENIDX-DONE
