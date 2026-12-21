# XV-027 lead verification

VERDICT X44-0255-01: duplicate tracker verification/verified-patches/xen-qemu/adversarial-review-round1.md (section 2, Blocker 1)
VERDICT X44-0256-01: duplicate tracker advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md and patches/verified/ecosystem-xenstored-20261211/08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch
VERDICT X44-0256-02: duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-02 (kind and route judged in R/PRIORITY-ENTRY-XEN-F02-20261217/SUMMARY.md)
VERDICT X44-0256-03: duplicate tracker patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch
VERDICT X44-0256-04: duplicate tracker patches/verified/ecosystem-xenstored-20261211/04-xen-staging-xenstored-0002-account-transaction-accessed-node.patch
VERDICT X44-0256-05: code-note
VERDICT X44-0256-06: code-note
VERDICT X43-0001-01: duplicate X44-0002-01 (same code in r44; R/XV-001B/VERIFY.md judged it code-note, and I agree)
VERDICT X43-0001-02: duplicate XSA-548 (CVE-2026-142565; same as X44-0002-02, R/XV-001B/VERIFY.md)
VERDICT X43-0002-01: duplicate X44-0003-01 (same code in r44; R/XV-001B/VERIFY.md judged it needs-lab, and I agree)
VERDICT X43-0002-02: duplicate X44-0003-02 (same code in r44; R/XV-001B/VERIFY.md judged it needs-lab, and I agree)
VERDICT X43-0003-01: duplicate X44-0004-01 (same code in r44; R/XV-001B/VERIFY.md judged it needs-lab, and I agree)
VERDICT X43-0005-01: duplicate R/EXP-U26/finding-01/report.md (xenoprof passive-domain MSR path, observed live on perf3bm; proposed fix `CONFIG_XENOPROF=n`, also advisory 02-outside-threat-model-worth-fixing/45 patch 0003)
VERDICT X43-0005-02: code-note
VERDICT X43-0006-01: duplicate R/EXP-U26/finding-01/report.md (same call chain as X43-0005-01, seen from the callee)
VERDICT X43-0006-02: duplicate X43-0005-02 (same missing index hardening, seen in the callee)

Second review, from another model family (Claude Opus 5.5), of the 16 LEAD lines that the Gemini 4 Neon reviewer lanes XF44-0255, XF44-0256 and XF43-0001 to XF43-0008 wrote. XF43-0004, XF43-0007 and XF43-0008 have no leads. I read the code in /srv/lanes/xenwave/trees/r44 and r43, and the newest upstream in /srv/qubes-lab/repos/xen (dev-qubes 119f9b8f47) on the lab host. Earlier records come from the tracker checkout, the earlier lane dirs under R, and xsa-history.tsv. Line numbers refer to the tree named in each section; r44 paths for the X44 leads and r43 paths for the X43 leads.

Thirteen leads are duplicates: twelve of earlier records, which each section names, and X43-0006-02 of X43-0005-02 in this set. Three are code-notes. Five of the duplicates have identical code to an r44 lead that an earlier verifier already judged (R/XV-001B). Three of those (X43-0002-01, X43-0002-02 and X43-0003-01) carry that lane's needs-lab verdict, and the same code ships in R4.3's Xen 4.19.6. A lab run on the shipped 4.19.6 hypervisor covers both trees.

## X44-0255-01 (tools/xenstored/talloc.c:351)

VERDICT X44-0255-01: duplicate tracker verification/verified-patches/xen-qemu/adversarial-review-round1.md (section 2, Blocker 1)

What the code does. `talloc_increase_ref_count()` (talloc.c:227-234) records a pin from the null context only as a counter, `tc->null_refs++`; it adds no handle to `tc->refs`. `talloc_unlink(context, ptr)` (talloc.c:322-369) first calls `talloc_unreference(context, ptr)`, which looks at `null_refs` only when `context` is the null context (talloc.c:295-298). When `context` is the real parent and `ptr` has no reference handles (`tc_p->refs == NULL`, talloc.c:351), it calls `talloc_free(ptr)` (talloc.c:352). `talloc_free()` then takes one `null_refs` pin and returns -1 (talloc.c:553-556), so `ptr` stays a child of `context` and the pin of some other caller is gone. If `context` is itself being freed at that moment, `talloc_free_children()` (talloc.c:502-532) frees `ptr` right after (talloc.c:524), while the pin holder still uses it. The library defect is real.

Where xenstored meets it. Pins exist only inside the connection loop of `main()`: `next` is pinned at core.c:2858 and 2865 and `conn` again at 2872, and they are dropped by `talloc_free(conn)` at 2869 and 2876. The unlink of a pinned chunk would be `destroy_conn()` calling `talloc_unlink(conn, conn->target)` (core.c:428-429). For the target connection to be a plain child of the stub domain's connection (`refs == NULL`), the target domain must die first while its stub domain lives: `do_check_domain()` unlinks it from the autofree context (domain.c:720-725), which turns the stub's reference into the parent link. Then the stub's connection must be freed inside `handle_input()` or `handle_output()` of an earlier connection, while the target is pinned as `next`. The only request that frees a domain connection is `do_release()` (`talloc_free(domain->conn)`, domain.c:1275), and XS_RELEASE carries `XS_FLAG_PRIV` (core.c:2026-2027, checked at 2080-2081). Domain deaths are processed by `handle_event()` -> `do_check_domains()` before the loop starts (core.c:2844, domain.c:785-797), when no pin exists. `ignore_connection()` (domain.c:1088-1105) and `socket_can_process()` (posix.c:243-252) free only socket connections, and those never have a `target`, because `do_set_target()` takes both ends from `find_connected_domain()` (domain.c:1212-1242).

Reach. Only a privileged xenstore client (dom0) that sends XS_RELEASE for a stub domain whose target has already died, while the target's connection sits right after the sender's in the connection list. The stock toolstack sends XS_RELEASE only for the guest itself, in the soft-reset path (tools/libs/light/libxl_create.c:2386), never for its stub domain. A guest can't cause the free inside the loop.

Effect. If dom0 did send it: the target's `struct connection` is freed while `main()` still walks it, which is a use-after-free in dom0 xenstored (abort or heap corruption).

Newer code and other tree. talloc.c, core.c and domain.c of r44 are identical to dev-qubes 119f9b8f47 (empty diff). r43 has the same talloc.c (reviewer's diff), and the code has not changed since the 2006 import.

Earlier reports. The tracker already describes this exact chain (the null_refs pin consumed by `talloc_unlink()`, then `talloc_free_children()` freeing the pinned target, with XS_RELEASE of the stub domain inside the main loop) with an ASan trace, as Blocker 1 of the review above. Advisory advisories/02-outside-threat-model-worth-fixing/26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md covers the neighbouring `do_release()` bug. Without that record this lead would be a code-note, since only dom0 can trigger it. The reviewer's second point (a chunk with both a null-context handle and `null_refs`) needs `talloc_reference(NULL, ...)`, which xenstored never calls.

## X44-0256-01 (tools/xenstored/watch.c:357)

VERDICT X44-0256-01: duplicate tracker advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md and patches/verified/ecosystem-xenstored-20261211/08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch

What the code does. In `dump_state_watches()` (watch.c:320-375), a watch with `depth >= 0` gets a record header with `head.length = sizeof(swe)` (338), which is 12 bytes on x86_64, plus the path and token, rounded up to 8. The body is then written with `fwrite(&swe, sizeof(sw), 1, fp)` (357), which is 8 bytes. So the depth field is never written, and whenever the rounding doesn't absorb the 4 missing bytes the record is shorter than its header says. On restore, `read_state_watch_ext()` (406-412) takes depth from offset 8 and the path from `data`, which starts at offset 10 because `struct xs_state_watch_ext` has no pad field (xenstore_state.h:106-113). Every restored watch with a depth gets a wrong depth and path, and the record stream can lose its alignment.

Reach and effect. A guest only creates such a watch (`do_watch()`, 231-277). The dump runs only during a xenstored live update that dom0 starts (`xenstore-control live-update`). The effect is the new xenstored aborting during restore, or restoring a wrong watch. Qubes doesn't use live update.

Newer code. dev-qubes carries upstream 6b30eca0e3 (XSA-514), which writes `sizeof(swe)`; that line is the only difference between r44 and dev-qubes in watch.c. The struct still has no pad, so the writer puts the path at offset 12 and the reader still reads it from offset 10. r43 has no extended watch record.

Earlier reports. Tracker advisory 60 and patch 08 (RFC sent to xen-devel on 11 Dec) cover both the missing pad and the depth truncation. Without them this would be a code-note, since only dom0 starts a live update.

## X44-0256-02 (tools/xenstored/watch.c:164)

VERDICT X44-0256-02: duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-02 (kind and route judged in R/PRIORITY-ENTRY-XEN-F02-20261217/SUMMARY.md)

What the code does. `setup_structure()` creates `@releaseDomain` with the permissions `{priv_domid: none}, {DOMID_ANY: read}` (core.c:2330-2351). That is upstream 258263a4fb, whose message says it allows the watch for all domains on purpose. `fire_special_watches()` (domain.c:637-664) fires `@releaseDomain/<domid>` with MATCH_DEPTH when a domain shuts down (domain.c:713) and when it is destroyed (685). `watch_permitted()` (watch.c:84-121) checks read permission on the `@releaseDomain` node, which every domain has, and MATCH_DEPTH (164-168) matches a watch on `@releaseDomain` with depth 1 or on the exact `@releaseDomain/<domid>`. The depth feature is on for every domain (domain.c:46-47). So any domain is told the domid and the shutdown and destruction times of every other domain.

My source check of what this adds. Any guest can already test whether a domid exists: `evtchn_bind_interdomain()` returns -ESRCH when `rcu_lock_domain_by_any_id(rdom)` fails, before any permission check (xen/common/event_channel.c:395-396), and another error code otherwise, and the dummy XSM policy lets every domain make that call (xen/include/xsm/dummy.h:304-310). So domid existence and the time of destruction can already be found by polling. The xenstore change adds push delivery and the moment of shutdown, before destruction. The earlier priority judge asked for a check by a non-Gemini family; this is that check, from source only, and it agrees with the mechanism. The judge should weigh the existing -ESRCH oracle when setting the priority.

Newer code. Unchanged in dev-qubes. r43 keeps `@releaseDomain` for dom0 only and is not affected.

## X44-0256-03 (tools/xenstored/transaction.c:406)

VERDICT X44-0256-03: duplicate tracker patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch

What the code does. The XSA-322 protection ignores a permission entry when the domain it names was created after the node's last generation (`chk_domain_generation()`, domain.c:1757-1764, used by `domain_adjust_node_perms()`, 1806-1835, which `read_node` and `write_node_raw()` call at core.c:738 and 824). When a domain dies, `domain_tree_remove_sub()` (domain.c:568-618) deletes its entries from nodes in the main database and writes them with `write_node_raw()` without bumping their generation. A transaction opened before the death keeps its own copy with the old entry. At commit, `finalize_transaction()` (transaction.c:358-432) compares generations (366-375), finds the main node unchanged, gives the copy a new generation (`own->generation = ++generation`, 406) and stores it with `db_write()` (409), which does no permission adjustment. If a new domain with the same domid exists by then, its creation generation (`alloc_domain()`, domain.c:882) is older than the node's new one, so the dead domain's entry applies to it.

Reach and effect. Any domain with write access to a node can hold the transaction open. The effect needs the domid to be reused during that window, and domids are handed out by the hypervisor and toolstack in sequence, with reuse only after the range wraps. In the default Qubes xenstore layout, the nodes a guest can write are its own (the guest is the owner), where it could grant the permission anyway. A boundary is only crossed for a node owned by a third domain that gives the guest write access and also names the dead domain. I found no such default node, but I did not list every node.

The lead's two extra points are code-note level. First, `fire_watches(..., &i->perms)` (424-425) passes the permissions read when the transaction started, so a reused domid can get one watch event (the node path only) under the dead domain's old read right, with the same preconditions. Second, with `-K` (`keep_orphans`, off by default at core.c:63) the owner reassignment is lost as well, which is a dom0 configuration.

Newer code and earlier reports. The same code is in r43 (reviewer) and in dev-qubes (empty diff). Tracker patch 06 (RFC to xen-devel, 11 Dec) fixes the main mechanism by marking stale entries before the generation bump.

## X44-0256-04 (tools/xenstored/transaction.c:255)

VERDICT X44-0256-04: duplicate tracker patches/verified/ecosystem-xenstored-20261211/04-xen-staging-xenstored-0002-account-transaction-accessed-node.patch

What the code does. On the first access to a node in a transaction, `access_node()` (transaction.c:226-324) allocates a `struct accessed_node` (255) and the transaction node name, `"<generation>/<path>"` (258, format at 189-193). For a read of a node that doesn't exist (`NO_GENERATION`, 288), no transaction node is written, so `db_write()` and its memory accounting (core.c:619-628) never run for that record. The count is bounded by `transaction-nodes` (1024 per transaction, check at 251; default at domain.c:104) and `transactions` (10 per domain, domain.c:103), and each name by `path-max` (2048 bytes relative, domain.c:106-108). That is roughly 20 MiB of xenstored heap per domain with the default quotas, while the domain's `memory` counter (2.5 MB limit, domain.c:99-102) doesn't move.

Reach and effect. Any guest, with XS_TRANSACTION_START and XS_READ. The effect is dom0 xenstored memory beyond the per-domain memory quota, bounded per domain. It causes no crash and touches no other domain's data.

Newer code and earlier reports. The same code is in r43 and dev-qubes. Tracker patch 04 (RFC to xen-devel, 11 Dec) is this exact accounting gap.

## X44-0256-05 (tools/xenstored/watch.c:242)

VERDICT X44-0256-05: code-note

What the code does. `do_watch()` (watch.c:231-277) parses the optional depth with `atoi(vec[2])` (242) and rejects only a negative result (243-244). So "abc" becomes 0 and "1x" becomes 1, and values beyond the int range go through glibc's `(int)strtol()` into some int, with negatives rejected. Any depth up to INT_MAX is accepted, also on `@` paths, where docs/misc/xenstore.txt:280-285 says only 1 is supported.

Effect. The caller's own watch gets a depth it didn't write correctly. `is_child()` (48-71) handles any non-negative depth with a loop bounded by the event path's length, so a large depth can't hang it. The only other user is the live-update dump, which stores depth as uint16_t (watch.c:342, xenstore_state.h:110) and so truncates depths above 65535. That needs a dom0-started live update, and tracker patch 08 already saturates it. The effect stays in the calling domain.

Other trees. r43 has no 3-argument XS_WATCH. dev-qubes is unchanged.

## X44-0256-06 (tools/xenstored/watch.c:50)

VERDICT X44-0256-06: code-note

What the code does. `is_child()` (watch.c:48-71) treats any 1-character parent as the root "/": it skips the separator check (`len > 1` at 56) and starts counting levels at 1 (51). Watch paths pass `canonicalize(conn, ctx, path, true)` (`check_watch_path()`, 190-197), which accepts "@" as a special path. Normal paths are absolute after canonicalization, so "/" and "@" are the only 1-character watch paths. A watch on "@" with depth 2 or more therefore matches the special event `@releaseDomain/<domid>` (MATCH_DEPTH, 164-168).

Effect. Delivery is still gated by `watch_permitted()` on the special node (84-121). For `@releaseDomain` that gives nothing beyond the depth-1 watch of X44-0256-02, which upstream allows on purpose. `@introduceDomain` keeps the default dom0-only permissions (`manual_node()`, core.c:2304-2310, used at 2349). The effect is a wrong match on the caller's own watch.

Other trees. r43 compared against `"/"` with `streq()` and isn't affected (reviewer). dev-qubes is unchanged.

## X43-0001-01 (xen/arch/x86/domain.c:1063)

VERDICT X43-0001-01: duplicate X44-0002-01 (same code in r44; R/XV-001B/VERIFY.md judged it code-note, and I agree)

What the code does. `arch_domain_soft_reset()` (r43 xen/arch/x86/domain.c:972-1072) has two separate problems.

The first is lock order. It takes the host p2m lock with `get_gfn_query()` (1020) and holds it until `put_gfn()` (1067). Inside that window the loop at 1060-1064 calls `unmap_guest_area()`, which takes `domain_lock(d)` (xen/common/domain.c:1672). `hvm_vcpu_reset_state()` takes the locks the other way round: `domain_lock(d)` at xen/arch/x86/hvm/hvm.c:4000, then `paging_update_paging_modes()` at 4067, which reaches `get_gfn()` and the p2m lock. The order is inconsistent, but the two paths can't run on the same domain at the same time. `domain_soft_reset()` runs only from `XEN_DOMCTL_soft_reset` (xen/common/domctl.c:720-737), which is dom0 only and serialised by the domctl lock. It also refuses a domain whose vCPUs are not all paused for shutdown (xen/common/domain.c:1479-1482). `hvm_vcpu_reset_state()` has two callers. One is `hvm_s3_suspend()` (hvm.c:4108), driven by `HVM_PARAM_ACPI_S_STATE`, which the guest can't set for itself (`hvm_allow_set_param()`, hvm.c:4181-4206). Its device-model stub domain is paused first: `libxl__domain_destroy()` starts the stub domain's `libxl__destroy_domid()` before the guest's (tools/libs/light/libxl_domain.c:1137-1157), that function pauses the domain synchronously (1272), and the forked child issues the soft reset only later (1638-1643). The other is the INIT/SIPI tasklet (xen/arch/x86/hvm/vlapic.c:304), which runs within a scheduling interval of the guest's IPI, long before dom0 has handled the shutdown event and issued the domctl.

The second is cleanup. When `shared_info` is not in the guest's physmap (`gfn == INVALID_GFN`, 1017-1018), the function returns before the loop that clears `time_info_guest` and unmaps `time_guest_area`. Xen then keeps updating the guest's old secondary time area after the reset. That memory belongs to the guest itself, and `domain_relinquish_resources()` frees it at destruction.

Effect. The first problem is a latent deadlock that no guest can drive. The second stays inside the domain that asked for the reset. Together that is a code-note.

Newer code. The function is unchanged in dev-qubes 119f9b8f47 (reviewer's `git log -L`). XSA-548 changes only the owner check, not these two points.

## X43-0001-02 (xen/arch/x86/domain.c:1007)

VERDICT X43-0001-02: duplicate XSA-548 (CVE-2026-142565; same as X44-0002-02, R/XV-001B/VERIFY.md)

What the code does. `arch_domain_soft_reset()` takes a reference with `page_get_owner_and_reference(page)` (1007) and checks the result only with `ASSERT(owner == d)` (1008), which is compiled out in the release build. It then always drops a reference with `put_page(page)` (1069). An HVM guest can map its `shared_info` page and then release it with `XENMEM_decrease_reservation`, which drops the page's only reference. When the reference can't be taken, the final `put_page()` underflows the count, and Xen hits a `BUG()` when the page is freed at domain destruction. This is the public XSA-548 (tracker copy work/E-lab-freshness/xsa/advisory-548.txt, published 9 Dec 2026 without embargo).

Reach. An HVM qube (sys-net, sys-usb, or any HVM qube) requests `SHUTDOWN_soft_reset`, and libvirt's libxl driver performs the soft reset for HVM domains (reviewer, and tracker advisory 26). PVH qubes are refused by `libxl_domain_soft_reset()`.

Newer code. Neither Qubes branch carries the fix yet. The r43 queue (meta/r43/patches.tsv) ends at `0514-xsa552-4.19-2.patch`, and the newest fetched `release4.3` is still 60777e8 (4.19.6-9, 15 Dec), as is `main` 9b0525d (4.22.0-1). dev-qubes 119f9b8f47 doesn't contain upstream fix 13bb384d4a. The tracker already records the gap (work/XEN-11325-CHECK/ANSWER.md lines 49 and 66), so nothing new is needed from this lane.

## X43-0002-01 (xen/arch/x86/domain.c:1414)

VERDICT X43-0002-01: duplicate X44-0003-01 (same code in r44; R/XV-001B/VERIFY.md judged it needs-lab, and I agree)

What the code does. In `arch_set_info_guest()` for a 64-bit PV vCPU (r43 1407-1517), the shortcut `else if ( cr3_page == v->arch.old_guest_table )` (1414-1418) takes over the page held in `old_guest_table` as if it carried a full, validated root-table type reference. It doesn't look at `v->arch.old_guest_table_partial`. That field is true after `put_old_guest_table(v)` (xen/arch/x86/mm.c:3179-3215) was preempted while demoting the page (3192-3195). At that point the page is half devalidated, with some L4 slots already released.

The guest reaches that state through `VCPUOP_initialise` on a vCPU that is not yet initialised. Each continuation copies the context from guest memory again (`default_initialise_vcpu()`, xen/common/domain.c:1698), so the guest can change `ctrlreg[3]` between retries; the event callback that runs on return from the preempted hypercall gives it that chance. The sequence is: call 1 has a valid `ctrlreg[3]` and a `ctrlreg[1]` whose validation is preempted, so the kernel table moves to `old_guest_table` (1463-1474). Call 2 has a different `ctrlreg[3]`, so the demotion of the old table is preempted and `old_guest_table_partial` becomes true. Call 3 points `ctrlreg[3]` back at the first table, and the shortcut installs the half-demoted page as `guest_table` (1447) and loads it into CR3 (1512-1517).

Reach. A 64-bit PV guest with at least 2 vCPUs. Under Qubes defaults no guest has that: AppVMs are PVH, other qubes are HVM, and the PV stub domains get `max_vcpus = 1` (tools/libs/light/libxl_dm.c:2329), so vCPU 0 is already initialised and `VCPUOP_initialise` returns -EEXIST (domain.c:1705). A qube switched to `virt_mode=pv`, which keeps its default 2 vCPUs, does reach it.

Effect. A table with stale entries runs as the vCPU's CR3, and the next put of it without the partial flag hits a `BUG_ON` in `_put_page_type()`. Only a lab test can show which happens first.

Newer code. The code is identical in r44 (1509) and dev-qubes. A lab run on the shipped 4.19.6 hypervisor covers both trees.

## X43-0002-02 (xen/arch/x86/domain.c:1447)

VERDICT X43-0002-02: duplicate X44-0003-02 (same code in r44; R/XV-001B/VERIFY.md judged it needs-lab, and I agree)

What the code does. After the kernel table is validated, `v->arch.guest_table = pagetable_from_page(cr3_page)` (1447) records it with one general reference and one type reference. When `ctrlreg[1]` then fails with anything other than preemption, the error path (1498-1504) releases only the `ctrlreg[1]` page. That failure is either `get_page_from_mfn()` returning NULL (1453-1454) or a type error in the `default:` case (1475-1478). `v->arch.guest_table` keeps its references and `v->is_initialised` stays 0. Nothing in the not-initialised branch (1250-1258) releases an existing `guest_table`. So the next `VCPUOP_initialise` overwrites it at 1447, and the earlier table's references are lost.

Effect. Each failed-then-retried call leaks one page reference and one type reference. At destruction, `vcpu_destroy_pagetables()` releases only the last table, so the leaked pages are never freed and the dying domain can't complete. Same reach as X43-0002-01, with no timing needed.

Newer code. Identical in r44 (1543) and dev-qubes.

## X43-0003-01 (xen/arch/x86/domain.c:2580)

VERDICT X43-0003-01: duplicate X44-0004-01 (same code in r44; R/XV-001B/VERIFY.md judged it needs-lab, and I agree)

What the code does. `vcpu_info_reset()` points every vCPU with id 32 or higher at one global `dummy_vcpu_info` until the guest registers its own vcpu_info (xen/common/domain.c:82, 126-134). `vcpu_mark_events_pending()` (r43 domain.c:2578-2590) sets bit 0 of `evtchn_upcall_pending` in whatever `vcpu_info(v)` points to and returns early when the bit was already set. So a domain that sends an event to its own unregistered vCPU 32 (for example `EVTCHNOP_bind_ipi` and then `EVTCHNOP_send`) sets that bit in the shared object, and nothing ever clears it. For another domain's unregistered vCPU of 32 or higher, two things follow. Event kicks are skipped. And `hvm_vcpu_has_pending_irq()` sees a pending upcall whenever the callback-vector mode is on (xen/arch/x86/hvm/irq.c:529-531).

Reach. Both the writing domain and the affected one need `max_vcpus` of 33 or more, which dom0 sets. Qubes defaults to 2 vCPUs per qube and 1 for stub domains. The affected domain must also run a vCPU of 32 or higher before it registers vcpu_info. The lab test should check whether common guest kernels leave such a window.

Newer code and variants. The code is identical in r44 (2644-2656) and dev-qubes. The same shared-object writes in `evtchn_2l_set_pending()` and `evtchn_2l_unmask()` are already V-001B-04 (needs-lab) and X44-0101-01.

## X43-0005-01 (xen/arch/x86/oprofile/nmi_int.c:43)

VERDICT X43-0005-01: duplicate R/EXP-U26/finding-01/report.md (xenoprof passive-domain MSR path, observed live on perf3bm; proposed fix `CONFIG_XENOPROF=n`, also advisory 02-outside-threat-model-worth-fixing/45 patch 0003)

What the code does. `nmi_init()` runs at boot (`__initcall`, nmi_int.c:474). On Intel family 6 it sets `model` through `ppro_init()` or `arch_perfmon_init()` (nmi_int.c:441-462), whether or not dom0 ever uses xenoprof. `vmx_msr_read_intercept()` sends `MSR_P6_EVNTSEL(0)..(3)` to the vPMU code (r43 xen/arch/x86/hvm/vmx/vmx.c:3399-3407). `MSR_P6_EVNTSEL(4)..(7)` fall through to `default:`, which calls `passive_domain_do_rdmsr()` first (3409-3411). The write side covers 0 to 7 (3714-3720). `passive_domain_msr_op_checks()` (nmi_int.c:43-57) checks only the MSR range (`ppro_is_arch_pmu_msr()`, op_model_ppro.c:209-227, which depends on `num_counters`) and whether the vCPU already has a passive save area. It never checks that the domain is a passive xenoprof domain. It then calls `ppro_allocate_msr()` (op_model_ppro.c:229-246), which allocates `num_counters` counter pairs, stores them in `vpmu->context`, and resets the vPMU flags with `vpmu_clear()` (asm/vpmu.h:85-89). The read returns 0 instead of `#GP`.

Reach. Any HVM or PVH guest on an Intel host where the oprofile code initialised with more than 4 counters. EXP-U26 saw `read-ok val=0x0` for `IA32_PERFEVTSEL4..7` and `#GP` for 8 on perf3bm bare metal.

Effect under Qubes defaults (vPMU off). A buffer of at most 128 bytes per vCPU, freed through `passive_domain_destroy()` (nmi_int.c:81-86, called from vmx.c:681), and reads of 0 where the guest should see `#GP`. This stays in the guest's own accounting.

Effect with `vpmu=1`. That setting is not the default, and upstream lists vPMU as not security supported. The overwrite then loses the real vPMU context, and because `VPMU_CONTEXT_ALLOCATED` is cleared, `vpmu_arch_destroy()` returns early (cpu/vpmu.c:501-506). That skips clearing the per-CPU `last_vcpu` pointer (515-518) and the vendor teardown. EXP-U26 already reports the overwrite in that configuration.

Newer code. Upstream removed xenoprof (69e8aaf9cc, January 2026), so r44 and dev-qubes don't have this path.

## X43-0005-02 (xen/arch/x86/oprofile/nmi_int.c:66)

VERDICT X43-0005-02: code-note

What the code does. `ppro_is_arch_pmu_msr()` (op_model_ppro.c:209-227) range-checks the MSR number and returns `index = msr - base` as a signed int. `passive_domain_do_rdmsr()` (nmi_int.c:59-68) and `passive_domain_do_wrmsr()` (70-79) pass it to `ppro_load_msr()` and `ppro_save_msr()` (op_model_ppro.c:258-287), which index `msrs[index]`. The architectural check is correct. What's missing is the speculation hardening Xen applies elsewhere to MSR-derived indexes: there is no `array_index_nospec()` between the compare and the access. Compare xen/arch/x86/msr.c and the MTRR paths in hvm.c, which the reviewer lists.

Effect. On the read path, a mispredicted range check can make Xen load from a guest-chosen offset off `vpmu->context`. The loaded value is only stored, to `*msr_content` and later to the guest's registers through `msr_split()`. After the load there is no access whose address depends on the value, so I found nothing that carries the value out. On the write path, `vmx_msr_write_intercept()` never sends an in-range MSR to `passive_domain_do_wrmsr()` (3714-3725), so a speculative store at a guest-chosen offset with a guest-chosen value needs the read path to train the same branch. Showing either effect would take an exploit-grade timing test, and this audit builds no weaponized proof of concept.

The architectural behaviour is correct. The gap is in hardening only, and the fix already proposed for this code (`CONFIG_XENOPROF=n`, EXP-U26 and advisory 45 patch 0003) removes it together with X43-0005-01. That is a code-note: a hardening gap with no effect I could show, already covered by a pending fix.

Newer code. Removed upstream (69e8aaf9cc). Not in r44.

## X43-0006-01 (xen/arch/x86/oprofile/op_model_ppro.c:237)

VERDICT X43-0006-01: duplicate R/EXP-U26/finding-01/report.md (same call chain as X43-0005-01, seen from the callee)

What the code does. This is the allocation step of the X43-0005-01 path. `ppro_allocate_msr()` overwrites `vpmu->context` and resets the vPMU flags without checking for an existing vPMU context and without the vPMU lock (op_model_ppro.c:229-246). The reviewer's extra consequences all sit outside Qubes defaults or have no effect. The leaked vPMU context, the skipped PMU-ownership release and the stale per-CPU `last_vcpu` pointer need `vpmu=1` (cpu/vpmu.c:501-518). The missing barrier against `ppro_check_ctrs()` in the NMI handler needs dom0 to run xenoprof with passive domains. The two swapped log arguments (242-244) are cosmetic. A tracker update of EXP-U26 can add the stale `last_vcpu` pointer under `vpmu=1` to that finding's vPMU paragraph. The fix is the same `CONFIG_XENOPROF=n`.

## X43-0006-02 (xen/arch/x86/oprofile/op_model_ppro.c:265)

VERDICT X43-0006-02: duplicate X43-0005-02 (same missing index hardening, seen in the callee)

`ppro_load_msr()` and `ppro_save_msr()` are the accesses that X43-0005-02 describes from the caller's side, and my reasoning there covers both. On the write side, the speculative store is reachable only through a branch the read path trains, since in-range writes never reach `passive_domain_do_wrmsr()`.
