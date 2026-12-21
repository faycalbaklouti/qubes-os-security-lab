# Findings: X44-0252 (`tools/xenstored/domain.c:1-1446`, tree `r44`)

## LEAD X44-0252-01 | tools/xenstored/domain.c:1275 | do_release() calls talloc_free() on a stubdom-referenced conn, leaving conn->target dangling
- **Path:** Privileged `XS_RELEASE` -> `core.c:2027` (`wire_funcs[XS_RELEASE]`) -> `domain.c:1263` (`do_release`) -> `domain.c:1275` (`talloc_free(domain->conn)`) -> `talloc.c:558-560` (`talloc_reference_destructor(tc->refs)`). Triggered by a guest via `libxl_create.c:2386` (`soft_reset_dm_suspended` -> `xs_release_domain`) on an HVM domain paired with a stubdom via `libxl_dm.c:2205` (`xs_set_target` -> `domain.c:1236`). Subsequent stubdom xenbus requests reach `core.c:889` (`perm_allows_conn`: `conn->target->id`); stubdom teardown reaches `core.c:429` (`destroy_conn`: `talloc_unlink(conn, conn->target)`).
- **Control and defect:** When a stubdom holds `talloc_reference(stubdom->conn, target->conn)` (`domain.c:1236`), `do_release()` calls `talloc_free(domain->conn)` instead of `talloc_unlink(talloc_autofree_context(), domain->conn)`:
  ```c
  /* tools/xenstored/domain.c:1272-1276 */
  conn_delete_all_watches(domain->conn);

  talloc_free(domain->conn);
  ```
  In `talloc.c:558-561`, `talloc_free()` removes `tc->refs` (the stubdom's reference) and returns `-1` without freeing `target->conn`. Consequences:
  - `shown`: `target->conn` remains live while `stubdom->conn->target` loses its talloc reference.
  - `shown`: once `target->conn` is freed by `do_check_domain()` (`domain.c:724`) or a second `do_release()`, `stubdom->conn->target` becomes a dangling pointer read on every stubdom request in `perm_allows_conn()` (`core.c:889`: `conn->target->id`) and passed to `talloc_unlink()` in `destroy_conn()` (`core.c:429`).
  - `inferred`: heap reuse of the freed `struct connection` slot by another domain or dom0 connection grants the stubdom that connection's xenstore `id` permissions or causes memory corruption / crash in dom0 `xenstored`.
- **Preconditions under Qubes defaults:** HVM qubes with PV64 stubdoms (`sys-net`, `sys-usb`) set `conn->target` via `XS_SET_TARGET`, XSM is off. However, `qubes-core-admin/templates/libvirt/xen.xml` configures `<on_poweroff>destroy</on_poweroff>` and `<on_reboot>preserve</on_reboot>` without enabling libxl soft-reset, so the upstream soft-reset `xs_release_domain()` path is not triggered by a guest alone under default Qubes config. Unknown whether any other dom0 toolstack path invokes `XS_RELEASE` while a stubdom stays alive.
- **Decisive lab observation:** Under ASan-built `xenstored`, issue `XS_SET_TARGET(stub, target)`, `XS_RELEASE(target)`, destroy `target`, and send a xenstore read from `stub`; observe a heap-use-after-free read in `perm_allows_conn()` (`core.c:889`) on memory freed at `do_check_domain()` (`domain.c:724`).
- **Duplicate search:** Unfixed in upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `ce17dc6742`; `git log -L 1263,1280` last touched by `9260e41e73`). Related to `XSA-233` (`562a1c0f7e`), which fixed `check_domain` to use `talloc_unlink()` but missed `do_release()`. **Already in tracker:** `work/H1-xenstored/kits/01-xenstored-release-stubdom-uaf/0001-tools-xenstored-drop-device-model-references-in-do_r.patch` (sent as `[RFC PATCH 1/2]` on 2026-12-12, `proofs/xen__xenstored__release-stubdom-uaf`).
- **r43 comparison:** Same vulnerable `talloc_free(domain->conn)` at `r43:tools/xenstored/domain.c:1116`.
- **Variants:** Checked `xenidx.py similar r44:tools/xenstored/domain.c:do_release` (`destroy_domain:666`, `do_check_domain:692`, `domain_conn_reset:1065`) and `query "talloc_free or talloc_unlink on domain connection referenced by target stubdom"` (`talloc.c:talloc_unlink`, `talloc.c:talloc_free`, `domain.c:destroy_domain`, `domain.c:do_release`); also checked `read_state_connection:2221` (also creates `talloc_reference(domain->conn, tdomain->conn)`). `do_check_domain:724` uses `talloc_unlink` (separate defect in LEAD 04); `do_release` is the only caller using `talloc_free` on a referenced `domain->conn`.
- **Optional features/defaults:** Stubdom target binding (`XS_SET_TARGET`) is enabled by default for Qubes HVM qubes (`libxl_dm.c:2205`). Libxl soft-reset (`on_soft_reset` -> `libxl_create.c:2386`) is not configured in `qubes-core-admin/templates/libvirt/xen.xml` (guest cannot change dom0 libvirt policy).
- **Ratings:** `defect: high` (clear talloc reference-management bug causing heap UAF and potential dom0 xenstore privilege confusion); `trigger under Qubes defaults: low` (upstream soft-reset trigger is absent from default Qubes `xen.xml`, though any dom0 `XS_RELEASE` before stubdom teardown triggers it).

## LEAD X44-0252-02 | tools/xenstored/domain.c:1073 | domain_conn_reset() frees conn->in without clearing it to NULL
- **Path:** Guest writes an incomplete xenbus request to its shared ring -> `core.c:2868` (`handle_input`) -> `core.c:2172` (`conn->in = new_buffer(conn)`). Dom0 later re-introduces the domain -> `core.c:2025` (`wire_funcs[XS_INTRODUCE]`) -> `domain.c:1160` (`do_introduce`) -> `domain.c:1182` (`introduce_domain` returns existing `domain`) -> `domain.c:1186` (`domain_conn_reset`) -> `domain.c:1073` (`talloc_free(conn->in)`). Guest then writes new bytes to the reset ring -> `core.c:2171` (`handle_input` uses non-NULL dangling `conn->in`).
- **Control and defect:** `domain_conn_reset()` frees `conn->in` without setting it to `NULL` (unlike `ignore_connection()` at `domain.c:1100-1101`):
  ```c
  /* tools/xenstored/domain.c:1065-1078 */
  static void domain_conn_reset(struct domain *domain)
  {
      struct connection *conn = domain->conn;

      conn_delete_all_watches(conn);
      conn_delete_all_transactions(conn);
      conn_free_buffered_data(conn);

      talloc_free(conn->in);

      domain->interface->req_cons = domain->interface->req_prod = 0;
      domain->interface->rsp_cons = domain->interface->rsp_prod = 0;
      xen_wmb();
  }
  ```
  - `shown`: `new_buffer()` (`core.c:1008`) registers no destructor to clear `conn->in`, so `conn->in` remains a dangling pointer after `talloc_free(conn->in)`.
  - `shown`: on the guest's next ring write, `handle_input()` (`core.c:2171-2228`) skips `new_buffer()`, reads/writes freed `struct buffered_data` fields (`in->pend.ref.domid`, `in->inhdr`, `in->used`, `in->hdr.raw`, `in->buffer`), and passes freed `in` to `talloc_array()` / `consider_message()` (heap UAF / double-free / `assert(conn->in == NULL)` crash at `core.c:2158`).
- **Preconditions under Qubes defaults:** Requires dom0 invoking `XS_INTRODUCE` on an already-introduced domain (or chained with LEAD 01 where `XS_RELEASE` failed to free `domain->conn` before re-introduction). Standard Qubes qube lifecycle destroys and recreates domains rather than re-introducing them in place; unknown whether any Qubes suspend/resume or dom0 helper re-issues `XS_INTRODUCE` on a live domain.
- **Decisive lab observation:** Under ASan-built `xenstored`, have a guest place a partial (<16-byte) header on its xenbus ring so `handle_input` buffers `conn->in`, issue `XS_INTRODUCE` for the same domid, then write again to the guest ring; observe a heap-use-after-free in `handle_input()` (`core.c:2178`).
- **Duplicate search:** Unfixed in upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `ce17dc6742`; introduced by commit `cc06124648`). Sibling of `XSA-325` (`d2fa370d3e`), where `ignore_connection()` properly clears `conn->in = NULL`. **Already in tracker:** `work/H1-xenstored/kits/01-xenstored-release-stubdom-uaf/0002-tools-xenstored-clear-conn-in-in-domain_conn_reset.patch` (sent as `[RFC PATCH 2/2]` on 2026-12-12).
- **r43 comparison:** Same bug at `r43:tools/xenstored/domain.c:931`.
- **Variants:** Checked `xenidx.py similar r44:tools/xenstored/domain.c:domain_conn_reset` (`do_reset_watches`, `do_release`, `ignore_connection`, `destroy_conn`, `console/daemon/io.c:cleanup_domain`) and `query "free connection input buffer without setting pointer to NULL"` (`conn_free_buffered_data`, `free_buffered_data`, `destroy_conn`, `handle_input`). `ignore_connection:1101` sets `conn->in = NULL`, `conn_free_buffered_data` unlinks from `out_list`, and `cleanup_domain` nulls its pointers; no other missing `conn->in = NULL` found.
- **Optional features/defaults:** Re-introduction via `XS_INTRODUCE` depends on dom0 toolstack lifecycle (`libxl_dom.c:510` / soft-reset); Qubes `xen.xml` uses `destroy`/`preserve` rather than soft-reset (guest cannot change this).
- **Ratings:** `defect: high` (unconditional dangling pointer leading to heap UAF in dom0 `xenstored`); `trigger under Qubes defaults: low` (requires dom0 re-introducing an already-introduced domain).

## LEAD X44-0252-03 | tools/xenstored/domain.c:652 | fire_special_watches() leaks all domains' domids and lifecycle timing to any unprivileged qube via @releaseDomain/<domid>
- **Path:** Unprivileged qube sends `XS_WATCH` with 3 arguments (`"@releaseDomain"`, token, `"1"`) -> `core.c:2019` (`wire_funcs[XS_WATCH]`) -> `watch.c:231` (`do_watch`) -> `watch.c:241` (`feature_available(conn, XENSTORE_SERVER_FEATURE_WATCHDEPTH)` returns true from `domain.c:47,884`). When any other qube shuts down or is destroyed -> `domain.c:793` (`do_check_domains`) -> `domain.c:713` (`do_check_domain`) or `domain.c:685` (`destroy_domain`) -> `domain.c:637` (`fire_special_watches`) -> `domain.c:655-658` (`fire_watches` with `"@releaseDomain/%u"` and `node = @releaseDomain`) -> `watch.c:84` (`watch_permitted` sees `DOMID_ANY: XS_PERM_READ` set at `core.c:2333,2347`).
- **Control and defect:** Every domain receives `XENSTORE_SERVER_FEATURE_WATCHDEPTH` by default (`domain.c:46-48, 884`), and `@releaseDomain` grants read permission to `DOMID_ANY` (`core.c:2331-2348`). `fire_special_watches()` emits `"@releaseDomain/<domid>"` using that world-readable node:
  ```c
  /* tools/xenstored/domain.c:652-659 */
  if (watchdom_flag & WATCH_DOM) {
      char name_dom[24]; /* max. "@introduceDomain/domid" */

      snprintf(name_dom, sizeof(name_dom),
               "%s/%u", name, domid);
      fire_watches(NULL, ctx, name_dom, node, MATCH_DEPTH,
                   NULL);
  }
  ```
  - `shown`: any unprivileged qube watching `@releaseDomain` with depth `>= 1` receives the exact numeric `domid` and real-time shutdown (`do_check_domain:713`) and destruction (`destroy_domain:685`) events of every unrelated qube on the host.
  - `shown`: breaks cross-qube metadata isolation by exposing host-wide domain creation count/rate (sequential domids) and lifecycle timing of unrelated qubes (e.g. vault/disposable VMs).
- **Preconditions under Qubes defaults:** Enabled out of the box on `r44` (Xen 4.22.0 / Qubes OS 4.4): any PVH, HVM, driver domain, or stubdom can register the depth-1 watch without privileges. `libxl_types.idl:771` defaults `xenstore_feature_mask` to `~0U`, so `WATCHDEPTH` is not masked out.
- **Decisive lab observation:** Register a depth-1 watch on `@releaseDomain` from an unprivileged qube on `r44` xenstored, then shut down and destroy an unrelated qube; observe `@releaseDomain/<other_domid>` watch events delivered to the unprivileged qube.
- **Duplicate search:** Unfixed in upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `ce17dc6742`; introduced by `8032c10dbb` and `7e7723ea07`). **Already in tracker:** `work/ENTRY-XEN-20261217/FINDINGS.md:13` and `work/PRIORITY-ENTRY-XEN-F02-20261217/SUMMARY.md:17`.
- **r43 comparison:** Not present in `r43` (`r43:tools/xenstored/domain.c:578-594` has no `XENSTORE_SERVER_FEATURE_WATCHDEPTH` or `WATCH_DOM` suffix and only emits plain `"@releaseDomain"`).
- **Variants:** Checked `xenidx.py similar r44:tools/xenstored/domain.c:fire_special_watches` and `query "fire special watch event with domain id readable by unprivileged domains"` (`watch.c:fire_watches`, `watch.c:do_watch`, `console/daemon/io.c:watch_domain`). `@introduceDomain` (`core.c:2349`) uses `manual_node()` (priv_domid-only permissions), so unprivileged guests cannot watch `@introduceDomain/<domid>`; `@releaseDomain` is the only world-readable special node.
- **Optional features/defaults:** `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is in `XENSTORE_FEATURES` (`domain.c:47`), copied in `alloc_domain:884`; `libxl_types.idl:771` sets `xenstore_feature_mask = ~0U`; neither `qubes-vmm-xen` nor `qubes-core-admin` restricts it. Guest cannot disable/change another domain's mask, and needs no opt-in to use its own enabled bit.
- **Ratings:** `defect: medium` (cross-domain domid and lifecycle information leak in Xen 4.22 default configuration); `trigger under Qubes defaults: high` (directly reachable by any unprivileged qube on Qubes OS 4.4 / `r44`; absent on `r43`).

## LEAD X44-0252-04 | tools/xenstored/domain.c:723 | do_check_domain() clears domain->conn and suppresses *notify when stubdom reference keeps conn alive
- **Path:** Hypervisor `VIRQ_DOM_EXC` -> `core.c:2844` (`handle_event`) -> `domain.c:793` (`do_check_domains`) -> `domain.c:777` (`do_check_domain`), or live-update `check_domains()` -> `check_domain()` -> `domain.c:746` (`do_check_domain`). When a target HVM domain dies while its stubdom still holds `talloc_reference(stubdom->conn, target->conn)` (`domain.c:1236`), `do_check_domain()` runs lines 720-729.
- **Control and defect:** `do_check_domain()` assumes `talloc_unlink()` always frees `conn` and triggers `destroy_domain()`:
  ```c
  /* tools/xenstored/domain.c:720-729 */
  if (domain->conn) {
      /* domain is a talloc child of domain->conn. */
      conn = domain->conn;
      domain->conn = NULL;
      talloc_unlink(talloc_autofree_context(), conn);
      *notify = false; /* destroy_domain() fires the watch */

      /* Above unlink might result in 2 domains being freed! */
      return 1;
  }
  ```
  - `shown`: while a stubdom reference keeps `conn` alive, `talloc_unlink()` does not free `conn` and `destroy_domain()` does not run; forcing `*notify = false` suppresses the batch-end `fire_special_watches("@releaseDomain", 0, WATCH_NODOM)` (`domain.c:757,781`) for both the dead target and any unrelated domain that set `domain->shutdown = true` and `*notify = true` earlier in the same `do_check_domains()`/`check_domains()` loop (leaving that domain's `WATCH_NODOM` notification permanently lost).
  - `shown`: `domain->conn` is cleared to `NULL` while `domain` stays in `domhash` with `domain->introduced == true`; if dom0 later calls `XS_INTRODUCE` for that `domid` while the stubdom keeps `conn` alive, `introduce_domain()` (`domain.c:1148-1156`) returns `domain` with `domain->conn == NULL`, and `do_introduce:1186` -> `domain_conn_reset(domain)` (`domain.c:1067-1069`) dereferences `NULL` in `conn_delete_all_watches(NULL)`, crashing dom0 `xenstored`.
- **Preconditions under Qubes defaults:** Qubes HVM qubes run with PV64 stubdoms holding `talloc_reference`. Suppressing an unrelated domain's `@releaseDomain` requires another domain shutting down in the same `xenmanage_poll_changed_domain()` batch as a stubdom-referenced target dying. The `domain_conn_reset(NULL)` crash requires re-introducing the same `domid` while the stubdom still lives (Qubes patch `1011` disables domid wraparound reuse below 32751, preventing accidental reuse on normal creation).
- **Decisive lab observation:** With a stubdom attached via `XS_SET_TARGET`, kill the target HVM while a second domain shuts down in the same `VIRQ_DOM_EXC` poll and observe missing `@releaseDomain` (`WATCH_NODOM`) event; or issue `XS_INTRODUCE` for the dead target's domid while the stubdom remains alive and observe SIGSEGV in `domain_conn_reset()` / `conn_delete_all_watches(NULL)`.
- **Duplicate search:** Unfixed in upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `ce17dc6742`; `git log -L 692,732` last touched by `8032c10dbb`). Related to `XSA-233` (`562a1c0f7e`). Tracker `work/H1-xenstored/publish/xenstored-bundle-03-parts-not-sent.md:9` only checked UAF in `do_check_domain` (mode 5) and did not report the `*notify = false` suppression or `domain_conn_reset(NULL)` crash.
- **r43 comparison:** Same code in `r43:tools/xenstored/domain.c:650-659` (`check_domain`).
- **Variants:** Checked `xenidx.py similar r44:tools/xenstored/domain.c:do_check_domain` (`check_domain`, `do_check_domains`, `check_domains`, `destroy_domain`, `init_domain`). `find_connected_domain:1207` guards `!domain->conn`, whereas `do_introduce:1186` -> `domain_conn_reset:1067` does not.
- **Optional features/defaults:** HVM stubdoms (`XS_SET_TARGET`) are enabled by default in Qubes for HVM qubes; Qubes patch `1011` disables domid reuse below 32751 (guest cannot change either).
- **Ratings:** `defect: medium` (unconditional `*notify = false` drops `@releaseDomain` watch events and `domain->conn = NULL` leaves a NULL-deref hazard on `do_introduce`); `trigger under Qubes defaults: low` (narrow timing/re-introduce preconditions under Qubes defaults).

## LEAD X44-0252-05 | tools/xenstored/domain.c:318 | wrl_check_timeout() overflows signed 32-bit int in (-domain->wrl_credit * 1000) after multi-debit XS_RM
- **Path:** Unprivileged guest or stubdom opens a transaction (`XS_TRANSACTION_START`, setting `wrl_ntransactions >= 1`), then issues a single non-transactional `XS_RM` on a large writable subtree -> `core.c:1721` (`rm_node`) -> `core.c:1920` (`walk_node_tree`) -> per node calls both `delnode_sub()` (`core.c:1700` -> `access_node(..., NODE_ACCESS_DELETE)` -> `domain.c:369` `wrl_apply_debit_direct` -> `domain.c:333` `wrl_apply_debit_actual`) and `rm_from_parent()`/`remove_child_entry()` (`core.c:1670` -> `write_node` -> `core.c:870` `access_node(..., NODE_ACCESS_WRITE)` -> `wrl_apply_debit_actual`). Next poll iteration calls `core.c:515` (`initialize_fds`) -> `domain.c:298` (`wrl_check_timeout`).
- **Control and defect:** `wrl_credit` is `int32_t` (`domain.c:115,158`) with `wrl_config_writecost = 1000` (`domain.c:188`), and `wrl_check_timeout()` assumes `domain->wrl_credit >= -wrl_config_writecost`:
  ```c
  /* tools/xenstored/domain.c:316-323 */
  /* credit cannot go more -ve than one transaction,
   * so the first multiplication cannot overflow even 32-bit */
  num   = (uint64_t)(-domain->wrl_credit * 1000) * wrl_ndomains;
  denom = wrl_config_rate;

  wakeup = MIN( num / denom /* uint64_t */, INT_MAX );
  if (*ptimeout==-1 || wakeup < *ptimeout)
      *ptimeout = wakeup;
  ```
  - `shown`: `domain_can_read()` (`domain.c:532`) only checks `wrl_credit < 0` between requests, not within a single `XS_RM`. Each deleted node debits twice (`delnode_sub` + `remove_child_entry`, `-2000` credit/node). Because an HVM stubdom has write access to both its own and its target HVM's nodes (`conn->target`, up to `2 * ACC_NODES = 2000` nodes under default `ACC_NODES = 1000`, `domain.c:96`), deleting `>= 1074` nodes in one `XS_RM` (with `wrl_reserve` drained) drives `domain->wrl_credit <= -2,148,000`.
  - `shown`: `(-domain->wrl_credit * 1000)` is evaluated in signed 32-bit `int` before widening to `uint64_t`; for `wrl_credit <= -2,147,484`, the product exceeds `INT32_MAX` (`2,147,483,647`), causing signed integer overflow (UB).
  - `inferred`: under two's-complement wrap, a negative 32-bit result sign-extends to `0xffffffff...ULL`, distorting `wakeup` (`INT_MAX` or wrapped value) in `initialize_fds()` (affecting the domain's WRL wakeup timeout; no memory corruption).
- **Preconditions under Qubes defaults:** Default `ACC_NODES = 1000` (`domain.c:96`; `XENSTORED_ARGS` is empty in `sysconfig.xencommons.in`), XSM off. A single PVH qube reaches at most ~2000 debits (`-2,000,000`, just below `2,147,484`) unless it also deletes `>= 74` writable dom0-owned nodes; an HVM qube plus its PV64 stubdom (e.g. `sys-net`, `sys-usb`) can populate up to 2000 nodes in a shared writable subtree (`4000` debits, `-4,000,000`) and trigger the overflow directly.
- **Decisive lab observation:** Under UBSan-built `xenstored` with default quotas, populate `> 1074` nodes in a subtree writable by a stubdom+HVM pair, drain `wrl_reserve`, open a transaction, and issue one non-transactional `XS_RM` on the subtree root; observe UBSan signed-integer-overflow diagnostic at `domain.c:318` during the next `initialize_fds()` poll.
- **Duplicate search:** Unfixed in upstream `/srv/qubes-lab/repos/xen` (`dev-qubes` HEAD `ce17dc6742`; `git log -L 298,328` last touched by `f28a3b49d3`). Related to `XSA-206` (`083996c46b`, which introduced WRL). **Not in tracker** (no prior entry for `wrl_check_timeout` overflow in `/srv/qubes-lab/tracker`).
- **r43 comparison:** Same signed 32-bit multiplication at `r43:tools/xenstored/domain.c:307`.
- **Variants:** Checked `xenidx.py similar r44:tools/xenstored/domain.c:wrl_check_timeout` (`wrl_credit_update:252`, `wrl_apply_debit_actual:333`, `core.c:check_event_timeout:244`) and `query "negative credit multiplied by 1000 overflows 32-bit integer in timeout calculation"`. `wrl_credit_update:269` casts to `int64_t` before multiplying; `check_event_timeout` uses `uint64_t` subtraction only. No other signed-32-bit WRL overflow found.
- **Optional features/defaults:** `ACC_NODES = 1000` hard-coded default (`domain.c:96`, not overridden by `xenstored.service.in` or `sysconfig.xencommons.in`); PV64 stubdoms with `XS_SET_TARGET` are default for Qubes HVM qubes (`libxl_dm.c:2205`). Guests cannot raise `ACC_NODES`.
- **Ratings:** `defect: medium` (real signed 32-bit integer overflow UB breaking the documented WRL invariant, though impact is limited to corrupted poll wakeup timeout rather than memory corruption); `trigger under Qubes defaults: medium` (reachable under default Qubes HVM+stubdom quotas without privileged intervention).
