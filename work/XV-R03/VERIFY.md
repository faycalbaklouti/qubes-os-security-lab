VERDICT X43-0010R-01: refuted (no defect in get_domain_by_id; the pre-XSM error codes of XEN_DOMCTL_set_target are X44-0018-01, R/XV-002, code-note)
VERDICT X43-0010R-02: duplicate X44-0016-01 (R/XV-002/VERIFY.md, code-note; same code in r43; my reading: code-note)
VERDICT X43-0010R-03: duplicate X44-0016-02 (R/XV-002/VERIFY.md, code-note; same code in r43; my reading: code-note)
VERDICT X44-0217R-01: duplicate V-023-01 (R/XV-023/VARIANTS.md, needs-lab, driver-domain case; X44-0218-02 for the use-after-free; tracker C-05 for the dom0 case; my reading: needs-lab)
VERDICT X44-0217R-02: duplicate V-023-03 (R/XV-023/VARIANTS.md; tracker fix dbebc8f "libxl: initialise dominfo before the first exit of device removal"; dom0 only)
VERDICT X44-0217R-03: refuted (same idiom and reason as X44-0226-03 and X44-0227-01 in R/XV-024: xenstored's write rate limit ends the retries)
VERDICT X44-0217R-04: duplicate X43-0065-03 (R/XV-033/VERIFY.md, code-note; same code in r44; my reading: code-note)
VERDICT X44-0249R-01: duplicate X44-0248-01 (R/XV-026/VERIFY.md, needs-lab; X44-0249-01 is its caller half; my reading: needs-lab)
VERDICT X44-0249R-02: duplicate X44-0249-04 (R/XV-026/VERIFY.md, code-note, its defect 1; my reading: code-note)
VERDICT X44-0249R-03: duplicate X44-0249-03 (R/XV-026, refuted: the existence oracle) and X44-0253-01 (R/XV-026, code-note: the early domain allocation); my reading agrees with both
VERDICT X44-0249R-04: duplicate X44-0249-02 (R/XV-026/VERIFY.md, needs-lab; my reading: needs-lab)
VERDICT X44-0249R-05: duplicate X44-0253-04 (R/XV-026/VERIFY.md, needs-lab; XV-026 asked for this row as its caller half; my reading: needs-lab, with one correction below)
VERDICT X44-0249R-06: needs-lab
VERDICT X44-0249R-07: duplicate X44-0249-06 (R/XV-026/VERIFY.md, code-note; my reading: code-note)
VERDICT X44-0249R-08: duplicate X44-0249-04 (R/XV-026/VERIFY.md, code-note, its defect 2; my reading: code-note)

# XV-R03: second review of the leads from the redo lanes XF43-0010-R, XF44-0217-R and XF44-0249-R

All three reviewer lanes ran entirely on `ai-gateway/gemini/gemini-4-neon`. That's 168, 147 and 204 assistant messages in /srv/lanes/<lane>/out.jsonl on aws2. This review ran on `anthropic/claude-opus-5-5`, another family.

The three lanes are redos that earlier verifiers asked for. XV-028 asked for XF43-0010 because its ledger was written in one go and the `get_domain_by_id` row text was wrong. XV-023 asked for the two patch-605 rows of XF44-0217, and XV-026 asked for the `delnode_sub` row of XF44-0249. So most leads here repeat leads already recorded elsewhere. For each one I traced the code myself and say whether I agree with the earlier verdict. Two earlier statements are wrong and are corrected below: one step of XV-026's X44-0253-04 (a Gemini-only verdict) and the reach line of XV-002's X44-0018-01.

Trees: `/srv/lanes/xenwave/trees/r43` and `r44` on aws2. "dev-qubes" means `/srv/qubes-lab/repos/xen` at `119f9b8f47` on aws, which is also `origin/dev-qubes`. In dev-qubes, `tools/xenstored/core.c`, `domain.c`, `transaction.c`, `core.h` and `tools/libs/light/libxl_device.c` are byte-identical to r44 (`git show HEAD:<file>` diffed against the tree). Lines are r44 unless the line says r43.

## X43-0010R-01 | xen/common/domain.c:927 | refuted

Code. `get_domain_by_id()` (r43 domain.c:927-940) looks the domid up under the RCU read lock and takes a counted reference with `get_domain()` (sched.h:687-699). `get_domain()` refuses only a domain already marked DOMAIN_DESTROYED. Taking a reference on a dying domain is part of the design. `domain_destroy()` (domain.c:1242-1250) moves the count from 0 to DOMAIN_DESTROYED with a cmpxchg and returns if that fails ("get_domain() can race us"). The next `put_domain()` that reaches 0 calls it again.

Reach. Since XSA-492's 4a93d1fb4f, `XEN_DOMCTL_set_target` is handled before `xsm_domctl()` (r43 domctl.c:511-533, then 568). `domctl` is in the hvm32 and hvm64 columns of the hypercall table (hypercall-defs.c:278 in both trees). So any PVH, HVM or PV guest calls `get_domain_by_id(op->u.set_target.target)` with a domid it chooses.

Why refuted. For an unprivileged caller `xsm_set_target(XSM_PRIV, d, e)` fails, and the reference is dropped in the same call (domctl.c:530-531), a few dozen instructions after it was taken. To keep a dying domain from being destroyed, calls on several vCPUs would have to overlap with no gap at all. At the first gap the last `put_domain()` runs `domain_destroy()`, even when that call is the guest's own. Even an overlap would only delay `complete_domain_destroy()` of a domain whose memory `domain_kill()` has already released (domain.c:1033, 1047). The "0 to 1" step in the lead is the race that `domain_destroy()` is written for. The lead's other two claims describe no defect either. Cache-line traffic on `refcnt` is what any hypercall that names a domain causes. That privileged callers may get a dying domain is the documented behaviour.

The error codes. Before the XSM check, set_target returns -ESRCH, -EINVAL (d == e), -EOPNOTSUPP (PV target) or -EPERM. This early handling of the lockless domctl sub-ops is X44-0018-01 (R/XV-002, code-note), and r43 has the same code. It gives a guest nothing new. r43's own `do_domctl()` already returns -ESRCH for a missing `op->domain` before any permission check (domctl.c:370-372). `evtchn_bind_interdomain()` returns -ESRCH for a missing remote domain (r43 event_channel.c:383-384, r44 395-396). dm_op tells PV from HVM before its XSM check (X43-0010R-02).

Correction to XV-002's X44-0018-01 text. It says HVM and PVH guests get -ENOSYS for domctl. In both trees domctl is callable from hvm32 and hvm64 (hypercall-defs.c:278), so every guest type sees these codes. Its effect and verdict don't change.

Newer code. `get_domain_by_id()` is unchanged in dev-qubes. r44 has a89ca7890165 (-EPERM for a missing `op->domain`, domctl.c:372), but set_target's own lookup still returns -ESRCH (r44 domctl.c:490-494).

Earlier reports. XV-028 asked for this row's text to be corrected and kept it clean (R/XV-028/REDO.tsv). I agree: the row should be clean, with every guest type listed as a caller through set_target.

## X43-0010R-02 | xen/common/domain.c:978 | duplicate X44-0016-01

Code. `rcu_lock_remote_domain_by_id()` (r43 domain.c:978-990) returns -ESRCH for a missing domain and -EPERM for the caller's own one. Its callers check `is_hvm_domain()` or their XSM hook after it (r43 dm.c:354-364, memory.c:1279-1283, p2m.c:1894-1903). The function itself is correct. The order of its callers leaks whether a domid exists and, through dm_op, whether it's PV or HVM.

Verdict. The r44 copy (domain.c:1278-1290) is X44-0016-01, which XV-002 (Claude Opus) judged code-note. I agree. Existence is already visible through `evtchn_bind_interdomain()` (r43 event_channel.c:383-384) and r43's `do_domctl()` prologue (domctl.c:370-372). Upstream changed one place of this class, `do_domctl()`, with a89ca7890165 ("Unprivileged callers better wouldn't be in the position of figuring out domain existence from error codes"). That was a normal commit, not an XSA, and this helper is unchanged in dev-qubes.

## X43-0010R-03 | xen/common/domain.c:992 | duplicate X44-0016-02

Code. `rcu_lock_live_remote_domain_by_id()` (r43 domain.c:992-1005) adds -EINVAL for a dying domain. `mem_access_memop()` calls it before `xsm_mem_access()` (mem_access.c:42-52). The r44 copy (domain.c:1292-1305) is X44-0016-02, code-note in XV-002. I agree. The extra information is that a domain is being torn down, which lasts only as long as the teardown and isn't something the Qubes threat model protects.

## X44-0217R-01 | tools/libs/light/libxl_device.c:78 | duplicate V-023-01

Code. `libxl__live_device_backend_path()` (78-95, Qubes patch 605) returns NULL when the read of `/libxl/<domid>/device/<kind>/<devid>/backend` fails with anything but ENOENT. `libxl__initiate_device_generic_remove()` builds `state_path` and `online_path` from it without a check (1039-1041). In a driver domain the read of the dom0-only `/libxl` fails with EACCES. C xenstored answers EACCES for a node the caller can't read and for a missing node below one (core.c:970-984, 990-1006). So xl devd reads `"(null)/state"`, fails (1101-1105) and finishes the removal synchronously through `out` (1148-1153). XV-023's V-023-01 follows that through. The backend is never set to Closing, the hotplug "offline" step is skipped, and the nested ao is freed while `remove_device()` still uses it (X44-0218-02). In dom0 with `backend_domid` 0, the same NULL reaches `sscanf()` in `libxl__backendpath_parse_domid()` (440-453), which is tracker C-05.

Verdict. Duplicate V-023-01 (needs-lab), and XV-023 asked for exactly this redo (R/XV-023/REDO.tsv). I agree with needs-lab. r43 has the same code through patch 0606 (X43-0065-01 in R/XV-033, also a duplicate of V-023-01), and dev-qubes is identical.

## X44-0217R-02 | tools/libs/light/libxl_device.c:1055 | duplicate V-023-03

Code. The `goto out` at 1055 runs before `libxl_dominfo_init(&info)` (1058), so `libxl_dominfo_dispose(&info)` at 1150 frees uninitialised stack data. It needs `backend_domid` 0 and a backend path that doesn't parse. Only dom0 writes `/libxl`, and the fallback path (`libxl__device_backend_path()`, 49-56) always parses. A NULL `be_path` crashes in `sscanf()` before this point.

Verdict. Duplicate V-023-03, with the tracker fix dbebc8f, and the same as X43-0065-02 in R/XV-033. It's dom0-only.

## X44-0217R-03 | tools/libs/light/libxl_device.c:1090 | refuted

Code. Both loops (1090-1133 in `libxl__initiate_device_generic_remove()`, 851-881 in `libxl__device_destroy()`) retry on EAGAIN without a bound, which is libxl's normal transaction pattern. The commit fails only if a node the transaction read or wrote changed while it was open (transaction.c:366-376).

Why refuted. While any transaction is open, each direct write by an unprivileged domain costs write-rate credit (`wrl_apply_debit_direct()`, domain.c:369-384). The rate is 200 writes a second shared by all domains, with a burst of 10 per domain (domain.c:182-193). A domain in debt can also draw on a shared reserve of at most 1,000 writes (domain.c:184, 280-288), and xenstored stops reading a domain whose credit is negative (domain.c:531-533). dom0's transaction is three to five short requests. A backend domain or guest can make only a bounded number of attempts collide, after which the loop completes. The allocations on the ao gc grow only with that number of attempts. This is the reason XV-024 gave for X44-0226-03 and X44-0227-01, and XV-034 for X43-0072-04. dev-qubes and r43 have the same code.

## X44-0217R-04 | tools/libs/light/libxl_device.c:1184 | duplicate X43-0065-03

Code. `device_qemu_timeout()` starts transaction `t` (1172) but passes XBT_NULL to the read of `state` (1184) and to the write of Closed (1188). Its empty commit (1192) always succeeds, so the check and the write aren't atomic. A scan of every transaction loop in r44 `tools/libs/light/*.c` finds no other XBT_NULL between a start and a commit.

Reach and effect. The timer is set only in the toolstack domain, and only for QEMU-backed devices of a paused, dying or shut-down domain (1066-1087). The only party that can race the read and the write is that device's own QEMU backend domain. It can already hold the removal for LIBXL_DESTROY_TIMEOUT by not removing its backend path. The result is at most a leftover `state` node for a device that is being torn down.

Verdict. Duplicate X43-0065-03 (R/XV-033, code-note; "Same text in r44 and dev-qubes"). I agree.

## X44-0249R-01 | tools/xenstored/core.c:1867 | duplicate X44-0248-01

Code, traced again. `do_set_perms()` calls `domain_nbentry_dec()` and `domain_nbentry_inc()` (1861-1865). Both reach `acc_add_changed_dom()`, which sets `errno = 0` (domain.c:1057; r43 domain.c:915). Next, `write_node()` (1867) calls `write_node_raw()`, which returns EIO when `db_write()` fails (854-856). `db_write()` returns the ENOMEM of `domain_memory_add()` (domain.c:2084-2085) without setting errno (core.c:621-629). `domain_chk_quota()` doesn't set errno: its first hit only calls `syslog()`, which glibc returns from with errno unchanged, and later hits return at domain.c:2034-2035. So `do_set_perms()` returns 0 without a reply. `process_message()` then sends nothing (2102-2105), and `assert(conn->in == NULL)` in `consider_message()` (2158) fails, because only `send_reply()` clears `conn->in` (1113).

`do_write()` on an existing node (1618-1622) has the same `return errno`, with whatever errno earlier work left. The assert is compiled in. The wave's own builds of xenstored for both trees import `__assert_fail` (`nm -D` on `XEN-WAVE-SETUP-20261219/work/tools-r44/tools/xenstored/xenstored` and `tools-r43/...`). No NDEBUG is set in Config.mk, tools/Rules.mk or tools/xenstored/Makefile. XSA-481's fix (4c61822b04) describes this effect of the same assert for another errno-0 path.

Reach. Any qube with a xenbus ring can do it. It brings its own ACC_MEM close to the 2.5 MiB hard quota (domain.c:99-102) while `domain_can_read()` still accepts input (536), then grows an existing node it owns, for example with one more permission entry.

Verdict. Duplicate X44-0248-01 (R/XV-026, needs-lab, re-checked there on Claude Opus), with X44-0249-01 as its caller half. I agree with needs-lab. The code leaves little doubt, so the lab run is mainly the end-to-end proof that a public report needs. It should observe xenstored aborting in dom0 with an assertion message for `conn->in == NULL` right after the guest's XS_SET_PERMS that crosses the quota, and `xenstore-ls` failing in dom0 afterwards.

## X44-0249R-02 | tools/xenstored/core.c:1551 | duplicate X44-0249-04

Code. `create_node()` checks `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` (1550-1554) against the committed count (domain.c:425-431). Meanwhile `domain_nbentry_inc()` keeps each new node in `conn->acc_list` (domain.c:1899-1913) until `acc_commit()` in `send_reply()` (core.c:1084). One request with a deep path can therefore create up to about 1,023 nodes from a count of 998. In a transaction, `acc_fix_domains()` checks the whole delta at commit (domain.c:1004-1006, transaction.c:535-546). So only one request outside a transaction overshoots, and only once, and `db_write()` still enforces ACC_MEM on every node.

Verdict. Duplicate X44-0249-04 defect 1 (R/XV-026, code-note; an r44 regression from 70fcc2531c, since r43 checks `domain_nbentry(conn)`). I agree.

## X44-0249R-03 | tools/xenstored/core.c:1844 | duplicate X44-0249-03 and X44-0253-01

Code. `do_set_perms()` calls `domain_alloc_permrefs()` and returns ENOENT when the owner entry's domid doesn't exist (1844-1847), before `get_node()` (1850) and the owner check (1856-1858).

Existence. Any guest can already learn whether a domid exists from `evtchn_bind_interdomain()`, which returns -ESRCH before any XSM check (r44 event_channel.c:395-396). So this adds nothing. That is X44-0249-03, refuted in XV-026 and re-checked there on Claude.

Allocation. `domain_alloc_permrefs()` may allocate a `struct domain` for a domain that Xen knows but xenstored hasn't been told about (domain.c:1789-1795). A guest reaches the same allocation legitimately by naming that domid in a non-owner entry of a set_perms on its own node, so moving the call wouldn't prevent it. That is X44-0253-01, code-note, a Gemini-only verdict in XV-026. I agree with both.

## X44-0249R-04 | tools/xenstored/core.c:1981 | duplicate X44-0249-02

Code, traced again. Inside a transaction, `access_node()` refuses a new entry with ENOSPC once `trans->nodes + 1` reaches ACC_TRANSNODES (1,024), and sets `trans->fail` (transaction.c:250-254, 317-323; domain.c:104). Reads of missing paths add entries too (core.c:708-714). `walk_node_tree()` turns any failure except ENOENT into WALK_TREE_ERROR_STOP (1973-1981). `rm_node()` then calls `corrupt()` (1737-1746), and `corrupt()` runs `check_store()` over the whole store (2460-2498). The comment above that call says a guest can't get there.

A failed transaction is still accepted (`transaction_lookup()`, transaction.c:457-469). No write-rate debit is taken inside a transaction (domain.c:375-377). So a guest repeats this with every XS_RM.

Verdict. Duplicate X44-0249-02 (R/XV-026, needs-lab). I agree. The cost of each run also grows with colliding node names (V-026-02, X44-0254-01).

## X44-0249R-05 | tools/xenstored/core.c:1700 | duplicate X44-0253-04

Code. `delnode_sub()` changes the transaction's entry before a call that can fail (1699-1708). `access_node(..., NODE_ACCESS_DELETE)` sets `modified` and clears `ta_node` (transaction.c:300-312). Then `domain_nbentry_dec()` fails without any allocation failure when the node's owner is gone, because `domain_acc_add()` with `no_dom_alloc` sets ENOENT and calls `corrupt()` (domain.c:1884-1890). A transaction's copy of a node keeps its old owner after that owner is released, because `domain_tree_remove_sub()` walks only the global tree (domain.c:568-593). That is X44-0253-04's two-qube sequence, and XV-026 asked for this row as its caller half (R/XV-026/REDO.tsv). I agree with needs-lab.

Correction to X44-0253-04 (a Gemini-only verdict in XV-026). The first `check_store()` doesn't delete the transaction copy. `clean_store_()` cuts a transaction key at its first `/` (core.c:2420-2424). `check_transactions()` marks the `<gen>` of every open transaction reachable (transaction.c:594-597). So the copy stays. Each later XS_RM in that transaction reads the copy and fails again in `delnode_sub()` on the missing owner. The two `corrupt()`/`check_store()` runs repeat per request, so the conclusion stands, but for this reason.

The lead's other claims. The copy leaks once the transaction ends, because `destroy_transaction()` deletes only entries marked `ta_node` (transaction.c:440-444); see X44-0249R-06. Committing that transaction doesn't write a broken tree in this sequence. `finalize_transaction()` finds the global node changed, because releasing its owner deleted it, and returns EAGAIN (transaction.c:366-376). A commit with a dangling child entry needs an allocation failure in `acc_get_changed_domain()` (domain.c:1036-1038). The early return at 1701-1702 can't fire in a walk, because every node the walk hands over already has an entry. r43 has the same order (core.c:1693-1698).

## X44-0249R-06 | tools/xenstored/core.c:2427 | needs-lab

Code. `clean_store_()` (2409-2433) cuts any key that doesn't start with `/` at its first `/`, so a transaction key `<gen>//local/...` (transaction.c:189-193) becomes `<gen>`. For an open transaction, `<gen>` is reachable, so every key of that transaction is kept, recorded or not. For a transaction that has ended, the function logs `'<gen>' is orphaned!` and calls `db_delete(NULL, "<gen>", NULL)` (2427). That deletes nothing, because no key `<gen>` exists. So `check_store()` can't remove an orphaned transaction copy, and logs it again on every run.

History. Until 549c4238b9 (2023-07-24, "tools/xenstore: rename do_tdb_delete() and change parameter type"), this code deleted the full `key`. That commit passed `name` instead. c4ccad6f3f (2023-11-21) then made the delete unconditional by removing `-R`. r43 (core.c:2381-2401) and dev-qubes have the same code.

Reach. X44-0249R-05 creates the orphans with two cooperating qubes. A grants B write on a directory, and B creates nodes there. A touches them inside a transaction. Even a refused read creates the copy: `read_node_helper()` records the access at core.c:745, before the permission check at 990-1006, and `access_node()` writes the copy at transaction.c:285-294. B shuts down, and A deletes the nodes inside that transaction. `delnode_sub()` keeps each copy, and `destroy_transaction()` skips it because `ta_node` is false.

Effect. The copies stay in dom0's xenstored until it restarts. Their memory is charged to the transaction owner (`get_acc_domid()`, core.c:588-592), which caps it at that qube's 2.5 MiB quota while the qube lives. The repair in `check_store()` fixes only node counts (`domain_check_acc_cb()`, domain.c:2473-2491). Once the qube is gone, the memory is charged to nobody. Each cooperating pair can leave up to one memory quota behind per lifetime, and every later `check_store()` logs one line per copy. The impact is low, but the leak is guest-driven and lasts until xenstored restarts.

What a test should observe. After the sequence and the end of the transaction, run `xenstore-control check` twice in dom0. Both runs log `clean_store: '<gen>' is orphaned!` for the same generation. xenstored's RSS stays higher after both test qubes are shut down. With a fix, the second run logs nothing.

Fix caution. Passing `key` to `db_delete(NULL, ...)` isn't enough. With conn NULL, `db_delete()` charges the memory to the node's owner (core.c:591). For a released owner, `domain_acc_add()` calls `corrupt()` (domain.c:1884-1890), which runs `check_store()` inside this same iteration; see V-R03-01. The cleanup has to charge the copy to its transaction owner, or skip the accounting for transaction keys.

Earlier reports. None: no tracker item, lane record or XSA covers `clean_store_()`.

## X44-0249R-07 | tools/xenstored/core.c:2920 | duplicate X44-0249-06

Code. `hlen` is 0 when `in->inhdr` is set and `used` is 0 (2917). `fwrite(&in->hdr, 0, 1, fp)` returns 0, so the dump fails with "Dump read data error" (2920-2921). A guest leaves `conn->in` in that state with a read of zero bytes: `handle_input()` (2181-2191) after `readchn()` finds `req_cons == req_prod` (domain.c:497-517). Only the dom0-only live update reaches the dump, and `lu_dump_state()` returns the error string (lu.c:333-351). Qubes doesn't use live update.

Verdict. Duplicate X44-0249-06 (R/XV-026, code-note; X44-0250-01 is the caller line). I agree.

## X44-0249R-08 | tools/xenstored/core.c:1563 | duplicate X44-0249-04

Code. When `domain_nbentry_inc()` fails, `create_node()` calls `destroy_node_rm()` and returns NULL (1562-1566). It skips the `err:` unwind (1572-1590) and the `fail_transaction()` that `destroy_node()` would do (1519-1520). For an unprivileged caller every new node is owned by that caller (`construct_node()`, 1483-1484). So `domain_acc_add()` takes the buffered path, and it fails only when `talloc_zero()` in `acc_get_changed_domain()` fails (domain.c:1036-1038), which is an allocation failure.

Verdict. Duplicate X44-0249-04 defect 2 (R/XV-026, code-note). I agree.
