# EXP-U4-xen-e2e-pod-order-chunk-rfc: SENT (JQ-MAIL-1513)

- Sent 2026-12-13 15:38 UTC: `[RFC PATCH] x86/PoD: restrict MAX_ORDER bypass to control domain and coalesce chunks`
- Message-ID: `<179717629095.143140.6931142555598883112@proton.me>` (SMTP `refused={}`)
- Archive: not on the list yet as of 16:07 UTC, 29 min after sending, while the HPET mail sent 38 s earlier arrived within 2 min (lore NNTP STAT 430; not in https://lists.xenproject.org/archives/html/xen-devel/2026-12/threads.html). The message is in the Proton Sent folder and no bounce or moderation notice has arrived in the inbox, so it is most likely delayed or held at lists.xenproject.org. Do not resend: a held message is published when a moderator releases it, and a resend would duplicate it. Check later with `python3 /home/user/perf2/mail/nntp-stat.py 179717629095.143140.6931142555598883112@proton.me`; when it shows, the lore link is https://lore.kernel.org/xen-devel/179717629095.143140.6931142555598883112@proton.me/
- From `faycalbaklouti <uugzozefng@proton.me>`; To `xen-devel@lists.xenproject.org`; Cc Jan Beulich, Andrew Cooper, Roger Pau Monné `<roger.pau@amd.com>`, Teddy Astie (X86 ARCHITECTURE, for p2m-pod.c), plus Anthony PERARD, Michal Orzel, Julien Grall, Stefano Stabellini (THE REST, for common/memory.c). This is exactly the `get_maintainer.pl` output on staging.
- No security@ Cc. On a release build the slowest single extent seen was 59 ms, and populate_physmap() checks for preemption between extents. The mail makes no security claim.
- Sent text: `/srv/qubes-lab/runs/completion-20261212/JQ-MAIL-1513/send-pod.patch`; rendered message: `sent-pod/sent-0.eml`. The code diff is byte-identical to the kit patch. No Signed-off-by.

## Gates
1. Duplicates: none found in the lists.xenproject.org xen-devel indexes for 2026-09 to 2026-12, in ACTIONS.md or in either sent-ids.txt. The only nearby upstream PoD change is Jan Beulich's "x86/PoD: replace p2m_is_ram() uses" (ca76983599), which touches other functions.
2. On staging HEAD fd1959f8f6f5, `git apply --check` and `git am` succeed (kit file and final send file). x86 builds with CONFIG_DEBUG=y and =n, and an arm64 cross-build with defconfig (common/memory.c is shared code), all give rc=0 and 0 warnings with `-Werror`. Built on aws2 with gcc 13.3.0 and aarch64-linux-gnu-gcc 13.3.0.
3. Recipients match `get_maintainer.pl` exactly.
4. No security claim beyond the proof, and no XSA named or hinted at.
5. Clarity: rewritten as listed below.

## What the judge changed (code unchanged)
- The message now opens with the plain effect: a device-model stubdomain can mark 1 GiB of PoD in one extent, which runs 51-59 ms on a release build (297-376 ms with CONFIG_DEBUG=y) without a preemption check. "Unaligned GFN gives chunk_order=0" was narrowed to odd GFNs.
- Below the `---`, two notes for maintainers. First, with the default memop-max-order (9,18,12,12) the control domain's max_order() is already 18, so the kept PoD exemption only matters when ctldom is lowered, and dropping the special case is an option. Second, bigger chunks mean an odd-GFN request whose p2m_set_entry() fails now crashes the target domain (order > 0) instead of returning the error.
- Results are shown as two small tables. The dom0 table now includes the third, repeat call (58.923 ms stock, 10.671 ms patched), which the kit had left out. The mail explains it: ept_split_super_page() splits the whole 1 GiB PoD entry to 4 KiB, which isn't PoD-specific.
- Stubdomain TSC figures were converted at the logged 2699.98 MHz: 304 ms and 113 ms (the kit said ~297 ms and ~110 ms).
- The CONFIG_DEBUG=n stubdomain result is given as total run time only (173 ms vs 20 ms), because release builds drop domU console output (CONFIG_VERBOSE_DEBUG).
- Standard DCO note; stated that it was built for arm64 but not run there or on bare metal.
