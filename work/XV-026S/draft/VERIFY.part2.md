Common facts for the xenstored leads (X44-0248 to X44-0254). Qubes runs the C xenstored in dom0, started with no quota options (`XENSTORED_ARGS=` is empty), so the defaults in domain.c:95-110 apply: 1000 nodes, 2.5 MB of node memory (2.0 MB soft), 1024 nodes per transaction, 5 permission entries and 2048-byte nodes. assert() is compiled in. The tools build sets no NDEBUG, and the xenstored shipped in Qubes 4.3.2 (`xen-runtime-4.19.6-7.fc41`, checked on a bare-metal host) links `__assert_fail` and contains the string `conn->in == NULL`. Every guest has a xenstore ring, so every request type an unprivileged domain may send is reachable from a guest. ACC_NODES is the only accounting item kept per request (domain.h:28-29). The dev-qubes branch (`119f9b8f47`) and upstream staging (`4d908c5ec815`, 2026-12-19) have the same core.c, domain.c, transaction.c, hashtable.c, core.h and domain.h as r44; only watch.c differs (XSA-514). No XSA in xsa-history.tsv touches the lines below. The nearest precedent is XSA-481, where `canonicalize()` returned NULL with errno 0 and tripped the same assert. `log()` in xenstored writes to syslog at LOG_ERR (core.h:331-337), so the messages quoted below appear in dom0's journal.

## X44-0248-01 | tools/xenstored/core.c:628 | needs-lab

**Code.** When the memory quota check in `db_write()` fails, the function returns the ENOMEM from `domain_memory_add()` without setting errno (core.c:621-628, domain.c:2084-2085). `write_node_raw()` turns this into a plain EIO, again without setting errno (core.c:854-856), unlike its other error exits (831-832, 837-838). Two request handlers then `return errno`: `do_set_perms()` (core.c:1867-1868) and the branch of `do_write()` that modifies an existing node (core.c:1621-1622). In `do_set_perms()` errno was set to 0 just before: `domain_nbentry_dec()` and `domain_nbentry_inc()` (core.c:1861-1865) account the node count through `acc_add_changed_dom()`, which sets errno to 0 (domain.c:1057, reached from 1910). The only call on the failing path that may change errno again is the `syslog()` in `domain_chk_quota()` the first time the hard quota is hit (domain.c:2033-2040). Later attempts return at 2034-2035 without it. So the handler returns 0. `process_message()` sends an error only for a non-zero return (core.c:2102-2105), so no reply is queued, `conn->in` stays set, and `consider_message()` fails `assert(conn->in == NULL)` (core.c:2158).

**Reach.** Any unprivileged domain, on nodes it owns. Its accounted node memory has to be just under the 2.5 MB hard quota, so that its ring is still read (`domain_can_read()`, domain.c:536-537). Growing one node by a few bytes then crosses the quota, for example a longer value or one more permission entry within the limit of 5. With nodes of up to 2048 bytes plus their names, getting near the quota takes about 640 nodes, well within the 1000-node quota.

**Effect.** dom0's xenstored aborts, which stops xenstore service for every domain.

**Newer code and earlier reports.** The same code is in r43 (core.c:858 `return EIO`, domain.c:915 `errno = 0`), dev-qubes and staging. No tracker item covers it. The redo lane's X44-0249R-01 is the same chain.

**What a test should observe.** Run a lab xenstored with default options. An unprivileged domain whose node memory is just under the hard quota sends an XS_SET_PERMS, or an XS_WRITE to an existing node, that makes one of its own nodes cross the quota. Expected result: the journal shows "Domain <id> exceeds hard memory quota", then xenstored aborts with the assertion message for `conn->in == NULL` in `consider_message`, instead of sending the domain an ENOMEM reply. A second attempt after the first message should give the same result without the syslog line in between.

## X44-0249-01 | tools/xenstored/core.c:1867 | duplicate X44-0248-01

This is the handler half of the X44-0248-01 error path: `do_set_perms()` and `do_write()` return errno after a `write_node()` failure that didn't set it (core.c:1621-1622, 1867-1868). In `do_set_perms()` errno is reliably 0 (see X44-0248-01). In `do_write()` it is whatever an earlier call left, because xenstored is single-threaded and keeps errno across requests, and a successful `get_node()` doesn't reset it. So the `do_write()` path depends on the request before it. My reading is the same as for X44-0248-01: needs-lab.

## X44-0249-02 | tools/xenstored/core.c:1737 | needs-lab

**Code.** `rm_node()` treats every WALK_TREE_ERROR_STOP from its subtree walk as store corruption and calls `corrupt()` (core.c:1735-1746), under a comment that says an unprivileged guest can't trigger it (1738-1742). Inside a transaction, reading a node the transaction hasn't touched adds it to the transaction. That read fails with ENOSPC once the transaction holds 1023 nodes (transaction.c:249-253 and 296; the limit is 1024 at domain.c:104, checked as `val >= quota` at domain.c:422). `read_node_can_propagate_errno()` documents ENOSPC as a quota error that callers pass on (core.c:803-812). But `walk_node_tree()` maps every read error except ENOENT to WALK_TREE_ERROR_STOP (core.c:1973-1987). So an XS_RM in such a transaction, on a node with a child the transaction hasn't read, ends in `corrupt()`. That function logs and runs `check_store()` (core.c:2502-2520), a walk of the whole tree plus a pass over every entry of the node table (core.c:2440-2444, 2460-2498).

**Reach.** Any unprivileged domain, on its own nodes. It can fill a transaction with reads, and reads of missing nodes count as well (core.c:708-714). The transaction is marked failed (transaction.c:321) but still accepts requests, because `transaction_lookup()` doesn't check `fail` (transaction.c:457-469). The failed child read leaves the count at 1023, so each further XS_RM of the same node in the same transaction runs `check_store()` again. None of these requests pays the write rate limit. `access_node()` debits only writes outside transactions (transaction.c:234-238), and a failed transaction never reaches the debit at commit (transaction.c:541-551).

**Effect.** Each such request costs one full store check in dom0's single-threaded xenstored, and other domains' requests wait meanwhile. On a consistent store the check changes nothing, but its cost grows with the store size. It grows faster when many nodes share one hash chain (X44-0254-01), because the check looks up every node.

**Newer code and earlier reports.** The same code is in r43 (the comment at core.c:1732, transaction.c:251), dev-qubes and staging. No tracker item covers it. The redo lane's X44-0249R-04 is the same finding. V-026S-01 in VARIANTS.md is a second guest-reachable `corrupt()` call of the same kind.

**What a test should observe.** For each such XS_RM, the journal shows "corruption detected by connection <id>: err No space left on device: error when deleting sub-nodes of <path>", followed by "Checking store ..." and "Checking store complete.", and the domain gets EIO. Repeating the request in the same transaction repeats the three lines. The test should record the time between the two check lines on a store of realistic size, and how long a request from another domain waits meanwhile.

## X44-0249-03 | tools/xenstored/core.c:1844 | refuted

**Code.** `do_set_perms()` calls `domain_alloc_permrefs()` (core.c:1844) before it looks up the node and checks ownership (1850-1858). For each domid in the new permission list that xenstored doesn't know, `domain_alloc_permrefs()` asks Xen. It marks entries for missing domains as ignored and adds a `struct domain` for existing ones (domain.c:1789-1796). A missing domid in the first entry makes the request fail with ENOENT (core.c:1846-1847) before any permission check, so the error code tells the sender whether that domid exists.

**Why this is no defect.** Domid existence isn't hidden from guests. Xen tells any domain: `EVTCHNOP_bind_interdomain` returns -ESRCH for a missing remote domain before its XSM check, and -EINVAL for an existing domain with a wrong port (xen/common/event_channel.c:395-396, 425-438). The extra work per request is at most four lookups, because the permission-count quota of 5 is checked first as `val >= quota` (core.c:1833). A `struct domain` added for an existing domain that isn't yet introduced is freed once Xen reports that domain gone (`do_check_domain()`, domain.c:704-707). So these entries can't outnumber the live domains.

**Newer code.** dev-qubes and staging match r44. r43 has the same order of checks (core.c:1839).

## X44-0249-04 | tools/xenstored/core.c:1551 | code-note

**Code.** `create_node()` checks the node quota once for each new path level with `domain_quota_add_exceeds(conn->domain, ACC_NODES, 1)` (core.c:1548-1554). That check reads only the committed count `d->acc_val[ACC_NODES]` (domain.c:425-431). The nodes created earlier in the same request are counted through `domain_nbentry_inc()` in the per-request list (domain.c:1900-1912), and reach `acc_val` only when the reply commits them (`acc_commit()` in `send_reply()`, core.c:1084). So one XS_WRITE or XS_MKDIR with many missing path levels passes the check at every level if the domain started below its quota. The lead's second part is about `domain_nbentry_inc()` failing (core.c:1563-1566). Then `create_node()` removes only the current node. It undoes neither the levels already written nor fails the transaction, unlike its `err:` path (1572-1590).

**Reach.** Any unprivileged domain. The path length limit (XENSTORE_REL_PATH_MAX, domain.c:106-108) allows about a thousand one-character levels, so a domain can end up with roughly twice its 1000-node quota, once. After that every create fails the check. `domain_nbentry_inc()` can fail only when memory allocation fails. The owner of a node an unprivileged domain creates is that domain (core.c:1483-1484), and its own `struct domain` is used directly (domain.c:1882-1883).

**Effect.** The node quota can be exceeded about twofold. Memory stays capped, because `db_write()` charges each node to the domain's memory account and checks the 2.5 MB quota at once (core.c:621-628). So the extra nodes stay within the domain's memory quota, and no other domain is affected. The missing rollback leaves stray nodes only after a failed allocation in dom0.

**Newer code and earlier reports.** r43 checks `domain_nbentry(conn) >= hard_quotas[ACC_NODES].val`, which counts the request's pending nodes, so the first part is new in r44. dev-qubes and staging match r44. The redo lane's X44-0249R-02 and X44-0249R-08 are the same two parts.

## X44-0249-05 | tools/xenstored/core.c:1915 | code-note

**Code.** core.h documents WALK_TREE_RM_CHILDENTRY as "Remove the child entry from its parent ... implies to not descend below the current node" (core.h:460-462). For an enter callback, `walk_call_func()` replaces that value with the result of `rm_from_parent()`, which is WALK_TREE_OK on success (core.c:1913-1915, 1900). The walk then descends into the children of the node whose entry it just removed (core.c:1942-1958, 1996-1997). The only enter callback that returns this value is `check_store_step()`, for a node name it has already seen, that is, a duplicated child entry (core.c:2384-2386). On this second visit every child of the duplicated node is already marked as seen too. So each child also returns WALK_TREE_RM_CHILDENTRY, and its entry is removed from the duplicated node (rm_from_parent() rewrites the parent, core.c:1662-1671), level by level. Instead of dropping one duplicate entry, the check unlinks the whole subtree below it, and the next check deletes those nodes as orphans.

**Reach.** Only with a duplicated child entry already in the store. I found no request sequence that creates one. `construct_node()` adds entries only for missing nodes (core.c:1441-1468), and a transaction whose parent node changed meanwhile fails at commit. `check_store()` runs at start-up, on dom0's XS_CONTROL check, and from `corrupt()`.

**Effect.** When the store is already inconsistent, the repair loses the nodes below the duplicated entry.

**Newer code.** The same in r43 (`walk_call_func()` is identical), dev-qubes and staging.

## X44-0249-06 | tools/xenstored/core.c:2920 | code-note

**Code.** `handle_input()` allocates `conn->in` before it reads the header, and keeps it when the read returns less than a full header (core.c:2171-2191). `readchn()` reads the ring indexes again and copies what is there at that moment (domain.c:497-516). So a domain that moves its request index back after `domain_can_read()` saw data (domain.c:540) leaves a buffer with `inhdr` set and `used` 0. `dump_input_buffered_data()` then calls `fwrite(&in->hdr, 0, 1, fp)` with `hlen = used = 0`. fwrite() returns 0 for a zero size, so the function reports "Dump read data error" (core.c:2917-2921). The output side guards the same case (core.c:2977).

**Reach.** A guest can create the state. Only dom0 can start the live update that dumps it (`lu_dump_state()`, lu.c:308-352).

**Effect.** `do_lu_start()` sends the error string back to the dom0 requester and frees the live-update session, and xenstored keeps running the old binary (lu.c:433-451). Since the guest can keep the state as long as it writes nothing more, it can make dom0's live updates fail. Nothing else changes.

**Newer code and earlier reports.** The same in r43 (core.c:2881), dev-qubes and staging. The redo lane's X44-0249R-07 is the same.

## X44-0250-01 | tools/xenstored/core.c:2956 | duplicate X44-0249-06

`dump_state_buffered_data()` passes `c->in` to `dump_input_buffered_data()` (core.c:2956). That is the caller of the same zero-size fwrite() described under X44-0249-06, from the same buffer state. My reading: code-note.

## X44-0252-01 | tools/xenstored/domain.c:1275 | duplicate tracker patch 03

**Code.** `do_set_target()` makes the stub domain's connection hold a talloc reference to its target's connection, and stores the pointer in `conn->target` (domain.c:1236-1237). `destroy_conn()` drops that reference (core.c:428-429). `do_release()` calls `talloc_free()` on the released domain's connection (domain.c:1275). With a reference present, xenstored's talloc only removes the newest reference and returns (talloc.c:557-560). The target's connection stays, the stub domain's reference is gone, and the stub domain's `conn->target` now points to a connection it no longer holds. If that connection is freed later while the stub domain's connection still exists, `conn->target` dangles. It is read in permission checks (core.c:889) and in `destroy_conn()`.

**Reach.** XS_RELEASE is a dom0 request. libxl sends it only on soft reset (libxl_create.c:2386). Soft reset and normal destruction both destroy the stub domain before the guest (libxl_domain.c:1301-1303, before 1639), so the stub domain's connection is gone before the target's is freed. Under Qubes defaults nothing dangles.

**Verdict.** Already in tracker patch `patches/verified/ecosystem-xenstored-20261211/03-xen-staging-xenstored-0001-connection-reset-target-release.patch` (advisory 26, the H1-xenstored RFC series). Its message says `do_release()` "calls talloc_free(domain->conn) directly ... leaving conn->target dangling once the domain later exits". My reading: code-note, because the order is dom0's.

## X44-0252-02 | tools/xenstored/domain.c:1073 | duplicate tracker patch 03

**Code.** `domain_conn_reset()` frees `conn->in` without clearing it (domain.c:1073), and `do_introduce()` calls it on every XS_INTRODUCE (domain.c:1182-1186). If the domain's connection already existed and had a partly received request, the next `handle_input()` sees a non-NULL `conn->in` and writes into the freed buffer (core.c:2171-2177).

**Reach.** This needs dom0 to introduce a domain whose connection still exists. libxl introduces a domain again only after a soft reset, which releases it first (libxl_create.c:2386). For PVH that frees the connection, so the new introduce creates a fresh one. For HVM the reset stops before the new introduce. A Linux stub domain is suspended without a QMP save (libxl_dom_suspend.c:170-180), so the device-model save file that `domain_soft_reset_cb()` renames doesn't exist (libxl_create.c:2249-2257). Under Qubes defaults the freed `conn->in` is never used again.

**Verdict.** Tracker patch 03 (above) fixes it: "domain_conn_reset() frees conn->in without setting conn->in = NULL". My reading: code-note.

## X44-0252-03 | tools/xenstored/domain.c:652 | duplicate R/ENTRY-XEN-20261217/FINDINGS.md FINDING-02

`fire_special_watches()` also fires `@releaseDomain/<domid>` with MATCH_DEPTH (domain.c:652-658), so watchers that use a watch depth see other domains' domids and the times they shut down. This is FINDING-02 of ENTRY-XEN-20261217, which XV-027 also matched for X44-0256-02. The domid form exists only in r44; r43 has no WATCH_DOM.

## X44-0252-04 | tools/xenstored/domain.c:723 | duplicate tracker patch 03

**Code.** When a dead domain still has a connection, `do_check_domain()` clears `domain->conn`, unlinks the connection from the autofree context and sets `*notify = false`, expecting `destroy_domain()` to fire `@releaseDomain` (domain.c:720-728). If a stub domain still holds a reference to that connection (domain.c:1236), neither the connection nor its talloc child `struct domain` is freed. The domain then stays in `domhash` without a connection, and no `@releaseDomain` fires for now. The cleared flag also drops a generic event that an earlier domain in the same scan asked for, because `check_domains()` uses one flag for the whole scan (domain.c:749-757). The events come later, when the stub domain's connection is freed.

**Reach.** The target has to be dead while its stub domain lives. libxl destroys the stub domain first (libxl_domain.c:1301-1303, 1639), and a guest can't make itself dead before that.

**Verdict.** Tracker patch 03 covers it: "do_check_domain() unlinks conn without detaching and freeing struct domain". My reading: code-note.

## X44-0252-05 | tools/xenstored/domain.c:318 | code-note

**Code.** `wrl_check_timeout()` computes `(uint64_t)(-domain->wrl_credit * 1000)` in int arithmetic, with `wrl_credit` an int32_t (domain.c:115, 318), under a comment that the credit can't go below one transaction's cost (316-317). That isn't true. One request can pay many debits, one per node it writes or deletes outside a transaction (`access_node()`, transaction.c:234-238; `wrl_apply_debit_actual()`, domain.c:344). The product overflows once the credit is below about -2,147,483. That takes more than 2,147 debits of 1000 each (domain.c:188) in one request.

**Reach.** One domain alone can't get there under the default quotas. A request debits only for the nodes it writes or removes, and a domain owns at most about 2,000 nodes (1000 plus the X44-0249-04 overshoot), which keeps the product near 2.0e9, under INT_MAX. A domain with negative credit can't send another request until its credit is back at zero or above (domain.c:531-533). Cooperating domains can get there. A node's owner may give another domain write access to it (core.c:1849-1858). That domain's new nodes below it are its own and count against its own quota (core.c:1483-1484), and the owner's XS_RM then removes the whole subtree with one debit per node, charged to the owner (core.c:1700, transaction.c:234-238). Two or three domains together can therefore put more than 2,147 nodes under one node.

**Effect.** The int product overflows, which is undefined behaviour and in practice wraps. The wakeup time is then wrong in one of two ways. Usually the wrapped value turns into a huge unsigned one, the wakeup is capped at INT_MAX (domain.c:321), and the requester is unblocked only on the next unrelated event. For some credit values the wrapped product is small, and xenstored wakes earlier than needed, rechecks and sleeps again, until the credit recovers. Either way the cost is the requester's own delay or a few extra wakeups of xenstored, and the code shows both bounds.

**Newer code.** The same in r43 (domain.c:307), dev-qubes and staging.

## X44-0253-01 | tools/xenstored/domain.c:1789 | refuted

This is the code of X44-0249-03, seen from `domain_alloc_permrefs()`. The lead adds that the function asks Xen once for each domid it doesn't know and allocates a `struct domain` for an existing one (domain.c:1789-1796). Neither is a defect. A request carries at most four entries, because `do_set_perms()` checks the entry count against the quota of 5 first, as `val >= quota` (core.c:1833, domain.c:422). A `struct domain` added this way for a domain that was never introduced is freed once Xen reports that domain gone (`do_check_domain()`, domain.c:704-707), so such entries can't outnumber the live domains. Whether a domid exists is no secret either: Xen's `EVTCHNOP_bind_interdomain` returns -ESRCH for a missing remote domain before its XSM check (xen/common/event_channel.c:395-396, 438).

**Newer code.** dev-qubes and staging match r44; r43 has the same order of checks.

## X44-0253-02 | tools/xenstored/domain.c:1784 | duplicate tracker patch 07

`domain_alloc_permrefs()` reads `conn->domain->features` for a DOMID_ANY entry (domain.c:1783-1786). `conn->domain` is NULL only for Unix-socket connections, which are dom0 processes. This is ENTRY-XEN-20261217 FINDING-03, fixed by tracker patch `patches/verified/ecosystem-xenstored-20261211/07-xen-staging-xenstored-0005-domid-any-null-deref-v2.patch`. The lead itself says it is dom0-only. My reading: code-note.

## X44-0253-03 | tools/xenstored/domain.c:1806 | duplicate tracker patch 06

This is the same defect as X44-0256-03, which XV-027 matched to tracker patch `patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch`. A transaction commit writes a cached node with a new generation, so a permission entry for a dead domid becomes valid for a later domain with the same domid. Qubes never reuses a domid (qubes-vmm-xen patch `1011-Always-allocate-domid-sequentially-and-do-not-reuse-`), so this can't happen under Qubes defaults. My reading: code-note.

## X44-0253-04 | tools/xenstored/domain.c:1884 | needs-lab

**Code.** A transaction keeps its own copies of the nodes it has read. When a domain dies, `domain_tree_remove()` walks only the global tree (`walk_node_tree()` with conn NULL, domain.c:620-630). So a copy held by another domain's transaction still names the dead domain as owner (`get_node_owner()` returns `perms[0].id`, core.h:259-262). An XS_RM of that node inside the transaction reaches `delnode_sub()`. Its `domain_nbentry_dec()` call (core.c:1704) passes `no_dom_alloc` to `domain_acc_add()` (domain.c:2010-2013). The owner has no `struct domain` any more, so `domain_acc_add()` calls `corrupt("Missing domain")` and fails (domain.c:1884-1889). `delnode_sub()` returns WALK_TREE_ERROR_STOP (core.c:1705), and `rm_node()` calls `corrupt()` a second time (core.c:1744). That is two full store checks for one request. This path doesn't mark the transaction failed, and the deletion was never done (core.c:1707-1708). `check_store()` also keeps the copies of live transactions, because `clean_store_()` cuts transaction keys down to the transaction id (core.c:2420-2424). So repeating the XS_RM in the same transaction repeats both checks.

**Reach.** It takes two unprivileged domains. The owner of a node grants a second domain write access to it; an unprivileged owner may change the permissions but not the owner (core.c:1855-1858). The second domain reads the node inside a transaction, and the owner then shuts down and is destroyed. Under Qubes defaults no two qubes share writable nodes, so this needs two cooperating domains, for example two compromised qubes. It is a second trigger of the X44-0249-02 effect: harder to set up, with twice the cost per request.

**Effect.** The same as X44-0249-02, with two `check_store()` runs per XS_RM.

**Newer code and earlier reports.** The same in r43 (the "Missing domain" `corrupt()` at domain.c:1439), dev-qubes and staging. The redo lane's X44-0249R-05 is the same chain seen from `delnode_sub()`.

**What a test should observe.** Domain B is destroyed while domain A has B's node open in a transaction. Each XS_RM of that node from A in the transaction then logs "corruption detected by connection <A>: ... Missing domain <B>" and "... error when deleting sub-nodes of <path>". Each message is followed by a store check ("Checking store ..." / "Checking store complete."), and A gets EIO. Repeating the request repeats both.

## X44-0253-05 | tools/xenstored/domain.c:2004 | duplicate X44-0249-04

This is the node-quota overshoot of X44-0249-04, seen from `domain_nbentry_inc()` (domain.c:2004-2008), which only queues the increment for the request. My reading: code-note.

## X44-0253-06 | tools/xenstored/domain.c:2084 | code-note

**Code.** `domain_memory_add()` reads the accounted memory of `domid`, the node's owner (domain.c:2076). `domain_chk_quota()` then compares that value with the quota of `conn->domain`, the writer, and records and logs the result for the writer (domain.c:2021-2041, 2084). The two differ when a domain writes a node that another domain owns. That happens when a stub domain writes its target's nodes, or when a domain was given write access by another domain. Decreases pass `no_quota_check` (`domain_memory_add_nochk()`, domain.h:145-149), so the unsigned wrap of a negative `ret + mem` that the lead mentions can only set the writer's report flags or log a line. It can't change a result.

**Reach and effect.** Under the default quotas every unprivileged domain has the same limits, so the decision matches a check against the owner's quota. Only the log line and the writer's `hard_quota_reported` flag go to the wrong domain. A per-domain quota, which dom0 would have to set, or a guest-writable node whose owner holds more node memory than the writer's quota (dom0 on a busy system, for example) would make the writer's own write fail with ENOMEM. Either way the effect stays with the writer's requests.

**Newer code.** The same in r43 (domain.c:1584-1646), dev-qubes and staging.

## X44-0254-01 | tools/xenstored/hashtable.c:89 | needs-lab

**Code.** The nodes of all domains live in one hash table keyed by the full path (`nodes`, core.c:2336; lookups at 546 and 634-636). The key hash is DJB2 from a fixed seed (`hash_from_key_fn()`, core.c:2312-2322), followed by a fixed mixing step (hashtable.c:89-98). Nothing in it is secret, and DJB2 collisions are easy to build. Two-character blocks with equal value, such as "Ez" and "FY", can be swapped anywhere in a name, and a few chosen characters steer the hash to any wanted value. A lookup walks its whole bucket and calls strcmp() for every entry whose stored 32-bit hash is equal (hashtable.c:144-162). Names with one full hash share one bucket whatever the table size, and `hashtable_add()` searches that bucket before each insert (hashtable.c:169-170).

**Reach.** Any unprivileged domain chooses the names of its own nodes, up to its node quota (1000, about 2000 with X44-0249-04) and its memory quota, which counts the name length too (`db_write()`, core.c:601 and 621). It can give all of them one full hash, and that can be the hash of a chosen path of another domain.

**Effect.** A lookup of a name with that hash does up to about a thousand strcmp() calls and the walk of the chain, instead of one or two. That slows the domain's own requests, every lookup of the targeted path by its owner or by dom0's tools, and every pass over the whole store. `check_store()` looks up each node it visits in a second table that uses the same hash function (core.c:2384-2389, 2470), so its cost grows with the square of the chain length, and X44-0249-02 and X44-0253-04 let a guest start `check_store()` again and again. xenstored is single-threaded, so the time is taken from every domain's requests. The code doesn't show how large the slowdown is next to normal request costs, so only a test can size it. The first draft of this lane called this a code-note because other names in the bucket compare only the stored hash; that overlooked that the colliding hash can be the target path's own.

**Newer code and earlier reports.** The same hash and table code in r43, dev-qubes and upstream staging. No XSA in xsa-history.tsv touches it, and no tracker item covers it.

**What a test should observe.** On a lab xenstored with default options, let one unprivileged domain create about 1000 nodes with long names that share one full hash, and in a second run the same number of nodes with names of the same length that don't collide. In both runs, measure (a) how long another domain's loop of XS_READs of one of its own paths takes, with the colliding names aimed at that path's hash, and (b) the time between "Checking store ..." and "Checking store complete." in dom0's journal for one store check.
