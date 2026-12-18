# <a name="upstream-xen-419-c-xenstored-two-heap-use-after-free-bugs-in-domain_conn_reset-and-do_release-upstream-bugs-soft-reset-chain-blocked-on-qubes-os-432"></a>Xen's C xenstored uses freed memory after a guest soft reset, a path Qubes OS 4.3.2 blocks

The XenStore daemon of upstream Xen 4.19, which runs as root in dom0, writes to freed heap memory when an HVM guest with a device-model stubdomain asks Xen for a soft reset. On Qubes OS 4.3.2, Qubes patches to libxl stop the soft reset before that step, so a qube can't reach the use-after-free in normal use. On Qubes OS 4.3.2, just avoid manually destroying an HVM qube during a soft reset. The fix belongs in Xen.

We reported this security bug to the Xen Project.  The attacker is an unprivileged HVM guest that has a device-model stubdomain. Through a soft reset it makes root `xenstored` write guest-controlled bytes into freed heap memory. This was shown in an ASan harness built from the unmodified Xen 4.19.6 sources. A booted run on upstream Xen `staging` later hit the same write, with ASan `xenstored`, a real libxl soft reset and the Qubes Linux stubdomain. That run was not on Qubes OS.

 Qubes patches `0612`, `1003` and `0618` keep libxl from writing the device model's save file, so the soft reset fails before `xenstored` re-introduces the guest. An HVM qube can still corrupt a reference count in `xenstored`. The use-after-free requires concurrent external destruction of the qube or a failed stubdomain teardown. 

| Status | 18 December 2026 |
|---|---|
| Severity | HIGH for upstream Xen 4.19 with HVM guests and Mini-OS stubdomains. LOW-MEDIUM and non-QSB on default Qubes OS 4.3.2. |
| Threat model | Upstream: a guest reaches memory corruption in root `xenstored`. Qubes OS 4.3.2: blocked in normal use. |
| Shown by | ASan harness built from the real sources, and a booted run on upstream Xen `staging`, not on Qubes OS |
| Upstream | RFC on xen-devel with the Xen security team in Cc, 12 December 2026. No reply and no `xenstored` commit in `staging` (17 December 2026). |
| Fix | A patch in this repository, tested with ASan and booted in a Qubes OS 4.3.2 dom0 |
| Workaround | None needed on Qubes OS 4.3.2 |

## <a name="plain-english-summary"></a>The two bugs

Qubes OS 4.3.2 disables OCaml `oxenstored` and runs C `xenstored` as root in dom0. Both heap use-after-free bugs are in `tools/xenstored/domain.c`.

The reset bug: when `xenstored` resets a domain's connection during re-introduction (`XS_INTRODUCE`), it frees the partial-input buffer of the connection but doesn't clear the pointer to it. The next byte the domain writes to its XenStore ring goes into freed heap memory.

The release bug: when `XS_RELEASE` runs on a guest that still has a stubdomain attached through `XS_SET_TARGET`, `xenstored` calls `talloc_free()` instead of `talloc_unlink()`. Xen's bundled `talloc` removes the stubdomain's secondary reference instead of the primary one. The guest's connection stays alive, but the stubdomain's `target` pointer loses its reference. Either the stubdomain dereferences freed memory if the guest dies first, or the guest stays introduced, and a follow-up `XS_INTRODUCE` leads straight into the reset bug.

On unmodified upstream Xen 4.19 with Mini-OS stubdomains, an unprivileged HVM guest can trigger the full chain, the release bug and then the reset bug, through `SCHEDOP_shutdown(SHUTDOWN_soft_reset)`. On Qubes OS 4.3.2, Qubes-specific libxl patches block the `XS_INTRODUCE` step for both Linux and Mini-OS stubdomains. So an unprivileged HVM qube (`sys-net`, `sys-usb`) can corrupt the `talloc` reference count of `xenstored` through the release bug during a soft reset, but can't reach the use-after-free in normal teardown.

<details>
<summary>How the reset bug writes into freed memory</summary>

<a name="technical-details"></a><a name="1-m1-xenstored-01-dangling-conn-in-after-domain_conn_reset-toolsxenstoreddomainc931"></a>In `tools/xenstored/domain.c:923-936`, `domain_conn_reset()` frees `conn->in` with `talloc_free(conn->in)` at line `931` and **omits `conn->in = NULL`**. Compare `ignore_connection()`, 26 lines below at `domain.c:957-958`, which does set `conn->in = NULL`.

When `XS_INTRODUCE` (`do_introduce()` at `domain.c:1033`) runs for an already-introduced domain with an incomplete, buffered request (`conn->in != NULL`), `conn->in` becomes a dangling pointer to a freed 160-byte `struct buffered_data`. The next write to the guest's ring enters `handle_input()` (`tools/xenstored/core.c:2157-2164`) and skips `new_buffer()`, because `conn->in != NULL`.

It then executes a **4-byte heap use-after-free write** (`in->pend.ref.domid = conn->id` at `core.c:2164`), increments `in->used`, and copies guest-controlled bytes into `in->buffer + in->used`, which is freed heap memory. Later it frees `conn->in` a second time.

</details>

<details>
<summary>How the release bug leaves a dangling target pointer</summary>

<a name="2-m1-xenstored-02-wrong-talloc_free-on-talloc_reference-held-target-connection-toolsxenstoreddomainc1116"></a>When `XS_SET_TARGET` pairs stubdomain `S` with its target HVM guest `G` (`do_set_target()`, `domain.c:1079-1080`), `xenstored` calls `talloc_reference(S->conn, G->conn)` and records `S->conn->target = G->conn`. Later, `do_release(G)` (`domain.c:1116`) calls `talloc_free(domain->conn)` instead of `talloc_unlink(talloc_autofree_context(), conn)`. Compare `check_domain()` at `domain.c:652-654`, which uses `talloc_unlink()`.

In the bundled `talloc` (`tools/xenstored/talloc.c:558-561`), `talloc_free()` on a chunk with `tc->refs != NULL` calls `talloc_reference_destructor(tc->refs)` and returns `-1`. That destroys the secondary reference held by `S->conn`. `G->conn` stays alive under `talloc_autofree_context()` with `tc->refs == NULL`, and `S->conn->target` still points to `G->conn` with **zero references protecting it**.

1. A direct use-after-free. If `G->conn` is freed later (`check_domain()` at `domain.c:654` when `G` dies, or a second `XS_RELEASE`) while `S` is still alive, `S->conn->target` dangles. Any XenStore request from `S` hits a **4-byte heap use-after-free read** of `conn->target->id` in `perm_for_conn()` (`core.c:895, 901`). When `S` exits, `destroy_conn()` (`core.c:431`) calls `talloc_unlink(conn, conn->target)` on the freed chunk, a use-after-free or `TALLOC_ABORT`.
2. The chain into the reset bug. Because `do_release(G)` doesn't destroy `G->conn`, `G` stays introduced with its buffered `conn->in` intact. When `libxl_domain_soft_reset()` then calls `xs_introduce_domain(G)`, which runs `do_introduce()` and `domain_conn_reset()`, the reset bug fires at once.

</details>

<details>
<summary>Which guests reach which step, on upstream Xen and on Qubes OS 4.3.2</summary>

<a name="3-hostile-verification-of-qubes-os-432-reachability-v-w1-m1m2"></a>

On unmodified upstream Xen 4.19, with an HVM guest and a Mini-OS stubdomain, the guest reaches `do_release(G)` through an unprivileged `SHUTDOWN_soft_reset`. It also reaches `xs_introduce_domain(G)`, because `need_qemu=1` and `STUBDOM_CONSOLE_SAVE` write `qemu-save.<domid>`. The result is the **full chain to a root `xenstored` heap use-after-free write**, shown in the harness only.

Default Qubes OS 4.3.2 PVH qubes reach neither step: `libxl_create.c:2421` rejects non-HVM domains with `ERROR_INVAL`.

The default HVM qubes with `linux-stubdom=1` (`sys-net`, `sys-usb`) reach `do_release(G)`. `virtxend` (`libxl_domain.c:566-590`) ignores `<on_reboot>destroy</on_reboot>` and calls `libxl_domain_soft_reset()`, which runs `soft_reset_dm_suspended()` at `libxl_create.c:2327`. They don't reach `xs_introduce_domain(G)`. Qubes patch `0612-libxl-Properly-suspend-stubdomains.patch` suspends `stubdom-linux` without writing `qemu-save.<domid>`, so `domain_soft_reset_cb()` fails at the `rename()` in `libxl_create.c:2194` (`ENOENT`). The reference count is corrupted, but `libxl__domain_destroy(soft_reset=true)` kills `S` while `G` stays alive, because `libvirtd` holds `VIR_JOB_MODIFY`. So no use-after-free happens in normal teardown. It needs an external concurrent `xl destroy <G>` or a failed stubdomain destroy.

HVM qubes with `linux-stubdom=0` (a Mini-OS stubdomain) reach `do_release(G)` but not `xs_introduce_domain(G)`. This refutes the original claim. The verifier showed that Qubes patches `1003-libxl-do-not-start-qemu-in-dom0-if-possible.patch` (it sets `num_console = 1`, dropping `STUBDOM_CONSOLE_SAVE`) and `0618-libxl-do-not-start-qemu-in-dom0-just-for-extra-conso.patch` (it removes `1 ||` from `need_qemu`) are both applied in `xen.spec.in`. So `qemu-save.<domid>` is not created here either, and the soft reset stops at `rename()`, as with `linux-stubdom=1`.

The same review audited and fuzzed the real upstream `tools/xenstored/*.c` across all 14 unprivileged guest `XS_*` opcodes, for 390,885 libFuzzer+ASan+UBSan executions: standard, tight-quota and peer-death runs. It also fuzzed `tools/console/daemon/io.c` (`xenconsoled`) for 2,400,293 executions. Neither crashed.

</details>

<details>
<summary>ASan output of the harness on unmodified upstream Xen 4.19.6 (Trace 22)</summary>

<a name="4-verbatim-asan-evidence-on-unmodified-upstream-xen-4196-xenstored-trace-22"></a>From [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt):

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

</details>

## <a name="am-i-affected-safe-dom0-self-check"></a>Am I affected?

Safe to run in dom0:

```bash
# 1. Confirm dom0 runs C xenstored (not oxenstored) as root:
ps -eo user,pid,comm,args | grep '[x]enstored'

# 2. Check installed xen-runtime version:
rpm -q xen-runtime xen-hypervisor
```

All Qubes OS 4.3.2 systems ship the C `/usr/sbin/xenstored`, from `xen-runtime-4.19.6-6.fc41.x86_64`, and it runs as `root`. Both bugs are in it unchanged: `xen-4.19.6-6.fc41` builds with `%define build_ocaml 0` and carries zero Qubes patches to `tools/xenstored/`. 

XSA-543 and QSB-126 (Xen `4.19.6-7`) don't cover these bugs: `11327-xen-419-xenstored-domain-uaf.patch` still applies on `4.19.6-7`.

Source review indicates that the Qubes block doesn't stop XSA-548. This wasn't tested live. libxl calls `xc_domain_soft_reset()` in the destroy step, before the Qubes `qemu-save` rename failure this page relies on. So an HVM qube (`sys-net`, `sys-usb`, Windows) can reach XSA-548 on Qubes 4.19.6-7, which does not carry that fix. Qubes OS rates XSA-548 "Denial of service only" ([announcement][xsa548]).

## <a name="workaround-fix-and-verification"></a>Workaround

On default Qubes OS 4.3.2, avoid manual `xl destroy <hvm>` during a soft reset. No other urgent workaround is needed.

On unmodified upstream Xen 4.19 hosts that run C `xenstored` with HVM Mini-OS stubdomains, switch to `oxenstored` until a safe upstream C `xenstored` patch is available.

## Fix and verification

The fix is [`11327-xen-419-xenstored-domain-uaf.patch`](../../patches/verified/xen-qemu/11327-xen-419-xenstored-domain-uaf.patch). It fixes the `talloc` parent and `null_refs` handling in `conn_free_target()`, and it rejects an `XS_SET_TARGET` that points a domain at itself or forms a cycle.

It builds as the real `xenstored` with `-Wall -Werror` ([build](../../verification/verified-patches/xen-qemu/build-xenstored-and-libs.log)), and passes `8/8` ASan/UBSan/LSan topologies with `0` errors ([ASan](../../verification/verified-patches/xen-qemu/asan-11327-xenstored-domain-uaf.log)). It also booted as `/usr/sbin/xenstored` in an isolated copy-on-write Qubes OS 4.3.2 dom0 ([Trace 32](../../traces/32-live-patched-xen-4196-and-kernel-61865-boot.txt)).

It replaces the talloc-unsafe patch 10, which is WITHDRAWN ([patch 10](../../patches/fourth-pass/10-xen-419-xenstored-domain-uaf-and-libxenvchan-init.patch), [WITHDRAWN.md](../../patches/WITHDRAWN.md)). Its `do_release` hunk unlinked a connection before clearing `domain->conn = NULL`.

Before the fix, the harness, compiled against the unmodified upstream Xen 4.19.6 `tools/xenstored/{core,domain,transaction,watch,control,hashtable,talloc,utils}.c`, failed in all 3 modes: a direct write after the reset bug, a direct read after the release bug, and the chained write. After the fix it passed with zero errors ([Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt)). `readelf --debug-dump=info` confirmed the harness used those sources. This is not a live `xenstored` compromise on Qubes OS 4.3.2, because the Qubes patches block the `xs_introduce_domain()` step there.

The two fixes mailed to xen-devel on 12 December 2026 were re-checked on `staging` `fd1959f8f6f5` ([cover letter][rfc]). The booted run tested them exactly as mailed, on upstream `staging` in a KVM virtual machine ([proof][proof-booted]). Stock `xenstored` hit the use-after-free write, and with both patches the guest kept working. That run used ASan, not Qubes OS. The notes on each fix are [`do_release()`](../../verification/xen-recheck-2026-12-12/xenstored-release-stubdom-reference.md) and [`domain_conn_reset()`](../../verification/xen-recheck-2026-12-12/xenstored-conn-reset-dangling-in.md), and the [parts of the older bundle 03 that were dropped](../../verification/xen-recheck-2026-12-12/xenstored-bundle-03-parts-not-sent.md) are listed separately.

This repository's own [eligibility check](../../verification/verified-patches/xen-upstream-staging-2026-12-10.md) marked it "Eligible? NO" as an XSA candidate, because no booted soft-reset use-after-free had been shown at that point. The booted run came later.

[Advisory 45](45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md) has later `xenstored` follow-ups in its patches `0010`, `0017` and `0018`: `disconnect_domain()`, orphaned transactions and live update.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

No tested Xen hypervisor bug gave a guest control of the instruction pointer (`PC_CONTROLLED = 0`). In standalone upstream C `xenstored`, the soft-reset use-after-free can reach the destructor field of a `talloc` chunk (`canary_hits = 1`). On Qubes OS 4.3.2 the check found no such path from a guest, because `XS_INTRODUCE` requires `XS_FLAG_PRIV` and the Qubes libxl patches abort the soft reset first. After the fixes, all `11/11` subtests pass with `canary_hits = 0`.

<details>
<summary>Results, proof files and reproduction command</summary>

The proof index files the Xen hypervisor part (Ring -1) as Class A1 / Class C, with `0` indirect calls across 18 functions and `PC_CONTROLLED = 0` before and after the fix. It files C `xenstored` on Qubes R4.3 as Class B: the soft reset is blocked from guest to dom0 by `XS_FLAG_PRIV` and the libxl patches `0612`/`1003`/`0618`, and the result is `0` after the fix even standalone.

`elf_cfg_check.py` on `xen-syms` (`18` core functions, `22` symbols) and `pahole -E` ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md), [Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md)) found `0` dynamic indirect calls or jumps. `11327-06/07/08` are deterministic `#NM`, `NULL+0x1e` data-read and `ud2` `BUG_ON` traps. `11327-02` `vcpu_time_info` is a 32-byte numeric timestamp struct with `0` function pointers, and `11327-05` updates only the shadow guest `regs->rip`.

In standalone upstream C `xenstored`, `talloc_chunk::destructor` at `-0x20` can be reached through the soft-reset use-after-free (`canary_hits = 1`). On Qubes OS 4.3.2, `XS_INTRODUCE` requires `XS_FLAG_PRIV` (`EACCES`), and the Qubes libxl patches `0612`/`1003`/`0618` abort `domain_soft_reset_cb()` before `xs_introduce_domain()` (`qubes_r43_cross_boundary_PC_CONTROLLED = 0`). After the fixes (`11327-01..09`, `h10-02`, `11327-xenstored` and `p1/0010,0017,0018`), all `11/11` subtests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.

The proof is [`lane-04-11327-xen-ring-minus1.md`](../../verification/pc-control-proofs/proofs/lane-04-11327-xen-ring-minus1.md), with its JSON verdict [`lane-04-11327-xen-ring-minus1.json`](../../verification/pc-control-proofs/verdicts/lane-04-11327-xen-ring-minus1.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-04-11327-xen-ring-minus1/tests/run_test.py
```

</details>

## Corrections to this page

The 12 December 2026 correction concerned the earlier claim that no booted run had been done. A booted run was done later, with ASan `xenstored` on a Xen `staging` host, a real libxl soft reset and the Qubes Linux stubdomain ([proof][proof-booted]). It ran on upstream `staging`, not on a Qubes OS 4.3.2 dom0.

The verified patch above replaces WITHDRAWN patch 10.

The original claim that Qubes HVM qubes with Mini-OS stubdomains (`linux-stubdom=0`) reach the chain on Qubes OS 4.3.2 was refuted by the hostile verifier.

## Review records

<details>
<summary>Finding IDs, fourth-pass review and reproducer</summary>

The reset bug is `M1-XENSTORED-01` (`domain.c:931`), and the release bug is `M1-XENSTORED-02` (`domain.c:1116`).

The original report is [`w1-m1-xenstored-consoled`](../../verification/adversarial-review/fourth-pass/w1-m1-xenstored-consoled-result.json). The hostile verifier [`v-w1-m1m2`](../../verification/adversarial-review/fourth-pass/v-w1-m1m2-verdict.json) gave the reset bug `CONFIRMED_UPSTREAM_XEN_BUG__QUBES_4_3_2_SOFT_RESET_CHAIN_BLOCKED` and the release bug `CONFIRMED_UPSTREAM_XEN_BUG__PARTIAL_REACHABILITY_IN_QUBES_4_3_2_NO_DIRECT_UAF_IN_NORMAL_TEARDOWN`.

The reproducer is [`reproducers/fourth-pass/userspace-xenstored-guid-pacat/`](../../reproducers/fourth-pass/userspace-xenstored-guid-pacat/), and its run is [Trace 22](../../traces/22-asan-xenstored-qubes-guid-pacat-vchan-qstub.txt).

</details>

[rfc]: https://lore.kernel.org/all/<email>/
[proof-booted]: ../../proofs/xen__xenstored__release-stubdom-uaf/README.md
[xsa548]: https://www.qubes-os.org/news/2026/12/11/xsas-released-on-2026-12-09/

Models used: finding and verification by Gemini 4 Neon, patch by a model the records don't name, patch review by Gemini 4 Neon, booted test by a model the records don't name, text by Claude Opus 5.5.
