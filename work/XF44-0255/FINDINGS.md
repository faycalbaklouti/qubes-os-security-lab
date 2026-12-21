# Findings: X44-0255 (`tools/xenstored/talloc.c:1-1323`, tree `r44`)

## LEAD X44-0255-01 | tools/xenstored/talloc.c:351 | talloc_unlink() ignores tc->null_refs on primary-parent unlink, consuming refcount pins and causing UAF/double-free on parent teardown

### Path to the defect

1. Setup of a stubdomain-to-target connection reference (standard for every HVM qube on Qubes OS):
   - `tools/xenstored/core.c:2248,2264` (`new_connection`): allocates `c_guest` and `c_stub` as children of `talloc_autofree_context()` and appends them to `&connections` (`[..., conn_dom0, c_guest, c_stub]`).
   - `tools/xenstored/domain.c:1236-1237` (`do_set_target`, privileged `XS_SET_TARGET` sent by dom0 `libxl`): calls `talloc_reference(c_stub, c_guest)` (`tools/xenstored/talloc.c:261-279`) and sets `c_stub->target = c_guest`.
2. Target HVM guest `G` exits while stubdomain `S` is still alive:
   - `tools/xenstored/core.c:2844` (`handle_event`) -> `tools/xenstored/domain.c:724` (`do_check_domain`): calls `talloc_unlink(talloc_autofree_context(), c_guest)`.
   - `tools/xenstored/talloc.c:355-366` (`talloc_unlink`): because `c_guest->refs` holds `c_stub`'s handle, `talloc_unlink()` removes that handle and calls `talloc_steal(c_stub, c_guest)`. `c_guest` is now a direct talloc child of `c_stub` with `c_guest->refs == NULL`, while remaining linked in `&connections`.
3. Stubdomain `S` is released via `XS_RELEASE(S)` during `core.c:main()`'s connection loop while `c_guest` is the `next` entry after the privileged connection:
   - `tools/xenstored/core.c:2862-2865` (`main`): sets `next = c_guest` and pins it with `talloc_increase_ref_count(c_guest)` (`tools/xenstored/talloc.c:227-234`), setting `c_guest->null_refs = 1`.
   - `tools/xenstored/core.c:2868` (`handle_input`) -> `tools/xenstored/domain.c:1275` (`do_release`): calls `talloc_free(c_stub)` (`tools/xenstored/talloc.c:542`).
   - `tools/xenstored/talloc.c:576` (`talloc_free`) invokes destructor `destroy_conn(c_stub)` (`tools/xenstored/core.c:428-429`), which calls `talloc_unlink(c_stub, c_guest)`.
   - `tools/xenstored/talloc.c:351-353` (`talloc_unlink`): sees `tc_p->refs == NULL` (ignoring `tc_p->null_refs == 1`) and calls `talloc_free(c_guest)` (`talloc.c:352`), which decrements `c_guest->null_refs` to `0` (`talloc.c:553-556`) and returns `-1` without detaching `c_guest` from `c_stub`.
   - `tools/xenstored/talloc.c:585` (`talloc_free`) -> `tools/xenstored/talloc.c:524` (`talloc_free_children`): visits the still-attached child `c_guest` (now with `null_refs == 0`) and calls `talloc_free(c_guest)` a second time, running `destroy_conn(c_guest)` and `free(tc)` (`talloc.c:599`).
   - `tools/xenstored/core.c:2859-2870` (`main`): advances `conn = next` (now pointing to freed `c_guest`), reads `conn->list.next` (`core.c:2862`) and `conn->is_ignored` (`core.c:437`), and calls `talloc_free(conn)` (`core.c:2869`).

### What goes wrong (quoted code)

`talloc_increase_ref_count()` (`tools/xenstored/talloc.c:227-234`, documented in `tools/xenstored/talloc_guide.txt:189-191` as equivalent to `talloc_reference(NULL, ptr)`) records a reference from `null_context` in `tc->null_refs` rather than allocating a `struct talloc_reference_handle` on `tc->refs`. However, `talloc_unlink()` (`tools/xenstored/talloc.c:349-369`) only checks `tc_p->refs == NULL` and ignores `tc_p->null_refs`:

```c
/* tools/xenstored/talloc.c:349-369 */
	tc_p = talloc_chunk_from_ptr(ptr);

	if (tc_p->refs == NULL) {
		return talloc_free(ptr);
	}

	new_p = talloc_parent_chunk(tc_p->refs);
	if (new_p) {
		new_parent = TC_PTR_FROM_CHUNK(new_p);
	} else {
		new_parent = NULL;
	}

	if (talloc_unreference(new_parent, ptr) != 0) {
		return -1;
	}

	talloc_steal(new_parent, ptr);

	return 0;
```

```c
/* tools/xenstored/talloc.c:553-556 and 585 (talloc_free) */
	if (tc->null_refs) {
		tc->null_refs--;
		goto err;
	}
...
	talloc_free_children(ptr);
```

```c
/* tools/xenstored/talloc.c:524-530 (talloc_free_children) */
		if (talloc_free(child) == -1) {
			if (new_parent == null_context) {
				struct talloc_chunk *p = talloc_parent_chunk(ptr);
				if (p) new_parent = TC_PTR_FROM_CHUNK(p);
			}
			talloc_steal(new_parent, child);
		}
```

When `talloc_unlink(context, ptr)` is called to unlink the primary parent `context` (`context != null_context`), and `tc_p->refs == NULL` while `tc_p->null_refs > 0`:
- `shown`: `talloc_unlink()` enters `if (tc_p->refs == NULL)` (`talloc.c:351`) and calls `talloc_free(ptr)` (`talloc.c:352`), which decrements `tc->null_refs` (`talloc.c:553-555`) and returns `-1`. `ptr` is neither detached from `context` nor stolen to `null_context`, and an unrelated caller's `null_refs` pin is consumed.
- `shown`: When `talloc_unlink(c_stub, c_guest)` runs inside `destroy_conn(c_stub)` (`core.c:429`) during `talloc_free(c_stub)` while `c_guest->null_refs == 1`, `talloc_free_children(c_stub)` (`talloc.c:585` -> `524`) immediately calls `talloc_free(c_guest)` a second time on the still-attached child whose `null_refs` is now `0`, freeing `c_guest` (`talloc.c:599`) while `core.c:main()` still holds `next == c_guest`.
- `shown`: The next iteration of `core.c:main()` (`core.c:2859-2870`) dereferences freed `c_guest` (`conn->list.next`, `conn->is_ignored`) and calls `talloc_free(conn)` on the freed pointer, causing a heap use-after-free read and a double-free / `TALLOC_ABORT` (`talloc.c:119`) crash of root `xenstored` in dom0.
- `inferred`: If freed `c_guest` memory is reclaimed by another allocation before the next `main()` iteration runs, `conn->list.next` traversal and `talloc_free(conn)` operate on attacker-influenced heap contents rather than aborting immediately on `TALLOC_FLAG_FREE`.

A secondary defect in the same function (`talloc.c:362`, `shown`): if `tc_p->refs != NULL` has a handle whose parent is `null_context` while `tc_p->null_refs > 0`, `talloc_unreference(new_parent, ptr)` hits `if ((context == null_context) && tc->null_refs)` (`talloc.c:295-298`) and decrements `null_refs` instead of removing the `tc_p->refs` handle, leaving a duplicate reference handle after `talloc_steal(null_context, ptr)`. (Not reached in `xenstored` because `talloc_reference()` is never called with `context == NULL`.)

An untrusted HVM guest `G` can cause step 2 (its own shutdown/crash while its stubdom `S` is still alive), which steals `c_guest` under `c_stub`. However, step 3 requires `talloc_free(c_stub)` to run inside `core.c:main()`'s `connections` loop while `next == c_guest`; `do_release()` (`XS_RELEASE`) is restricted to privileged dom0 (`XS_FLAG_PRIV` at `core.c:2027`), and `check_domains()` runs outside the `connections` loop (`core.c:2844`) when `null_refs == 0`.

### Preconditions under Qubes defaults

- Domain type: HVM qube `G` with PV64 Linux stubdomain `S` (default for `sys-net`, `sys-usb`, and HVM qubes on Qubes OS).
- Daemon: C `xenstored` (default on Qubes OS; OCaml `oxenstored` is disabled).
- XSM: disabled under Qubes defaults; `xenstored` enforces privilege via `XS_FLAG_PRIV` (`core.c:2027`).
- Trigger precondition not met by an unprivileged domain alone: in unmodified `r44`, a privileged dom0 connection positioned immediately before `c_guest` in `&connections` must send `XS_RELEASE(S)` after `G` dies (so `c_guest` is already stolen under `c_stub`) and before `S` dies via `check_domains()`. Under stock `libxl`, `xs_release_domain()` is only called at `tools/libs/light/libxl_create.c:2386` during HVM `SHUTDOWN_soft_reset` for the HVM domain `G`, not for its PV64 stubdomain `S`.
- Could not establish: whether any Qubes dom0 management daemon or custom toolstack script invokes `XS_RELEASE` directly on a stubdomain (`xs_release_domain(xsh, stubdom_id)`).

### Decisive observation for a lab test

Run an ASan-instrumented build of unmodified `r44` `tools/xenstored/xenstored` with `conn_dom0`, an HVM guest connection `c_guest`, and its stubdomain connection `c_stub` in `&connections` in the order `[conn_dom0, c_guest, c_stub]` with `XS_SET_TARGET(S, G)` active. Trigger `do_check_domain(G)` (so `c_guest` is stolen under `c_stub`), then have `conn_dom0` send `XS_RELEASE(S)` processed inside `core.c:main()`'s `connections` loop. The decisive observation is:
- Before fix: `talloc_unlink(c_stub, c_guest)` inside `destroy_conn(c_stub)` decrements `c_guest->null_refs` from 1 to 0 without detaching `c_guest`, `talloc_free_children(c_stub)` frees `c_guest` at `talloc.c:599`, and the next `main()` iteration reports an ASan `heap-use-after-free` READ on `c_guest` followed by double-free / `TALLOC_ABORT`.
- After fix (handling `tc_p->null_refs > 0` in `talloc_unlink()` by decrementing `tc_p->null_refs` and calling `talloc_steal(null_context, ptr)` and returning `0`): `c_guest` is detached from `c_stub` onto `null_context`, stays alive through `talloc_free_children(c_stub)`, and is freed cleanly by `main()`'s `talloc_free(conn)` with zero sanitizer errors.

### Duplicate search

- Newest upstream tree (`/srv/qubes-lab/repos/xen` on `aws`, QubesOS/xen `dev-qubes`): `git log -L 349,369:tools/xenstored/talloc.c` shows lines 349-369 have not been modified since commit `1bac3b49cdd4` (2006-03-23, Samba 3 talloc import; file moved in `5c293058b1`). `diff -u` confirms `tools/xenstored/talloc.c` is byte-for-byte identical to `r44`. Not fixed upstream.
- `xsa-history.tsv`: line 40 shows zero XSAs (`-`) for `tools/xenstored/talloc.c`.
- Public tracker (`/srv/qubes-lab/tracker` on `aws`): `grep -rn "xenstored/talloc.c"` found `verification/verified-patches/xen-qemu/adversarial-review-round1.md:43,70-73`, which previously observed this exact `talloc_unlink()` / `null_refs` / `talloc_free_children()` ASan heap-use-after-free when reviewing a proposed `domain.c` patch (`11327-xen-419-xenstored-domain-uaf.patch`, Blocker 1). However, `tools/xenstored/talloc.c` itself was not filed as an advisory or patched upstream; advisory `26-HIGH-UPSTREAM-xen-c-xenstored-heap-uaf.md` covers only the two `domain.c` bugs (`domain_conn_reset` and `do_release`).

### Comparison with `r43`

`diff -u /srv/lanes/xenwave/trees/r43/tools/xenstored/talloc.c /srv/lanes/xenwave/trees/r44/tools/xenstored/talloc.c` shows zero differences; `r43` has the exact same code.

### Variants checked (`xenidx.py`)

Ran `xenidx.py similar r44:tools/xenstored/talloc.c:talloc_unlink -k 15` and `xenidx.py query --tree r44 "unlink parent reference count talloc_free null_refs" -k 15`:

- `tools/xenstored/talloc.c:talloc_unreference` (286-316, similar #2 / query #1): honors `tc->null_refs` at line 295 when `context == null_context`, which interacts with `talloc_unlink:362` if a chunk has both `null_refs > 0` and a `refs` handle under `null_context` (noted above; unreachable in `xenstored`).
- `tools/xenstored/talloc.c:talloc_free` (542-607, similar #3 / query #3): checks `tc->null_refs` at line 553 before `tc->refs` at line 558; behaves per talloc spec on its own, though it is the callee that triggers the bug when `talloc_unlink` delegates to it at line 352.
- `tools/xenstored/talloc.c:talloc_steal` (684-734, similar #4 / query #11): returns without unlinking on `tc == new_tc` (line 715), relevant only if a caller creates a self-reference via `talloc_reference(X, X)` (privileged `XS_SET_TARGET(X, X)` in `domain.c`).
- `tools/xenstored/talloc.c:talloc_reference_destructor` (239-250, similar #5 / query #4): operates only on `tc2->refs` handles; no `null_refs` bug.
- `tools/xenstored/talloc.c:talloc_free_children` (502-532, similar #6 / query #6): if a child has BOTH `tc->child->refs != NULL` AND `tc->child->null_refs > 0`, `talloc_free(child)` decrements `null_refs` while leaving `refs` intact, and line 529 steals `child` to `refs`'s parent (resulting in both primary parent and secondary ref from the same context). Not reachable in `xenstored` because `autofree_context` is only freed at `atexit` when `null_refs == 0`, and `c_guest` stolen under `c_stub` already has `refs == NULL`.
- `tools/xenstored/talloc.c:_talloc_realloc` (613-677, similar #10): variant of the same missing-`null_refs` check — line 636 rejects `if (tc->refs)` to prevent relocating a referenced chunk, but omits `tc->null_refs`. Checked all callers: `xenstored` never calls `talloc_realloc` on `struct connection` or `struct node_hdr` (the only objects passed to `talloc_increase_ref_count`), so unreachable in `xenstored`.
- `tools/xenstored/talloc.c:talloc_reference_count` (796-806, similar #14): variant — counts only `tc->refs` and ignores `tc->null_refs`; diagnostic output in `talloc_report_depth` only (dom0 `memreport`).
- `tools/xenstored/talloc.c:talloc_reference` (261-279), `talloc_increase_ref_count` (227-234), `talloc_chunk_from_ptr` (111-122), `talloc_parent` (162-166), `_talloc` (171-209), `talloc_parent_chunk` (155-160), `talloc_set_destructor` (218-222), `talloc_autofree` (1251-1255), `talloc_autofree_context` (1261-1268), `talloc_enable_null_tracking` (910-915): checked; no variant of this defect.
- Non-talloc query hits `xen/common/radix-tree.c:_rcu_node_free` (56-61, query #12) and `xen/common/xmalloc_tlsf.c:xfree` (712-741, query #14): unrelated hypervisor allocators without talloc reference semantics.

### Optional features, modes, and parameters

- **C `xenstored` (vs OCaml `oxenstored`)**: Qubes default = enabled (`qubes-vmm-xen/xen.spec.in:3-4` sets `%define with_ocaml 0` / `%define build_ocaml 0`, line 408 sets `OCAML_TOOLS=n`, line 622 removes `oxenstored.service`, line 710 enables `xenstored.service`). Guest cannot change it.
- **HVM qube with PV64 Linux stubdomain (`XS_SET_TARGET`)**: Qubes default = enabled for all HVM qubes including `sys-net` and `sys-usb` (`qubes-core-admin/templates/libvirt/xen.xml:187-202`, `vm.features.check_with_template('linux-stubdom', True)` -> `type="stubdom-linux"`). Guest cannot change it.
- **`talloc_enable_null_tracking()`**: unconditionally enabled at startup (`tools/xenstored/core.c:2791`). Guest cannot change it.
- **`XS_RELEASE` privilege gate (`XS_FLAG_PRIV`)**: hardcoded dom0-only (`tools/xenstored/core.c:2026-2027`). Guest cannot change it.
- **Dom0 calling `XS_RELEASE` on a stubdomain (`xs_release_domain(xsh, stubdom_id)`)**: not called by stock `libxl` (which calls `xs_release_domain` only on HVM domains during soft reset at `tools/libs/light/libxl_create.c:2386`); whether any other Qubes dom0 script calls it is `unknown`. Guest cannot invoke `XS_RELEASE` directly.

### Ratings

- `defect: high` — `talloc_unlink()` (`talloc.c:351-353`) omits `tc_p->null_refs`, violating `talloc_increase_ref_count()`'s reference contract and directly causing a heap use-after-free and double-free/`TALLOC_ABORT` in root `xenstored` whenever a parent unlinks a `null_refs`-pinned child inside its own destructor before `talloc_free_children()` runs.
- `trigger under Qubes defaults: low` — although HVM qubes with stubdomains routinely reach the `c_guest`-stolen-under-`c_stub` state on guest shutdown, invoking `talloc_free(c_stub)` inside `core.c:main()`'s `connections` loop (while `c_guest->null_refs == 1`) requires privileged dom0 `XS_RELEASE(S)`, which an untrusted qube or stubdomain cannot send (`XS_FLAG_PRIV`) and stock `libxl` does not issue for PV64 stubdomains; `check_domains()` runs outside the `connections` loop when `null_refs == 0`.
