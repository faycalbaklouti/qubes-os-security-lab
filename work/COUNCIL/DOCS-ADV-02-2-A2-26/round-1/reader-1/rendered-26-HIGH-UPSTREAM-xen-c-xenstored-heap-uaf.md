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

[collapsed: How the reset bug writes into freed memory]

[collapsed: How the release bug leaves a dangling target pointer]

[collapsed: Which guests reach which step, on upstream Xen and on Qubes OS 4.3.2]

[collapsed: ASan output of the harness on unmodified upstream Xen 4.19.6 (Trace 22)]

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

[collapsed: Results, proof files and reproduction command]

## Corrections to this page

The 12 December 2026 correction concerned the earlier claim that no booted run had been done. A booted run was done later, with ASan `xenstored` on a Xen `staging` host, a real libxl soft reset and the Qubes Linux stubdomain ([proof][proof-booted]). It ran on upstream `staging`, not on a Qubes OS 4.3.2 dom0.

The verified patch above replaces WITHDRAWN patch 10.

The original claim that Qubes HVM qubes with Mini-OS stubdomains (`linux-stubdom=0`) reach the chain on Qubes OS 4.3.2 was refuted by the hostile verifier.

## Review records

[collapsed: Finding IDs, fourth-pass review and reproducer]

[rfc]: https://lore.kernel.org/all/<email>/
[proof-booted]: ../../proofs/xen__xenstored__release-stubdom-uaf/README.md
[xsa548]: https://www.qubes-os.org/news/2026/12/11/xsas-released-on-2026-12-09/

Models used: finding and verification by Gemini 4 Neon, patch by a model the records don't name, patch review by Gemini 4 Neon, booted test by a model the records don't name, text by Claude Opus 5.5.
