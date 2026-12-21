# Findings — Chunk X44-0256

Chunk: `X44-0256` (`r44` = Xen `4.22.0` + `qubes-vmm-xen` `main` `9b0525df4bcc`, class `G`, 37 functions across `tools/xenstored/{transaction.c,utils.c,utils.h,watch.c}`).

---

## LEAD X44-0256-01 | tools/xenstored/watch.c:357 | dump_state_watches() writes sizeof(sw) (8B) instead of xs_state_watch_ext (unpatched XSA-514) and struct xs_state_watch_ext omits 2-byte pad (sizeof 12 != offsetof(data) 10), corrupting live-update state and crashing xenstored

- **Path from attacker to the line**:
  1. Any unprivileged guest (PVH, HVM, stubdom, or driver domain) sends a 3-argument `XS_WATCH` request (`path`, `token`, `depth`) over its xenbus ring -> `core.c:handle_input` -> `core.c:process_message:2102` -> `watch.c:do_watch:231`.
  2. `watch.c:do_watch:240-245` checks `feature_available(conn, XENSTORE_SERVER_FEATURE_WATCHDEPTH)` (true by default for all domains via `domain.c:47, 884`) and stores `watch->depth >= 0` via `watch.c:add_watch:208`.
  3. On a dom0-initiated live update (`xenstore-control live-update`), `lu.c:lu_dump_state` -> `domain.c:dump_state_connections:2182` -> `watch.c:dump_state_watches:320` serializes the guest's watch at `watch.c:336-371`.
  4. The newly exec'd `xenstored` restores state via `lu.c:lu_read_state:187` -> `watch.c:read_state_watch_ext:406-412` -> `watch.c:process_state_watch:377-395` -> `utils.c:barf:26`.

- **What the attacker controls and what goes wrong**:
  The guest controls `watch->depth` (`>= 0`), `path` (`path_len`), and `token` (`token_len`). In `tools/xenstored/watch.c:325-372`:
  ```c
  struct xs_state_watch sw;
  struct xs_state_watch_ext swe;
  ...
  if (watch->depth >= 0) {
      head.type = XS_STATE_TYPE_WATCH_EXT;
      head.length = sizeof(swe);
      swe.conn_id = conn_id;
      swe.path_length = path_len;
      swe.token_length = token_len;
      swe.depth = watch->depth;
  } ...
  head.length += path_len + token_len;
  head.length = ROUNDUP(head.length, 8);
  ...
  if (watch->depth >= 0) {
      if (fwrite(&swe, sizeof(sw), 1, fp) != 1)
          return "Dump watch state ext error";
  }
  ```
  And in `tools/xenstored/xenstore_state.h:106-113` and `tools/xenstored/watch.c:406-412`:
  ```c
  struct xs_state_watch_ext {
      uint32_t conn_id;
      uint16_t path_length;
      uint16_t token_length;
      uint16_t depth;
      uint8_t data[];
  };
  ...
  void read_state_watch_ext(const void *ctx, const void *state)
  {
      const struct xs_state_watch_ext *swe = state;
      process_state_watch(ctx, swe->conn_id, (char *)swe->data,
                          (char *)swe->data + swe->path_length, swe->depth);
  }
  ```
  On x86_64 (verified with `gcc`), `sizeof(struct xs_state_watch) == 8`, `sizeof(struct xs_state_watch_ext) == 12`, and `offsetof(struct xs_state_watch_ext, data) == 10` because `struct xs_state_watch_ext` omits the 2-byte `pad` field specified in `docs/designs/xenstore-migration.md:322`.
  - **`shown` (in `r44`, unpatched XSA-514)**: `watch.c:357` writes `sizeof(sw)` (8 bytes) instead of the extended header, omitting `swe.depth`, while `head.length` (line 338) adds `sizeof(swe)` (12 bytes). Whenever `ROUNDUP(8 + path_len + token_len, 8) < ROUNDUP(12 + path_len + token_len, 8)` (e.g. `(path_len + token_len) % 8` in `{5, 6, 7, 0}`), the emitted record is 8 bytes shorter than `head.length`, so `lu.c:lu_read_data` reads 8 bytes of the next record's header into the watch record and desynchronizes the state stream until `lu_read_data` hits `barf("Inconsistent state data")` (`exit(1)`). Even when rounded lengths match, `read_state_watch_ext` reads `path[0..1]` as `swe->depth` and shifts `swe->data` by 2 bytes, corrupting the watch path/token or triggering `barf("allocation error for read watch")` in `process_state_watch:391`.
  - **`shown` (even after upstream XSA-514 commit `6b30eca0e3`)**: Changing `sizeof(sw)` to `sizeof(swe)` writes 12 bytes (including 2 uninitialized stack bytes from `swe` at offsets 10..11) before `path`, while `read_state_watch_ext` still reads `(char *)swe->data` starting at offset 10 (the 2 uninitialized stack bytes), corrupting every restored depth watch and causing `process_state_watch:391` to `barf()` when those bytes fail `canonicalize()`.
  - **`shown` (0xffff sentinel and truncation)**: `watch.c:342` (`swe.depth = watch->depth`) truncates `int` (`0..INT_MAX`) to `uint16_t`, and `read_state_watch_ext:411` passes `swe->depth == 0xffff` literally as `65535` instead of mapping `0xffff` to `-1` (unlimited) as required by `docs/designs/xenstore-migration.md:344`.

- **Preconditions under Qubes defaults**:
  - Guest type: any unprivileged qube (PVH, HVM, stubdom, or driver domain); `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is on by default (`domain.c:47, 884`).
  - Host action: requires a dom0 administrator or package script to invoke `xenstored` live update (`xenstore-control live-update`). Qubes OS does not run `xenstored` live update by default (`qubes-vmm-xen` `xen.spec.in` does not invoke live update during normal operation), and R4.4 (`4.22.0-1`) is unreleased. XSM is off under Qubes defaults.

- **Decisive observation for a lab test**:
  Register a 3-argument watch with `depth >= 0` from an unprivileged domain (for example with `(path_len + token_len) % 8 == 0` for the 8-byte stream desync in `r44`, or any `depth >= 0` after `6b30eca0e3`), then run `xenstore-control live-update`; observe `xenstored` aborting with `FATAL: Inconsistent state data` or `FATAL: allocation error for read watch` in syslog/stderr, or restoring a corrupted path/token/depth.

- **Duplicate search**:
  - `git log -L 336,363:tools/xenstored/watch.c` on `aws:/srv/qubes-lab/repos/xen`: `watch.c:357` (`sizeof(sw)` -> `sizeof(swe)`) was fixed upstream in `6b30eca0e388` (XSA-514 / CVE-2026-79607, 18 Sep 2026), which is **not** in `r44` (`4.22.0-1`). `git log -L 406,412:tools/xenstored/watch.c` and `git log -n 5 tools/xenstored/xenstore_state.h` confirm the missing `pad` field, uninitialized stack bytes, `depth` truncation, and `0xffff` handling remain **unfixed** in newest upstream (`dev-qubes`).
  - `xsa-history.tsv`: lists `XSA-514:6b30eca0e388(+1)` for `tools/xenstored/watch.c`.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate** of tracker Advisory 60 (`advisories/02-outside-threat-model-worth-fixing/60-MEDIUM-xenstored-send-event-stall-xsa514-pad-and-xenconsoled-log-cap.md`), patch `patches/verified/ecosystem-xenstored-20261211/08-xen-staging-xenstored-0006-xs-state-watch-ext-pad-v2.patch`, `QubesOS/qubes-vmm-xen#229` (closed 11 Dec 2026), `EXP-U56` N02, and `ENTRY-XEN-20261217/FINDINGS.md:107`.

- **Comparison with `r43`**:
  `r43` (Xen `4.19.6-9`) does **not** have `XS_STATE_TYPE_WATCH_EXT`, `struct xs_state_watch_ext`, `watch->depth`, or `read_state_watch_ext`; it is unaffected.

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/watch.c:dump_state_watches` and `read_state_watch_ext`: checked `domain.c:dump_state_connections`, `lu.c:lu_dump_state`, `watch.c:read_state_watch`, `core.c:dump_state_node`, `core.c:dump_state_global`.
  - `xenidx.py query --tree r44 "serialize dump state record struct with fwrite and flexible array member padding mismatch"`: checked `dump_state_align`, `dump_state_domain`, `dump_state_global`, `lu_dump_state`, `dump_state_node`, `dump_state_buffered_data`, `dump_state_connections`, `dump_state_glb_quota`.
  - Verified `sizeof` vs `offsetof` with `gcc` for every struct in `tools/xenstored/xenstore_state.h`: `xs_state_connection` (24/24), `xs_state_watch` (8/8), `xs_state_node` (16/16), `xs_state_glb_quota` (4/4), `xs_state_domain` (8/8) all match; `xs_state_watch_ext` (12/10) is the sole mismatch.

- **Optional features / modes / parameters**:
  - `XENSTORE_SERVER_FEATURE_WATCHDEPTH`: default **on** for all domains (`tools/xenstored/domain.c:47, 884`); guest cannot enable it if cleared by dom0, but dom0 leaves it on by default in `r44`.
  - `xenstored` live update (`xenstore-control live-update`): dom0-only administrative operation, **off / unused** in Qubes OS defaults (`qubes-vmm-xen/xen.spec.in` uses standard systemd service without live-update triggers); guest cannot initiate live update.

- **Ratings**:
  - `defect: high` — guaranteed live-update stream corruption and `xenstored` crash (`barf()`) on any depth watch, both in unpatched `r44` (`sizeof(sw)`) and post-XSA-514 upstream (`sizeof(swe) != offsetof(data)`).
  - `trigger under Qubes defaults: low` — guest can arm the condition trivially on R4.4, but triggering requires dom0 to run `xenstored` live update, which Qubes does not use by default (and R4.4 is unreleased).

---

## LEAD X44-0256-02 | tools/xenstored/watch.c:164 | Unprivileged guests can watch @releaseDomain with depth>=1 or @releaseDomain/<domid> via MATCH_DEPTH to observe exact domids and shutdown/destruction timing of all other qubes

- **Path from attacker to the line**:
  1. Any unprivileged qube sends `XS_WATCH` for `("@releaseDomain", token, "1")` (using `XENSTORE_SERVER_FEATURE_WATCHDEPTH`) or `("@releaseDomain/<domid>", token)` over its xenbus ring -> `core.c:process_message:2102` -> `watch.c:do_watch:231-265` -> `watch.c:check_watch_path:190` -> `core.c:canonicalize:1239` (with `allow_special = true`) -> `watch.c:add_watch:199`.
  2. Whenever any unrelated qube `D` shuts down (`domain.c:do_check_domain:713`) or is destroyed (`domain.c:destroy_domain:685`), `domain.c:fire_special_watches:652-658` formats `"@releaseDomain/<D>"` and calls `watch.c:fire_watches(NULL, ctx, name_dom, node, MATCH_DEPTH, NULL)`.
  3. `watch.c:fire_watches:148` calls `watch.c:watch_permitted:84`, which checks `node` (`@releaseDomain`, initialized at `core.c:2331-2348` with `DOMID_ANY: XS_PERM_READ`), returning `true` for every unprivileged domain.
  4. `watch.c:fire_watches:164-169` matches `MATCH_DEPTH` and calls `send_event()` with `"@releaseDomain/<D>"`.

- **What the attacker controls and what goes wrong**:
  The unprivileged guest controls the watch path (`"@releaseDomain"` with `depth = 1`, or `"@releaseDomain/<domid>"`) and token in `watch.c:do_watch:240-250`. Neither `do_watch` nor `fire_watches` restricts special `@releaseDomain/<domid>` events to privileged domains or related peers:
  ```c
  /* watch.c:147-169 */
  list_for_each_entry(i, &connections, list) {
      if (!watch_permitted(i, ctx, name, node, perms))
          continue;
      list_for_each_entry(watch, &i->watches, list) {
          ...
          case MATCH_DEPTH:
              send = streq(name, watch->node) ||
                     (watch->depth > 0 &&
                      is_child(name, watch->node,
                               watch->depth));
              break;
  ```
  - **`shown`**: Any unprivileged domain registering one watch on `"@releaseDomain"` with `depth = 1` (or exact `"@releaseDomain/<D>"`) receives `"@releaseDomain/<D>"` on both shutdown (`XENMANAGE_GETDOMSTATE_STATE_SHUTDOWN`) and destruction (`destroy_domain`) of every unrelated domain `D` on the host, contradicting `docs/misc/xenstore.txt:280-282` (which states `<wspecial>` events are sent to privileged callers or explicitly `SET_PERMS`-enabled domains only).
  - **`inferred`**: Under Qubes OS (which ships Patch `1011` preventing domid reuse, keeping domids strictly sequential), this leaks exact shutdown/teardown timestamps, total domain-creation counts since boot, disposable VM completion timing, and HVM + stubdomain domid pairs across isolated compartments. No qube names, XenStore values, or guest memory leak.

- **Preconditions under Qubes defaults**:
  - Guest type: any unprivileged qube (AppVM, DispVM, HVM, PVH, stubdom, or driver domain); no PCI passthrough or user interaction required.
  - Host config: default Qubes R4.4 (`xen-4.22.0-1`, C `xenstored` because `%define build_ocaml 0` in `qubes-vmm-xen/xen.spec.in`, unmodified `@releaseDomain` `DOMID_ANY: XS_PERM_READ` and `XENSTORE_SERVER_FEATURE_WATCHDEPTH`). XSM is off. R4.4 is currently unreleased.

- **Decisive observation for a lab test**:
  From an unprivileged domain `A` on R4.4 C `xenstored`, register `XS_WATCH("@releaseDomain", "tok", "1")` (and/or `XS_WATCH("@releaseDomain/<B>", "tok2")`), then shut down and destroy an unrelated domain `B`; observe `A` receiving `XS_WATCH_EVENT` payloads `"@releaseDomain/<B>\0tok\0"` on both shutdown and destruction (0 events on R4.3).

- **Duplicate search**:
  - `git log -L 239,247:tools/xenstored/watch.c` and `git log -n 10 tools/xenstored/watch.c` on `aws:/srv/qubes-lab/repos/xen`: introduced by `db98de120cb8`, `7d96cab92515`, `d58175d7f6` (`WATCHDEPTH`/`MATCH_DEPTH`) and `258263a4fb` (`@releaseDomain` `DOMID_ANY: XS_PERM_READ`); remains **unfixed** in newest upstream (`dev-qubes`).
  - `xsa-history.tsv`: `XSA-115` previously restricted `@releaseDomain` watches on `watch.c` (`d3f8c086d23d`); R4.4's `258263a4fb` + `WATCHDEPTH` partially regresses it.
  - Tracker / lane grep (`/srv/qubes-lab/tracker`, `earlier-reviews.tsv`): **duplicate** of `ENTRY-XEN-20261217/FINDINGS.md:14` (FINDING-02) and `PRIORITY-ENTRY-XEN-F02-20261217/SUMMARY.md`.

- **Comparison with `r43`**:
  `r43` (Xen `4.19.6-9`) does **not** have `WATCHDEPTH`, `MATCH_DEPTH`, `@releaseDomain/<domid>`, or `DOMID_ANY: XS_PERM_READ` on `@releaseDomain`; `r43` is unaffected.

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/watch.c:do_watch`: checked `add_watch`, `process_state_watch`, `queue_watches`, `do_unwatch`, `fire_watches`, `check_watch_path`.
  - `xenidx.py query --tree r44 "check special watch permission or match depth on releaseDomain"`: checked `domain.c:check_domains`, `domain.c:do_check_domain`, `domain.c:fire_special_watches`. Confirmed `@introduceDomain` remains `{ priv_domid, XS_PERM_NONE }` (`core.c:2349`), so unprivileged guests cannot receive `@introduceDomain/<domid>` events.

- **Optional features / modes / parameters**:
  - `XENSTORE_SERVER_FEATURE_WATCHDEPTH`: default **on** (`domain.c:47, 884`); guest cannot enable if disabled by dom0. Note that exact `"@releaseDomain/<domid>"` watching (2-arg `XS_WATCH`) does not even check `XENSTORE_SERVER_FEATURE_WATCHDEPTH` in `do_watch` or `fire_watches`, despite `docs/misc/xenstore.txt:288`.
  - `@releaseDomain` permissions: default `n0, r32757` (`core.c:2331-2348`); guest cannot change it, dom0 can restrict it with `XS_SET_PERMS`.
  - C `xenstored` vs `oxenstored`: Qubes sets `%define build_ocaml 0` (`qubes-vmm-xen/xen.spec.in`), so C `xenstored` is always used.

- **Ratings**:
  - `defect: medium` — contradicts `docs/misc/xenstore.txt:280-282`, diverges from `oxenstored`, and breaks the security premise of commit `258263a4fb` by exposing exact `<domid>` values of unrelated domains (metadata/timing disclosure only).
  - `trigger under Qubes defaults: high` — trivially reachable by any unprivileged qube on default R4.4 `r44` with zero special preconditions (not present on shipped R4.3).

---

## LEAD X44-0256-03 | tools/xenstored/transaction.c:406 | finalize_transaction() bumps own->generation without pruning stale domain permissions (and passes unsanitized i->perms to fire_watches()), enabling domid-reuse ACL resurrection and keep_orphans corrupt()

- **Path from attacker to the line**:
  1. A domain `A` with write permission on a node `N` whose ACL (`perms[1..]`) also references another domain `B` (or dom0 running a transaction touching `N`) opens a transaction (`XS_TRANSACTION_START` -> `transaction.c:do_transaction_start:471`), reads and modifies `N` (`core.c:do_write` / `do_mkdir` -> `core.c:write_node:870` -> `transaction.c:access_node:226`), storing a transaction-local copy `i->trans_name` with `perms[1..]` containing `B` and saving original `i->perms` at `transaction.c:262-271`.
  2. While the transaction remains open, domain `B` is destroyed (`domain.c:destroy_domain:666` -> `domain.c:domain_tree_remove:620` -> `domain.c:domain_tree_remove_sub:568-615`). `domain_tree_remove_sub()` removes `B` from `N->perms[1..]` (and under `-K`/`keep_orphans` reassigns `perms[0].id = priv_domid`) and writes `N` via `write_node_raw()` at `domain.c:609` **without incrementing `N->hdr.generation`**, and never visits transaction-local keys `i->trans_name`.
  3. Domain `A` commits the transaction (`XS_TRANSACTION_END "T"` -> `transaction.c:do_transaction_end:518` -> `transaction.c:finalize_transaction:358-432`).

- **What the attacker controls and what goes wrong**:
  `A` controls when the transaction starts, which writable node `N` it modifies, and when it commits (`XS_TRANSACTION_END "T"`). In `tools/xenstored/transaction.c:366-425`:
  ```c
  if (i->check_gen) {
      hdr = db_fetch(i->node, &size);
      gen = hdr ? hdr->generation : NO_GENERATION;
      if (i->generation != gen)
          return EAGAIN;
  }
  ...
  talloc_increase_ref_count(hdr);
  db_delete(conn, i->trans_name, NULL);

  own = (struct node_hdr *)hdr;
  own->generation = ++generation;
  mode = (i->generation == NO_GENERATION) ? NODE_CREATE : NODE_MODIFY;
  *is_corrupt |= db_write(conn, i->node, own, size, NULL, mode, true);
  ...
  if (i->fire_watch)
      fire_watches(conn, trans, i->node, NULL, i->watch_match,
                   i->perms.p ? &i->perms : NULL);
  ```
  Because `domain_tree_remove_sub()` did not bump `N`'s generation, loop 1 sees `i->generation == gen` and allows commit. Unlike `write_node_raw()` (`core.c:824`), `finalize_transaction()` calls `db_write()` directly after setting `own->generation = ++generation` without calling `domain_adjust_node_perms()` against `own`'s pre-commit generation.
  - **`shown` (stale ACL resurrection on domid reuse)**: If a new domain `B'` reuses domid `B` before `finalize_transaction()` (so `B'->generation < own->generation` after line 406), or immediately after `finalize_transaction()` before any other write increments `generation` (`domain.c:882` sets `B'->generation = generation` without incrementing, and `domain.c:1763` `chk_domain_generation()` checks `d->generation <= gen`), `own` is committed with `B` still active in `perms[1..]` and `own->generation >= B'->generation`, bypassing XSA-322's `chk_domain_generation()` check and granting `B'` read/write access to `N`.
  - **`shown` (unsanitized `i->perms` for watch notification)**: Even if `own`'s permissions were sanitized before line 406, `transaction.c:424-425` passes the transaction-start snapshot `i->perms` (never re-checked against `i->generation`) to `fire_watches()` -> `watch_permitted()`, allowing a domain `B'` reusing domid `B` to receive watch notifications based on dead domain `B`'s old permissions.
  - **`shown` (dead owner under non-default `-K` / `keep_orphans`)**: If `xenstored` runs with `-K` (`keep_orphans = true`), `domain_tree_remove_sub()` (`domain.c:588-596`) reassigns `N->perms[0].id = priv_domid` without bumping `generation`. Committing a transaction that holds `own` with dead owner `B` in `perms[0].id` passes `new_domid = B` to `db_write()` (`core.c:612, 621`) -> `domain_memory_add()` -> `domain_acc_add()` (`domain.c:1886-1889`), which calls `corrupt(conn, "Missing domain %u")` and returns error at `core.c:628` without freeing `own` (memory leak under `nodes` hashtable context) and sets `*is_corrupt = true`.

- **Preconditions under Qubes defaults**:
  - **Domid reuse**: Qubes OS ships Patch `1011` (`qubes-vmm-xen` `0001`/domid sequential allocation avoiding reuse until 15-bit wraparound at 32,751 domains); domid reuse therefore requires >32,751 domain creations without reboot.
  - **Shared write permission**: To cross a security boundary (privilege escalation rather than `A` granting access to its own node), `N` must be owned by a third domain `C` (or dom0) while granting write access to attacker `A` (or dom0 itself must hold the transaction across `B`'s destruction and `B'`'s creation) and also listing `B` in `perms[1..]`. Whether any default Qubes xenstore path has write access for an unprivileged guest plus a third domain's ACL was not fully enumerated (`unknown`).
  - **`keep_orphans` (`-K`)**: default is `false` (`core.c:63`, `sysconfig.xencommons.in` has empty `XENSTORED_ARGS=`).

- **Decisive observation for a lab test**:
  Create node `N` owned by `dom0` with perms `n0, b<A>, r<B>`. Start transaction `T` from `A` and write `N`. Destroy `B` (observing `domain_tree_remove_sub` removes `r<B>` from main DB `N` without changing `N`'s generation). Create a new domain `B'` with the same domid `B`, then commit `T` from `A`. Observe `XS_GET_PERMS` on `N` still containing `r<B>` without `XS_PERM_IGNORE` and `B'` successfully reading `N` (and receiving watch events on `N`). Under `-K`, observe `corrupt()` firing `"Missing domain <B>"` and `"transaction inconsistency"` on commit.

- **Duplicate search**:
  - `git log -L 400,412:tools/xenstored/transaction.c` on `aws:/srv/qubes-lab/repos/xen`: unchanged since `45ce0cb38f` (Aug 2023); **unfixed** in newest upstream (`dev-qubes`).
  - `xsa-history.tsv`: `XSA-322` (`496306324d8d`) introduced `generation` / `chk_domain_generation` to prevent domid-reuse ACL inheritance, but missed `finalize_transaction()`'s generation bump.
  - Tracker grep (`/srv/qubes-lab/tracker`): **partial duplicate** of `patches/verified/ecosystem-xenstored-20261211/06-xen-staging-xenstored-0004-prune-stale-domain-permissions.patch` (RFC posted to `xen-devel` 11 Dec 2026, unmerged upstream). Note that patch `06` sanitizes `own` before line 406 but does not sanitize `i->perms` at line 425 or handle `-K` dead-owner commits.

- **Comparison with `r43`**:
  `r43` (`tools/xenstored/transaction.c:356-430`) has the **exact same code** at lines 400-425 and is equally affected.

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/transaction.c:finalize_transaction`: checked `destroy_transaction`, `do_transaction_end`, `access_node`, `core.c:destroy_node`.
  - `xenidx.py query --tree r44 "node permissions for destroyed domain or generation count updated without checking permissions"`: checked `domain.c:domain_adjust_node_perms`, `domain.c:chk_domain_generation`, `domain.c:domain_alloc_permrefs`, `domain.c:domain_tree_remove_sub`, `core.c:do_set_perms`. Confirmed `domain_tree_remove_sub()` (`domain.c:609`, outside this chunk) directly causes the missed conflict by calling `write_node_raw()` without updating `node->hdr.generation`.

- **Optional features / modes / parameters**:
  - `keep_orphans` (`-K`): default `false` (`core.c:63`; `XENSTORED_ARGS=` empty in `sysconfig.xencommons.in`); guest cannot change it.
  - Domid reuse: suppressed until 32,751 domains by Qubes `qubes-vmm-xen` sequential domid patch; guest cannot directly force domid reuse.

- **Ratings**:
  - `defect: medium` — incomplete XSA-322 permission revocation in `finalize_transaction()`, violating the core invariant that `own->generation` cannot advance past a dead domain's destruction without pruning stale ACL entries.
  - `trigger under Qubes defaults: low` — requires domid wraparound (>32,751 domains under Qubes' non-reuse patch) plus a node owned by a victim with write access for attacker `A` and an ACL for `B` (or `-K`, which is off by default).

---

## LEAD X44-0256-04 | tools/xenstored/transaction.c:255 | access_node() allocates struct accessed_node and trans_name for negative reads without charging ACC_MEM, bypassing the 2.5 MiB per-domain memory quota by ~22-24 MiB

- **Path from attacker to the line**:
  1. Any unprivileged qube opens up to `ACC_TRANS` (10) concurrent transactions via `XS_TRANSACTION_START` (`transaction.c:do_transaction_start:471`).
  2. Inside each transaction, the guest sends up to `ACC_TRANSNODES` (1024) `XS_READ` requests for distinct non-existent paths of maximum length (`ACC_PATHLEN = XENSTORE_REL_PATH_MAX = 2048` bytes) -> `core.c:do_read` -> `core.c:get_node_const` -> `core.c:read_node_const` -> `core.c:read_node_alloc:710-712` (`*hdr == NULL`, sets `node->hdr.generation = NO_GENERATION`) -> `transaction.c:access_node:226`.

- **What the attacker controls and what goes wrong**:
  The guest controls the number of open transactions (up to 10), the number of distinct non-existent paths read per transaction (up to 1024), and each path's length (up to 2048 relative bytes plus `/local/domain/<domid>/`). In `tools/xenstored/transaction.c:251-298`:
  ```c
  if (domain_max_chk(conn, ACC_TRANSNODES, trans->nodes + 1)) {
      ret = ENOSPC;
      goto err;
  }
  i = talloc_zero(trans, struct accessed_node);
  if (!i)
      goto nomem;
  i->trans_name = transaction_get_node_name(i, trans, node->name);
  if (!i->trans_name)
      goto nomem;
  ...
  if (type == NODE_ACCESS_READ) {
      i->generation = node->hdr.generation;
      i->check_gen = true;
      if (node->hdr.generation != NO_GENERATION) {
          ret = write_node_raw(conn, i->trans_name, node,
                               NODE_CREATE, true);
          ...
  ```
  - **`shown`**: When `node->hdr.generation == NO_GENERATION`, `write_node_raw()` is skipped, so `domain_memory_add()` is never called. Neither `struct accessed_node` nor `i->trans_name` (~2075 bytes + talloc chunk headers) is charged to `ACC_MEM`.
  - **`shown`**: Across 10 concurrent transactions x 1024 negative reads of max-length paths, a single unprivileged guest pins ~22-24 MiB of dom0 `xenstored` heap (nearly 10x the 2.5 MiB hard `ACC_MEM` quota in `domain.c:100`) while its accounted `ACC_MEM` remains 0 bytes.
  - **`inferred`**: While bounded per domain by `ACC_TRANS * ACC_TRANSNODES * ACC_PATHLEN`, multiple compromised qubes can amplify dom0 `xenstored` RSS significantly above their intended 2.5 MiB hard cap without triggering `ACC_MEM` throttling.

- **Preconditions under Qubes defaults**:
  - Guest type: any unprivileged qube (PVH, HVM, stubdom, or driver domain).
  - Host config: default quotas (`ACC_TRANS = 10`, `ACC_TRANSNODES = 1024`, `ACC_PATHLEN = 2048`, `ACC_MEM = 2.5 MiB` hard / `2.0 MiB` soft in `domain.c:95-110`); XSM off.

- **Decisive observation for a lab test**:
  From one unprivileged qube, open 10 transactions and issue 1024 `XS_READ` calls for unique ~2048-byte non-existent relative paths in each transaction; compare `xenstored` process RSS (increases by ~22-24 MiB) against `xenstore-control quota-get <domid>` `memory` counter (remains unchanged near baseline, well below 2.5 MiB).

- **Duplicate search**:
  - `git log -L 251,298:tools/xenstored/transaction.c` on `aws:/srv/qubes-lab/repos/xen`: unchanged; **unfixed** in newest upstream (`dev-qubes`).
  - `xsa-history.tsv`: `XSA-326` (`1da16d5990b5`) added quota controls, leaving `accessed_node` metadata unaccounted.
  - Tracker grep (`/srv/qubes-lab/tracker`): **duplicate** of `patches/verified/ecosystem-xenstored-20261211/04-xen-staging-xenstored-0002-account-transaction-accessed-node.patch` and `09-qubes-vmm-xen-4.19.6-7-xenstored-watch-event-and-ta-accounting-v2.diff` (RFC posted to `xen-devel` 11 Dec 2026).

- **Comparison with `r43`**:
  `r43` (`tools/xenstored/transaction.c:251-298`) has the **exact same code** and is equally affected.

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/transaction.c:access_node`: checked `find_accessed_node`, `core.c:write_node`, `core.c:read_node_alloc`, `core.c:db_write`.
  - `xenidx.py query --tree r44 "allocate per-transaction node tracking structure without memory quota accounting"`: checked `ta_node_created`, `core.c:read_node_alloc`. By contrast, `watch.c:add_watch:213` explicitly charges `strlen(path) + strlen(token)` to `ACC_MEM`.

- **Optional features / modes / parameters**:
  - Quotas `ACC_TRANS`, `ACC_TRANSNODES`, `ACC_PATHLEN`, `ACC_MEM`: compile-time defaults in `tools/xenstored/domain.c:95-110` (not overridden in Qubes `sysconfig.xencommons.in`); guest cannot change quotas.

- **Ratings**:
  - `defect: medium` — clear quota-accounting omission allowing ~10x bypass of `ACC_MEM` hard limit, though still bounded per domain by `ACC_TRANS * ACC_TRANSNODES * ACC_PATHLEN`.
  - `trigger under Qubes defaults: high` — reachable by any unprivileged qube on both R4.3 and R4.4 with default settings.

---

## LEAD X44-0256-05 | tools/xenstored/watch.c:242 | do_watch() parses guest depth via atoi() with no numeric validation or UINT16_MAX upper bound (UB on overflow, non-numeric input accepted as 0, depth>=0xffff truncated across live update)

- **Path from attacker to the line**:
  1. Any unprivileged qube sends a 3-argument `XS_WATCH` request (`path`, `token`, `depth_str`) over its xenbus ring -> `core.c:process_message:2102` -> `watch.c:do_watch:231-246`.

- **What the attacker controls and what goes wrong**:
  The guest controls the arbitrary NUL-terminated string `vec[2]` (`depth_str`). In `tools/xenstored/watch.c:239-246`:
  ```c
  n_pars = get_strings(in, vec, ARRAY_SIZE(vec));
  if (n_pars == 3 &&
      feature_available(conn, XENSTORE_SERVER_FEATURE_WATCHDEPTH)) {
      depth = atoi(vec[2]);
      if (depth < 0)
          return EINVAL;
  } else if (n_pars != 2)
      return EINVAL;
  ```
  - **`shown` (undefined behavior and missing numeric validation)**: `atoi()` performs no error checking. Non-numeric or trailing-garbage strings (e.g. `""`, `"abc"`, `"1xyz"`) silently parse as `0` or `1` instead of returning `EINVAL` (violating `docs/misc/xenstore.txt:266`, which specifies a decimal value >= 0). Values overflowing `int` (e.g. `"99999999999"`) invoke C undefined behavior in `atoi()` (in glibc, `(int)strtol(...)` truncates `LONG_MAX` to `-1` or wraps 33-bit numbers like `"4294967297"` to `1`).
  - **`shown` (missing upper bound against `UINT16_MAX`)**: `do_watch()` accepts any non-negative `int` up to `INT_MAX` (`2147483647`). However, `struct xs_state_watch_ext` stores `uint16_t depth` (`xenstore_state.h:110`), and `docs/designs/xenstore-migration.md:344` reserves `0xffff` (`65535`) for unlimited depth. At `watch.c:342` (`swe.depth = watch->depth`), a guest-supplied `depth = 65536` silently truncates to `0` across live update (and `depth = 65535` collides with the unlimited sentinel).
  - **`shown` (unrestricted depth on `<wspecial>` paths)**: `docs/misc/xenstore.txt:284-285` states that for `<wspecial>` paths only `depth == 1` is supported (`"Other <depth> values are not supported"`), yet `do_watch()` accepts any `depth >= 0` on `@...` paths.

- **Preconditions under Qubes defaults**:
  - Guest type: any unprivileged qube (PVH, HVM, stubdom, or driver domain); `XENSTORE_SERVER_FEATURE_WATCHDEPTH` is enabled by default (`domain.c:47, 884`).
  - Host config: default R4.4 (`4.22.0-1`); live-update truncation consequence requires dom0 live update (unused by Qubes defaults). XSM is off.

- **Decisive observation for a lab test**:
  Send `XS_WATCH` with 3 arguments `("/local/domain/<id>/test", "tok1", "abc")` and `("/local/domain/<id>/test", "tok2", "65536")` from an unprivileged domain on R4.4 `xenstored`; observe `XS_WATCH` returning `OK` (instead of `EINVAL`), with `"abc"` behaving as `depth=0` and `"65536"` truncating to `swe.depth == 0` when dumped by `dump_state_watches()` (and under UBSan/strict `atoi` overflow checks, `"99999999999"` exhibiting overflow conversion).

- **Duplicate search**:
  - `git log -L 239,247:tools/xenstored/watch.c` on `aws:/srv/qubes-lab/repos/xen`: introduced in `7d96cab92515` (21 Apr 2026); **unfixed** in newest upstream (`dev-qubes`).
  - `xsa-history.tsv`: no XSA covers `do_watch`'s `atoi()` parsing.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not previously reported** (`0` hits for `atoi(vec[2])` or `do_watch` `atoi` in `advisories/` and `patches/`; patch `08` saturated `swe.depth` in `dump_state_watches` but did not fix `atoi()` or input validation in `do_watch`).

- **Comparison with `r43`**:
  `r43` (`tools/xenstored/watch.c:203-241`) only accepts 2 arguments in `do_watch()` and has no `atoi()` call; `r43` is unaffected.

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/watch.c:do_watch` and `xenidx.py query --tree r44 "parse decimal integer argument from xenstore message using atoi without bounds check"`, plus `grep atoi(` across `tools/xenstored/`:
    - `tools/xenstored/core.c:1351` (`send_directory_part`, outside this chunk): also uses `off = atoi(...)` on guest-supplied `XS_DIRECTORY_PART` offset (bounded afterward against `node->hdr.childlen`, negative wraps to large `unsigned int`, returns empty).
    - `tools/xenstored/domain.c:810` (`parse_domid`) and `tools/xenstored/core.c:2610` (`get_optval_uint`): properly use `strtoul(..., &end, 10)` with end-pointer and range checks.
    - `control.c:138,160`, `domain.c:1176,1409,1536,1546`, `lu.c:509,512`: dom0-only (`XS_FLAG_PRIV`).

- **Optional features / modes / parameters**:
  - `XENSTORE_SERVER_FEATURE_WATCHDEPTH`: default **on** (`domain.c:47, 884`); guest cannot enable if cleared by dom0.

- **Ratings**:
  - `defect: low` — real input-validation bug and C UB (`atoi` overflow) plus missing upper bound against `uint16_t` migration depth, but on glibc x86_64 it does not directly cause memory corruption or cross-domain escalation (only misparsed depth for the caller's own watch and `uint16_t` truncation across live update).
  - `trigger under Qubes defaults: high` — directly reachable by any unprivileged qube on default R4.4 `r44` (unaffected on shipped R4.3).

---

## LEAD X44-0256-06 | tools/xenstored/watch.c:50 | is_child() assumes strlen(parent)==1 implies parent is "/", so a watch on 1-char "@" bypasses the '/' component boundary check and matches "@releaseDomain/<domid>"

- **Path from attacker to the line**:
  1. Any unprivileged qube sends `XS_WATCH("@", "tok", "2")` over its xenbus ring -> `core.c:process_message:2102` -> `watch.c:do_watch:231` -> `watch.c:check_watch_path:194` -> `core.c:canonicalize(conn, ctx, "@", true)` (accepts `"@"` because `valid_chars("@")` is true, `allow_special` is true, and `strends("@", "/")` is false) -> `watch.c:add_watch:199` stores `watch->node = "@"`, `watch->depth = 2`.
  2. When any domain `D` shuts down or is destroyed, `domain.c:fire_special_watches:657` calls `watch.c:fire_watches(NULL, ctx, "@releaseDomain/<D>", node, MATCH_DEPTH, NULL)` -> `watch.c:fire_watches:167` -> `watch.c:is_child("@releaseDomain/<D>", "@", 2)`.

- **What the attacker controls and what goes wrong**:
  The guest controls `watch->node = "@"` (length 1) and `watch->depth = 2`. In `tools/xenstored/watch.c:48-71`:
  ```c
  static bool is_child(const char *child, const char *parent, int depth)
  {
      unsigned int len = strlen(parent);	/* len == 1 if parent is "/". */
      unsigned int sub_levels = (len == 1) ? 1 : 0;

      if (strncmp(child, parent, len) != 0)
          return false;

      if (child[len] != '/' && child[len] != '\0' && len > 1)
          return false;
  ```
  - **`shown`**: Line 50-56 assumes that `len == 1` only occurs when `parent` is `"/"`, skipping the path component delimiter check (`child[len] != '/' && child[len] != '\0'`) whenever `len == 1`. Because `check_watch_path` / `canonicalize(..., true)` accepts the 1-character special string `"@"`, `is_child("@releaseDomain/<D>", "@", 2)` matches `strncmp(..., "@", 1) == 0`, skips line 56 (`len > 1` is false), starts with `sub_levels = 1`, counts the single `'/'` to reach `sub_levels = 2 <= depth`, and returns `true`. Thus a watch on `"@"` acts as a prefix wildcard matching `"@releaseDomain/<D>"` (and for dom0, `"@introduceDomain/<D>"` too).
  - **`shown` (permission boundary remains enforced)**: `watch_permitted()` (`watch.c:148`) still runs before `is_child()`, so an unprivileged guest cannot bypass `@introduceDomain`'s `n0` permissions via `"@"`; for `@releaseDomain/<D>`, it gives no more information than `XS_WATCH("@releaseDomain", tok, "1")` (`LEAD X44-0256-02`).

- **Preconditions under Qubes defaults**:
  - Guest type: any unprivileged qube on R4.4 with default `XENSTORE_SERVER_FEATURE_WATCHDEPTH` enabled (`domain.c:47, 884`). XSM is off.

- **Decisive observation for a lab test**:
  From an unprivileged domain on R4.4 `xenstored`, register `XS_WATCH("@", "tok", "2")` and shut down another domain `D`; observe `XS_WATCH` returning `OK` and the watcher receiving `"@releaseDomain/<D>\0tok\0"` even though `"@"` is not a parent path of `"@releaseDomain/<D>"`.

- **Duplicate search**:
  - `git log -L 48,71:tools/xenstored/watch.c` on `aws:/srv/qubes-lab/repos/xen`: introduced in `db98de120cb8` (21 Apr 2026) when replacing `streq(parent, "/")` with `len == 1`; **unfixed** in newest upstream (`dev-qubes`).
  - `xsa-history.tsv`: no XSA covers `is_child()`'s `len == 1` assumption.
  - Tracker grep (`/srv/qubes-lab/tracker`): **not previously reported** (`0` hits for `is_child` `"@"` in `advisories/` or `patches/`).

- **Comparison with `r43`**:
  `r43` (`tools/xenstored/watch.c:47-62`) explicitly checked `if (streq(parent, "/")) return true;` and then `return child[len] == '/' || child[len] == '\0';`, so `r43` did **not** have this bug.

- **Variants checked**:
  - `xenidx.py similar r44:tools/xenstored/watch.c:is_child`: checked `core.c:child_name` (`strcmp(s1, "/")`), `watch.c:check_watch_path`, `core.c:get_parent` (`strrchr(node + 1, '/')` — returns `"/"` for `"@"` too, which is `n0`), `core.c:delete_child`, `core.c:rm_from_parent`. None of the other helpers assume `strlen == 1` implies `"/"`.

- **Optional features / modes / parameters**:
  - `XENSTORE_SERVER_FEATURE_WATCHDEPTH`: default **on** (`domain.c:47, 884`).

- **Ratings**:
  - `defect: low` — clear logic regression from `r43` violating `is_child()`'s own invariant (`len == 1` does not imply `"/"`), but `watch_permitted()` prevents any permission bypass beyond `LEAD X44-0256-02`.
  - `trigger under Qubes defaults: high` — directly reachable by any unprivileged qube on default R4.4 `r44` (not present in shipped R4.3).
