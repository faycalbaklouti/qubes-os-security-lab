# Xen 4.19.6-7: 19 hypervisor and `xenstored` patches (`p1-xen-419`)

Patch `0012` stops a compromised HVM qube from crashing the host. A straddling MMIO access to the emulated IO-APIC makes Xen dereference NULL (`cr2=0x18`), and the host halts. It is a HIGH upstream Xen guest-to-host DoS of the XSA class, reachable from the default `sys-net` and `sys-usb` and from Windows HVMs, across Xen `4.9..staging`, with no runtime workaround for PCI and Windows HVMs. Upstream Xen fixed it as XSA-549 on 11 December 2026.

None of the 19 patches qualifies for a Qubes security bulletin. See [`45-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md). Qubes doesn't count denial of service as a security issue, and that policy covers `0012`, `0001`, `0002`, `0003` and `0014` only. `0013` (the MSI-X list race) is the same bug class as XSA-491 / QSB-115, for which Qubes issued a bulletin. Only the lack of a live hypervisor reproduction keeps it out of folder `01` (no security impact demonstrated), not the DoS policy.

## The patches

| Patch | What it fixes |
|---|---|
| [0001](0001-x86-vPIC-clear-the-poll-flag-under-the-vPIC-lock.patch) | A race between two vCPUs of an HVM qube on the emulated PIC can make Xen hit `BUG_ON` (default `sys-net` and `sys-usb` have 2 vCPUs) |
| [0002](0002-compat-memory-rate-limit-the-XENMEM_exchange-transla.patch) | The kernel of any PVH or HVM qube can flood the Xen console, and with it dom0's `hypervisor.log` |
| [0003](0003-xenoprof-do-not-log-unconditionally-from-xenoprof_re.patch) | The same console flood through the old `xenoprof` interface, reachable only from PV guests |
| [0004](0004-x86-vpt-do-not-index-vpic-with-an-IO-APIC-GSI-in-pt_.patch) | A timer check reads one element past a two-element array; no security impact demonstrated |
| [0005](0005-unlzma-avoid-UB-shift.patch) | Backport of upstream `5b1185cf26` ("unlzma: avoid UB shift"), boot-time decompression only |
| [0006](0006-unlzma-reject-match-distances-reaching-beyond-the-st.patch) to [0009](0009-bunzip2-fix-off-by-one-in-the-selector-MTF-index-che.patch), [0011](0011-lz4-bound-input-reads-and-output-chunks-in-the-hyper.patch) | The LZMA, bzip2 and LZ4 boot decompressors read or write outside their buffers on crafted input; hardening only |
| [0010](0010-tools-xenstored-drop-pending-request-accounting-and-.patch) | False "corruption detected" reports in `xenstored` when an HVM qube dies before its stubdomain; a regression of this project's earlier `xenstored` patch |
| [0012](0012-x86-hvm-reject-straddling-MMIO-accesses-after-domain.patch) | The IO-APIC host crash |
| [0013](0013-x86-msi-RCU-protect-pdev-msi_list-walks-and-verify-d.patch) | MSI-X table emulation can walk a freed `msi_list` entry, and release builds can mask another device's vector |
| [0014](0014-x86-HVM-restrict-use-of-pinned-cache-attributes-as-w.patch) | Backport of upstream `d63b2c60f7`: a compromised stubdomain can force cache flushes (`WBINVD`) on all CPUs, plus an error-path flood that upstream left open |
| [0015](0015-hypfs-allocate-per-call-path-buffer-in-do_hypfs_op.patch) | Parallel `hypfs` readers share one path buffer; dom0 only, no security impact demonstrated |
| [0016](0016-x86-mtrr-save-each-variable-range-MTRR-instead-of-re.patch) | Saving an HVM guest stores MTRR range 0 in every slot (broken since Xen 4.12); save, restore and migration only |
| [0017](0017-tools-xenstored-delete-full-orphaned-transaction-key.patch) | `xenstored` keeps orphaned transaction nodes and queued requests of ignored connections |
| [0018](0018-tools-xenstored-abort-a-live-update-session-owned-by.patch) | A pending `xenstored` live update can block all new transactions indefinitely |
| [0019](0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch) | The `bunzip2` Huffman loop ignores EOF; a 31/32-bit shift is undefined. Hardening only |

`0010`, `0017` and `0018` are required companions of [`../../xen-qemu/11327-xen-419-xenstored-domain-uaf.patch`](../../xen-qemu/11327-xen-419-xenstored-domain-uaf.patch). The decompressor patches are hardening only: `unlzma()` and `bunzip2()` still trust the caller's output-buffer size, and on Qubes their only input is dom0's own kernel image.

## Where they were sent

State on 17 December 2026, from [advisory 45](../../../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md#upstream):

| Patch | Upstream |
|---|---|
| `0012` | Reported directly to `security@xenproject.org` on 10 December 2026 and fixed upstream by XSA-549 on 11 December 2026. No Qubes package carried XSA-549 when checked on 16 December 2026; Qubes takes Xen fixes through upstream point releases. The 11 December xen-devel RFC was marked superseded on 12 December. |
| `0016`, `0015` | Pending; `0015` is low priority |
| `0002`, `0004` | Held: impact unconfirmed |
| `0006` to `0009`, `0019` | Held until the decompressor series is synced with Linux |
| The others | Advisory 45 records no submission for them |

## How to apply

Start from upstream `xen-4.19.6` and apply in this order:

1. The upstream tarball `xen-4.19.6.tar.gz` (`RELEASE-4.19.6`).
2. Qubes OS R4.3 `qubes-vmm-xen` `v4.19.6-7` (`9a0e6ec`): all `80` `Patch[0-9]+:` entries of `xen.spec.in` in spec order. This version is in R4.3 `current-testing` and `security-testing` for [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) / `XSA-543`, while `current` ships `4.19.6-5`. It includes the upstream `XSA-543` patch `0510-xsa543.patch`, which supersedes [`../../xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch`](../../xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch).
3. The earlier verified Xen 4.19 stack, `30` patches, all clean with `git am --whitespace=error`:
   - [`../../xen-qemu/`](../../xen-qemu/README.md), `11` patches (skip `11327-01` on `4.19.6-7`): `11325`, `11327-02`, `11327-03`, `11327-04`, `11327-05`, `11327-06`, `11327-07`, `11327-08`, `11327-09`, `h10-02`, `11327-xen-419-xenstored-domain-uaf`.
   - [`../../userspace-c/`](../../userspace-c/README.md), `3` patches: `11327b-xen-419-libxenvchan-init-cleanup.patch`, `m2-04-xen-419-vchan-socket-proxy.patch`, `libxl-qmp-01-xen-419-qmp-txbuf-guard.patch`.
   - [`../../saturation/s1-xen-boot/`](../../saturation/s1-xen-boot/), `16` patches: `xen-4.19-domctl-createdomain-lock-leak.patch`, then `0001..0015*.patch`.
4. This series, `0001..0018*.patch` and then `0019`, with `git am --whitespace=error`. All 18 apply cleanly to the `4.19.6-7` stack and `6e3e1610`.

The base `6e3e1610fe51f6b4db54f6b6cd1254b349483891` of `p1b-xen-rest` is equivalent: a tree diff across the whole Xen source shows only a different local variable name in `xen/arch/x86/hvm/grant_table.c`, `exp_type` in `0510-xsa543.patch` against `expected_type` in `11327-01`.

<details>
<summary>Patch sources and QA changes</summary>

| Patch | Provenance and QA changes |
|---|---|
| `0001`–`0011` | Unchanged from `verify-carbon-p1` / `verify-carbon-p1b`. `0010` drops the pending `conn->ref_list` watch-event accounting and the `conn->delayed` state on `disconnect_domain()`. |
| `0012` | From `verify-carbon-p1b`, with `ASSERT_UNREACHABLE()` removed for the safety of a multi-IOAPIC PVH `hardware_domain` with `CONFIG_DEBUG=y` |
| `0013` | From `verify-carbon-p1b` |
| `0014` | Code diff identical to `verify-carbon-p1b`, with the upstream author (`Jan Beulich <email>`), date (`2025-06-18`), `Signed-off-by`, `master commit: d63b2c60f7e8fd5801d2557812a81da71f18d490` and the 4.19 backport note from `verify-opus-p1b` |
| `0015` | From `verify-carbon-p1b` |
| `0016` | From `verify-carbon-p1b` |
| `0017` | From `verify-carbon-p1b`: the full key and zeroed `acc` `ACC_MEM` fix of `clean_store_()`, the `static bool checking` re-entrancy guard of `check_store()`, and the `conn->delayed` cleanup moved to `ignore_connection()`. Removing the inline `lu_status` lines lets `0018` add `lu_abort_for_conn()` without duplication. |
| `0018` | From `verify-opus-p1b`: `lu_abort_for_conn()` in `lu.c` / `lu.h` / `domain.c` with `syslog` and an inline stub for `NO_LIVE_UPDATE`; zero conflicts on top of `0017` |
| `0019` | Tree `0d169e09e913` on top of `0018`. Removes the undefined `1 << 31` signed shift on 1 in 8 valid streams and the undefined shift by `>= 32` bits on a truncated Huffman EOF. Hardening only, no security impact demonstrated. Linux fixed the two masks with `1ULL` in `d4dba3b9c03a`. |

</details>

## How it was tested

| Check | Result |
|---|---|
| Full stack with `git am --whitespace=error` | `30/30` earlier verified patches and `18/18` exported patches applied cleanly onto `qubes-4.19.6-7-base` (the re-applied tree matches `36d4e227fb5b03334de409a07ce13dfbf70a0aa4`), and `18/18` applied cleanly onto `6e3e1610` |
| `tools/xenstored` builds with `-j2 -Werror` at tip `0018` | Default (`rc=0`) and `-DNO_LIVE_UPDATE` (`rc=0`) builds passed without warnings |
| `0012` in an isolated nested Xen `4.19.6` ([Trace 40](../../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)) | An unprivileged HVM `dom1` making a straddling vIO-APIC MMIO access faults the unpatched `xen.gz` in Ring -1 (`cr2=0x18`, `Panic on CPU 1`). The patched `xen.gz` terminates only `dom1` (`SHUTDOWN_crash`), and Xen and dom0 stay alive. The shared Qubes dom0 was not touched. |
| `t17-c5-qa`, ASan and UBSan against the real source (`ACC_MEM`, the `check_store` re-entrancy use-after-free, the dangling live-update state of `ignore_connection`) | `p1-0016` **FAIL** (`fails=3`, ASan heap use-after-free in `hashtable_iterate`) -> `p1-0018` **PASS** (`fails=0`, `Dom0 ACC_MEM=5029 preserved`) |
| `t18-lu-ignore`, linking all 11 real `tools/xenstored/*.o` objects with ASan, UBSan and LSan | `p1-0017` **FAIL** (`fails=1`, `lu_is_pending=1`) -> `p1-0018` **PASS** (`fails=0`, `lu_is_pending=0`; the socket reference case passes) |

The source-bound tests didn't run on a live Qubes dom0.

<details>
<summary>Review records</summary>

The series was assembled from [`verify-carbon-p1.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1.md) (`gemini-4-neon#xhigh` on `0001`–`0011`), [`verify-carbon-p1b.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1b.md) (`gemini-4-carbon`), [`verify-opus-p1b.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-opus-p1b.md) (`claude-opus-5-5`) and [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md).

The completed [`claude-fable-5-2` review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md) of 6 December 2026 passed **19 of 19** (`0001`–`0018` plus `s1-xen-boot/0012`), with no change needed. Its follow-up `F1` / `F2` (the `bunzip2` EOF check on a truncated stream and the unsigned `1U <<` mask; hardening only, with no out-of-bounds access or security impact demonstrated) is now `0019`. `0019` was built and tested by `gemini-4-carbon` ([review of 9 December](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md)) and verified `PASS` by an opposite-family [`claude-fable-5-2` review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md), with `4,232,141` differential libFuzzer inputs, `8,256` valid decodes and a `-Werror` hypervisor build.

`gemini-4-carbon` passed `0001`–`0011` (`11/11` PASS on 9 December 2026 in [`gemini-4-carbon-p1-xen-419-0001-0011-review.md`](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md), which completed the dual review after the `gemini-4-neon` run of 5 December), `0012`–`0017` ([`verify-carbon-p1b.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1b.md)) and `0018` ([cross-signoff](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)).

</details>

## Second-pass packaging series for `qubes-vmm-xen`

The series is [`../../../qubes-vmm-xen-r4.3.patch`](../../../qubes-vmm-xen-r4.3.patch), with `13` commits: `0308` subpage MMIO offset, `0602` libvchan client unmap, `0606` libxl device remove ×3, `1009` xenconsole `-e`, `1017` IGD OpRegion, `1200` `XENMEM_get_mfn_from_pfn` ×2, `0633` libvchan blocking notify, `0634` / `0635` synchronous QMP NUL and limit, and `0636` `array_index_nospec` in `get_ioreq_server`. All 13 commits are outside `verified/`.

It was tested with `git am` on `qubes-vmm-xen` `origin/release4.3` (`9d37765`, `v4.19.6-6`) and on `v4.19.6-7` (`9a0e6ec`), followed by [`../../saturation/s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch`](../../saturation/s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch). `qubes-vmm-xen-r4.3.patch` needs `git am --whitespace=nowarn` only because the inner `.patch` files contain empty context lines of unified diffs (`+<space>`); all other files pass `git diff --check`. All `13` commits and `s1-1011` (clean with `git am --whitespace=error` on `origin/release4.3`) applied cleanly on both `v4.19.6-6` and `v4.19.6-7`.

## Checksums

Check the files with `sha256sum -c SHA256SUMS.txt` (`19/19 OK`).

Models used: text of this page rewritten by Claude Opus 5.5 from the earlier version. Review by GPT 6.3 Astra.

Written with AI assistance.
