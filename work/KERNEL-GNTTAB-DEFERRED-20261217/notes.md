# KERNEL-GNTTAB-DEFERRED-20261217 lane notes

model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, provider anthropic), session 01a28188-9a12-7b6c-9e3b-00026a8216fc
skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-17T01:23:41.986Z
guide read: qubes-linux-kernel 2026-12-17T01:23:41.986Z

## Duplicate search (17 Dec, 01:10-01:30 UTC)

- Upstream code: drivers/xen/grant-table.c is byte-identical in v7.3.7 and v7.3.9 (sha256 4cefa2df...). Mainline master (fetched 17 Dec) differs only in gnttab_pages_set_private/clear_private and gnttab_dma_{alloc,free}_pages; the deferred-free code is unchanged. v6.18.40 has the same deferred code.
- The counter, the WARN_ON and the increment after spin_unlock_irqrestore() all come from c04e9894846c ("xen: speed up grant-table reclaim", Demi Marie Obenour, 2023-07-26, v6.5, Cc stable).
- xen-devel/LKML (marc.info body search "gnttab_handle_deferred", "deferred_count", "warn_limit"; mail-archive.com search): only Demi's 2023 series. No patch touches the increment or the WARN. lore.kernel.org and patchwork.kernel.org answer with an Anubis proof-of-work page, so they were not searched directly.
- arraybolt3 (Aaron Rainbolt) upstream report: xen-devel 2026-07-15 "Intermittent kernel WARN in mm.h get_page() when forcefully removing a xen_netfront interface from xenstore" (marc m=178408728915481), replies from Pedro Falcato and Juergen Gross. That is a different WARN (get_page() on a slab page in xennet_release_tx_bufs when the netvm is killed), tracked as QubesOS/qubes-issues#10969 (labels diagnosed, waiting for upstream). It does not cover this counter race, so no reply in that thread.
- Qubes forum topic 42310 "Disp VM random shutdown" (June-Sept 2026): the same WARN in whonix-workstation-18 disposables on 6.18.31 and 6.18.40, Comm qrexec-client-v, interrupted task at _raw_spin_unlock_irqrestore+0x1d <- gnttab_add_deferred+0xfc <- __del_gref <- gntalloc_vma_close <- munmap(len 0x10000), WARN frame RAX=ffffffffffffffff (deferred_count == -1). No fix proposed there.
- qubes-issues search (gnttab_handle_deferred, "warned too often"): #7410 and #7539 (2022, unrelated "still pending" logging), #10845 (sys-net slub BUG, other bug). No issue for this WARN.
- Whonix forum (gnttab, warn_limit), Kicksecure forum (warn_limit), GitHub Kicksecure/Whonix orgs (warn_limit): nothing on this WARN.
- Our records: tracker docs/submissions.md, JUDGE-QUEUE items/claimed/done/held/prejudge: nothing on this WARN. Our qubes-linux-kernel PRs (#1422, #1426, #1427) are not open (GITHUB-SNAPSHOT taken 2026-12-17T00:35:51Z).
- qubes-core-agent-linux vm-systemd/qubes-sysinit.sh sets /sys/module/grant_table/parameters/free_per_iteration to 10000 in every VM (3bf2c379, 2023-08-17), which matches R13=0x2710 in the forum dumps: one timer run can drain the whole deferred list.

## Owner note (C1.2)
- Owner: gnttab_add_deferred() in drivers/xen/grant-table.c, the only place that adds entries to deferred_list; deferred_count is its accounting of that list.
- Existing helpers reused: gnttab_list_lock and the existing atomic64_inc_return(); no new state.
- Siblings: gnttab_handle_deferred() decrements only for entries it took off the list itself; the leak path (kmalloc failure) touches leaked_count only.
- Places this patch changes: one line moved inside the critical section of gnttab_add_deferred(); the Qubes side adds Patch41 in kernel.spec.in.
- Duplication count: atomic64_inc_return(&deferred_count): 1 place on base, 1 on head.

## Results (details in SUMMARY.md)
- Race shown with a diagnostic delay (three arms 21 / 0 / 5 warnings; warn_limit=1 panic after 19 s unfixed, 621 s without a warning fixed), not reproduced without the delay (45 min kill, 40 min call on 7.3.9-1).
- Fix packaged and tested: final tree 0e92e566 built as rel 104, regression list passed like 7.3.9-1; soak on rel 102 (code-identical) 0 warnings in 1,170,404 deferrals.
- Queued: KERNEL-GNTTAB-DEFERRED-20261217-pr (new-pr), KERNEL-GNTTAB-DEFERRED-20261217-xen-devel-report (mail).
- Lessons: never overwrite a running script (replace by rename); qvm-run appends "; exit", so background a command in a subshell; never put ${...} shell variables in a JS template string.
- skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council (session start, no compaction since).
