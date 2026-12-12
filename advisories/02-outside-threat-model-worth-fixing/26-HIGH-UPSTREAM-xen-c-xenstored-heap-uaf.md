# Upstream Xen 4.19 C `xenstored`: two heap use-after-free bugs in `domain_conn_reset()` and `do_release()` (upstream bugs; soft-reset chain blocked on Qubes OS 4.3.2)

> **Verification summary:** Replaced [withdrawn patch 10](../../patches/WITHDRAWN.md) with talloc-safe [`11327-xen-419-xenstored-domain-uaf.patch`](../../patches/verified/xen-qemu/11327-xen-419-xenstored-domain-uaf.patch), verified across 8 ASan/UBSan/LSan topologies ([log](../../verification/verified-patches/xen-qemu/asan-11327-xenstored-domain-uaf.log)) and booted as `/usr/sbin/xenstored` in an isolated CoW Qubes 4.3.2 `dom0` ([Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)).

> **Upstream (12 December 2026):** the two fixes went to xen-devel as a two-patch RFC with security@xenproject.org in Cc, re-checked on `staging` `fd1959f8f6f5` ([`<179706346248.2832069.3370258683460011985@proton.me>`](https://lore.kernel.org/all/179706346248.2832069.3370258683460011985@proton.me/)). Notes: [`do_release()`](../../verification/xen-recheck-2026-12-12/xenstored-release-stubdom-reference.md), [`domain_conn_reset()`](../../verification/xen-recheck-2026-12-12/xenstored-conn-reset-dangling-in.md), and the [parts of the older bundle 03 that were dropped](../../verification/xen-recheck-2026-12-12/xenstored-bundle-03-parts-not-sent.md).
>
> **XSA-548 on Qubes (source reading, not tested live):** the soft-reset block described below does not stop XSA-548. `libxl` calls `xc_domain_soft_reset()` in the destroy step before the Qubes `qemu-save` rename failure this page relies on, so an HVM qube (`sys-net`, `sys-usb`, Windows) can reach XSA-548 on Qubes 4.19.6-7, which does not carry that fix.

| | |
|---|---|
| **Finding IDs** | `M1-XENSTORED-01` (`domain.c:931`), `M1-XENSTORED-02` (`domain.c:1116`) |
| **Severity** | **HIGH for upstream Xen 4.19 setups with HVM + Mini-OS stubdom** (guest-triggered root `xenstored` heap UAF WRITE, shown only in a userspace ASan harness built from the real sources). Not an XSA candidate: this repository's own [eligibility check](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md) marks it "Eligible? NO" because no booted soft-reset UAF was shown, and no booted run was done since (Corrected 12 Dec: a booted run was done later, with ASan `xenstored` on a nested Xen `staging` host, a real `libxl` soft reset and the Qubes Linux stubdomain, [proof](../../proofs/xen__xenstored__release-stubdom-uaf/README.md); this was upstream `staging`, not a Qubes 4.3.2 dom0); the two fixes were posted to xen-devel as an RFC on 12 December 2026; **LOW-MEDIUM / Non-QSB on default Qubes OS 4.3.2** |
| **Why this is outside the QSB folder** | Both heap use-after-free bugs exist verbatim in the root-owned C `/usr/sbin/xenstored` binary that Qubes OS 4.3.2 ships (`xen-4.19.6-6.fc41`, `%define build_ocaml 0`, zero Qubes patches to `tools/xenstored/`). However, hostile verifier `v-m1m2` **refuted** the hunter's claim that Qubes HVM guests with Mini-OS stubdomains (`linux-stubdom=0`) reach the chained `M1-02 -> M1-01` UAF on Qubes OS 4.3.2: Qubes patches `0612`, `1003`, and `0618` stop `libxl` from writing `qemu-save.<domid>` for **both** `linux-stubdom=1` and `linux-stubdom=0`, so `domain_soft_reset_cb()` fails at `rename()` before reaching `xs_introduce_domain()`. On default Qubes OS 4.3.2, an unprivileged HVM guest (`sys-net`/`sys-usb`) calling `SHUTDOWN_soft_reset` **does** reach `do_release(G)` (`M1-XENSTORED-02`) and corrupts `xenstored`'s `talloc` reference count while the stubdomain is still alive, but normal soft-reset teardown destroys the stubdomain before the guest dies — preventing the heap UAF unless an external concurrent `xl destroy` or stubdom teardown failure destroys the guest first. |
| **How it was proven** | ASan + UBSan harness compiled directly against **unmodified upstream Xen 4.19.6 `tools/xenstored/{core,domain,transaction,watch,control,hashtable,talloc,utils}.c`** (verified via `readelf --debug-dump=info` by `v-m1m2`), failing pre-fix across all 3 modes (direct `M1-01` WRITE UAF, direct `M1-02` READ UAF, and chained `M1-02 -> M1-01` WRITE UAF) and passing post-fix with zero errors ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). **Honest proof bound:** Not demonstrated as a live `dom0` `xenstored` compromise on Qubes OS 4.3.2 because Qubes patches `0612`/`1003`/`0618` block the `xs_introduce_domain()` step on Qubes. |
| **Affected packages** | Upstream Xen `4.19` (`tools/xenstored/domain.c`); Qubes OS 4.3.2 `xen-runtime-4.19.6-6.fc41.x86_64` (`/usr/sbin/xenstored`, running as `root`) |
| **Adversarial review** | Hunter [`w1-m1-xenstored-consoled`](../../verification/adversarial-review/fourth-pass/w1-m1-xenstored-consoled-result.json) -> Hostile verifier [`v-w1-m1m2`](../../verification/adversarial-review/fourth-pass/v-w1-m1m2-verdict.json) (`CONFIRMED_UPSTREAM_XEN_BUG__QUBES_4_3_2_SOFT_RESET_CHAIN_BLOCKED` for `M1-01`; `CONFIRMED_UPSTREAM_XEN_BUG__PARTIAL_REACHABILITY_IN_QUBES_4_3_2_NO_DIRECT_UAF_IN_NORMAL_TEARDOWN` for `M1-02`) |
| **Reproducer & trace** | [`reproducers/fourth-pass/userspace-xenstored-guid-pacat/`](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/), [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt) |
| **Verified standalone C `xenstored` fix** | [`11327-xen-419-xenstored-domain-uaf.patch`](../../patches/verified/xen-qemu/11327-xen-419-xenstored-domain-uaf.patch) (`conn_free_target()` talloc parent/null_refs handling + self/cyclic `XS_SET_TARGET` rejection; real `xenstored` `-Wall -Werror` build + `8/8` ASan/UBSan/LSan topologies `0` errors: [build](../../verification/verified-patches/xen-qemu/build-xenstored-and-libs.log), [ASan](../../verification/verified-patches/xen-qemu/asan-11327-xenstored-domain-uaf.log); replaces [withdrawn patch 10](../../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch), [WITHDRAWN.md](../../patches/WITHDRAWN.md)). |

## Plain-English summary

Xen's C XenStore daemon (`xenstored` — which runs as `root` in `dom0` on Qubes OS 4.3.2 because Qubes disables the OCaml `oxenstored` daemon) has two real heap use-after-free bugs in its domain-lifecycle code (`tools/xenstored/domain.c`):

1. **`M1-XENSTORED-01` (`domain_conn_reset()`):** When `xenstored` resets a domain's connection during re-introduction (`XS_INTRODUCE`), it frees the connection's partial-input buffer (`conn->in`) without setting `conn->in = NULL`. The very next byte written to that domain's XenStore ring writes directly into freed heap memory inside `root`-owned `xenstored`.
2. **`M1-XENSTORED-02` (`do_release()`):** When `XS_RELEASE` is called on a guest domain that still has a stubdomain attached via `XS_SET_TARGET`, `xenstored` calls `talloc_free()` instead of `talloc_unlink()`. Because Xen's bundled `talloc` treats `talloc_free()` on a referenced chunk as removing the *stubdomain's* secondary reference instead of the primary reference, the guest's connection stays alive while the stubdomain's `target` pointer silently loses its reference — either letting the stubdomain dereference freed memory if the guest dies first, or leaving the guest introduced so a follow-up `XS_INTRODUCE` chains straight into `M1-XENSTORED-01`.

On **unmodified upstream Xen 4.19** with Mini-OS stubdomains, an unprivileged HVM guest can trigger the full `M1-02 -> M1-01` heap UAF WRITE chain via `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`. On **Qubes OS 4.3.2**, Qubes-specific `libxl` patches block the `XS_INTRODUCE` step for both Linux and Mini-OS stubdomains, so an unprivileged HVM guest (`sys-net`/`sys-usb`) can corrupt `xenstored`'s `talloc` reference count via `M1-02` during soft reset, but cannot reach the heap UAF in normal teardown.

## Technical details

### 1. `M1-XENSTORED-01`: Dangling `conn->in` after `domain_conn_reset()` (`tools/xenstored/domain.c:931`)

- **Root cause:** In `tools/xenstored/domain.c:923-936`, `domain_conn_reset()` frees `conn->in` via `talloc_free(conn->in)` at line `931` and **omits `conn->in = NULL`** (contrast `ignore_connection()` just 26 lines below at `domain.c:957-958`, which properly sets `conn->in = NULL`).
- **Memory corruption:** Whenever `XS_INTRODUCE` (`do_introduce()` at `domain.c:1033`) is called for an already-introduced domain that has an incomplete/buffered request (`conn->in != NULL`), `conn->in` becomes a dangling pointer to a freed 160-byte `struct buffered_data`. The next guest ring write enters `handle_input()` (`tools/xenstored/core.c:2157-2164`), skips `new_buffer()` because `conn->in != NULL`, executes a **4-byte heap UAF write** (`in->pend.ref.domid = conn->id` at `core.c:2164`), increments `in->used`, copies guest-controlled bytes into `in->buffer + in->used` (freed heap memory), and later double-frees `conn->in`.

### 2. `M1-XENSTORED-02`: Wrong `talloc_free()` on `talloc_reference()`-held target connection (`tools/xenstored/domain.c:1116`)

- **Root cause:** When `XS_SET_TARGET` pairs stubdomain `S` with target HVM guest `G` (`do_set_target()`, `domain.c:1079-1080`), `xenstored` calls `talloc_reference(S->conn, G->conn)` and records `S->conn->target = G->conn`. Later, `do_release(G)` (`domain.c:1116`) calls `talloc_free(domain->conn)` instead of `talloc_unlink(talloc_autofree_context(), conn)` (contrast `check_domain()` at `domain.c:652-654`, which uses `talloc_unlink()`).
- **Bundled `talloc` behavior (`tools/xenstored/talloc.c:558-561`):** When `talloc_free()` is called on a chunk with `tc->refs != NULL`, it invokes `talloc_reference_destructor(tc->refs)` and returns `-1`. This destroys `S->conn`'s secondary reference while leaving `G->conn` alive under `talloc_autofree_context()` with `tc->refs == NULL` and leaving `S->conn->target` pointing to `G->conn` with **zero reference protecting it**.
- **Consequences:**
  1. **Direct UAF (`M1-XENSTORED-02`):** If `G->conn` is subsequently freed (`check_domain()` at `domain.c:654` when `G` dies, or a second `XS_RELEASE`) while `S` is still alive, `S->conn->target` dangles. Any XenStore request from `S` hits a **4-byte heap UAF READ** of `conn->target->id` in `perm_for_conn()` (`core.c:895, 901`), and when `S` exits, `destroy_conn()` (`core.c:431`) calls `talloc_unlink(conn, conn->target)` on the freed chunk (UAF / `TALLOC_ABORT`).
  2. **Chained UAF (`M1-XENSTORED-02 -> M1-XENSTORED-01`):** Because `do_release(G)` fails to destroy `G->conn`, `G` remains introduced with its buffered `conn->in` intact. When `libxl_domain_soft_reset()` subsequently calls `xs_introduce_domain(G)` (`do_introduce()` -> `domain_conn_reset()`), it immediately triggers `M1-XENSTORED-01`.

### 3. Hostile verification of Qubes OS 4.3.2 reachability (`v-w1-m1m2`)

| Environment / Guest Type | Reaches `do_release(G)` (`M1-02`)? | Reaches `xs_introduce_domain(G)` (`M1-01`)? | Practical Result |
|---|---|---|---|
| **Unmodified upstream Xen 4.19** (HVM + Mini-OS stubdom) | **Yes** (unprivileged guest `SHUTDOWN_soft_reset`) | **Yes** (`need_qemu=1`, `STUBDOM_CONSOLE_SAVE` writes `qemu-save.<domid>`) | **Full `M1-02 -> M1-01` root `xenstored` heap UAF WRITE** (harness only) |
| **Qubes OS 4.3.2 default PVH qubes** (`personal`, `untrusted`, `vault`, `sys-firewall`) | **No** (`libxl_create.c:2421` rejects non-HVM with `ERROR_INVAL`) | **No** | Not reachable |
| **Qubes OS 4.3.2 default HVM + `linux-stubdom=1`** (`sys-net`, `sys-usb`) | **Yes** (`virtxend` `libxl_domain.c:566-590` ignores `<on_reboot>destroy</on_reboot>` and calls `libxl_domain_soft_reset()` -> `soft_reset_dm_suspended()` at `libxl_create.c:2327`) | **No** — Qubes patch `0612-libxl-Properly-suspend-stubdomains.patch` suspends `stubdom-linux` without writing `qemu-save.<domid>`, so `domain_soft_reset_cb()` fails at `libxl_create.c:2194` `rename()` (`ENOENT`) | Corrupts `xenstored` `talloc` refcount, but `libxl__domain_destroy(soft_reset=true)` kills `S` while `G` stays alive (`libvirtd` holds `VIR_JOB_MODIFY`), so no UAF occurs in normal teardown (UAF requires external concurrent `xl destroy <G>` or stubdom destroy failure) |
| **Qubes OS 4.3.2 HVM + `linux-stubdom=0`** (Mini-OS stubdom) — **M1 claim REFUTED** | **Yes** | **No** — `v-m1m2` proved Qubes patches `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` (sets `num_console = 1`, dropping `STUBDOM_CONSOLE_SAVE`) and `0618-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` (removes `1 ||` from `need_qemu`) are both applied in `xen.spec.in`, so `qemu-save.<domid>` is not created here either | Blocked at `rename()` just like `linux-stubdom=1` |

*(Note: M1 also audited and fuzzed real upstream `tools/xenstored/*.c` across all 14 unprivileged guest `XS_*` opcodes for 390,885 libFuzzer+ASan+UBSan executions — standard + tight-quota + peer-death — and `tools/console/daemon/io.c` (`xenconsoled`) for 2,400,293 executions with zero crashes.)*

### 4. Verbatim ASan evidence on unmodified upstream Xen 4.19.6 `xenstored` ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt))

```text
[Case 1] Testing domain_conn_reset() dangling conn->in UAF
  After partial read: c2->in = 0x50e000000e90 (used=1)
  After re-introduce: c2->in = 0x50e000000e90 (dangling if non-NULL!)
ERROR: AddressSanitizer: heap-use-after-free on address 0x50e000000eac
WRITE of size 4 at 0x50e000000eac thread T0
    #0 handle_input tools/xenstored/core.c:2164:21
freed by thread T0 here:
    #1 talloc_free tools/xenstored/talloc.c:599:2
    #2 domain_conn_reset tools/xenstored/domain.c:931:2
    #3 do_introduce tools/xenstored/domain.c:1033:2

[Case 2] Testing do_release() talloc_free() -> dangling target UAF
  After XS_RELEASE(2): find_conn_by_domid(2) = 0x512000000210 (still alive!)
  After dom2 dies: find_conn_by_domid(2) = (nil), c3->target = 0x512000000210 (DANGLING!)
ERROR: AddressSanitizer: heap-use-after-free on address 0x512000000228
READ of size 4 at 0x512000000228 thread T0
    #0 perm_for_conn tools/xenstored/core.c:895:69
freed by thread T0 here:
    #2 check_domain tools/xenstored/domain.c:654:3

[Case 3] Testing chained soft-reset sequence (do_release + domain_conn_reset UAF)
Pre-fix:  ERROR: AddressSanitizer: heap-use-after-free WRITE of size 4 in handle_input (core.c:2164)
Post-fix: [Case 3] PASS (no sanitizer error)
```

## Am I affected? (Safe `dom0` self-check)

```bash
# 1. Confirm dom0 runs C xenstored (not oxenstored) as root:
ps -eo user,pid,comm,args | grep '[x]enstored'

# 2. Check installed xen-runtime version:
rpm -q xen-runtime xen-hypervisor
```

All Qubes OS 4.3.2 systems ship C `/usr/sbin/xenstored` (`xen-runtime-4.19.6-6.fc41`). On default Qubes OS 4.3.2 the full soft-reset UAF chain is blocked by Qubes `libxl` patches `0612`/`1003`/`0618`, but the underlying `xenstored` bugs remain unpatched in `dom0` and should be fixed upstream in Xen. XSA-543 / QSB-126 (Xen `4.19.6-7`) does not cover these: `11327-xen-419-xenstored-domain-uaf.patch` still applies on `4.19.6-7`.

## Workaround, fix, and verification

- **Immediate workaround (Qubes OS 4.3.2):** No urgent workaround is required on default Qubes OS 4.3.2 beyond avoiding manual `xl destroy <hvm>` races while an HVM guest is performing a soft reset. On unmodified upstream Xen 4.19 hosts running C `xenstored` with HVM Mini-OS stubdomains, switch to `oxenstored` until a safe upstream C `xenstored` patch is available.
- **Fix status:** The previously claimed [patch 10 remains WITHDRAWN](../../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch) (its `do_release` hunk unlinked a connection before clearing `domain->conn = NULL`). It has been replaced by the verified standalone [`11327-xen-419-xenstored-domain-uaf.patch`](../../patches/verified/xen-qemu/11327-xen-419-xenstored-domain-uaf.patch), which fixes `conn_free_target()` talloc parent/`null_refs` handling and rejects self/cyclic `XS_SET_TARGET`, builds cleanly with `-Wall -Werror`, passes `8/8` ASan/UBSan/LSan topologies ([log](../../verification/verified-patches/xen-qemu/asan-11327-xenstored-domain-uaf.log)), and booted as `/usr/sbin/xenstored` in isolated CoW Qubes 4.3.2 `dom0` ([Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)). See also [Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md) patches `0010`, `0017`, and `0018` for subsequent `xenstored` `disconnect_domain()` / orphaned-transaction / live-update follow-ups.

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class C for Ring -1 Xen (`0` indirect calls across 18 functions, `PC_CONTROLLED = 0` pre & post); Class B on Qubes R4.3 for C `xenstored` (soft-reset blocked across guest→`dom0` by `XS_FLAG_PRIV` + `libxl` `0612`/`1003`/`0618`, `0` post-fix even standalone)
- **What the proof shows:** In plain English: none of these Xen 4.19.6 hypervisor bugs lets a guest control Xen's Ring -1 instruction pointer, and Qubes OS 4.3.2 blocks guests from reaching the C `xenstored` soft-reset bug. `elf_cfg_check.py` on `xen-syms` (`18` core functions / `22` symbols) and `pahole -E` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md), [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md)) confirm **`0` dynamic indirect calls/jumps** (`11327-06/07/08` are deterministic `#NM`, `NULL+0x1e` data-read, and `ud2` `BUG_ON` traps; `11327-02` `vcpu_time_info` is a 32-byte numeric timestamp struct with `0` function pointers; `11327-05` updates shadow guest `regs->rip` only). In standalone *upstream* C `xenstored`, `talloc_chunk::destructor` at `-0x20` can be reached via soft-reset UAF (`canary_hits = 1`), **but on Qubes OS 4.3.2** `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES`) and Qubes `libxl` patches `0612`/`1003`/`0618` abort `domain_soft_reset_cb()` before `xs_introduce_domain()` (`qubes_r43_cross_boundary_PC_CONTROLLED = 0`). Post-fix (`11327-01..09`, `h10-02`, `11327-xenstored` + `p1/0010,0017,0018`), all `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-04-11327-xen-ring-minus1.md`](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md) (JSON verdict: [`lane-04-11327-xen-ring-minus1.json`](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
  ```

