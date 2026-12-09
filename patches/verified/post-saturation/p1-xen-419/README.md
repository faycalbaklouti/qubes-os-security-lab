# Xen 4.19.6-7 Post-Saturation Verified 19-Patch Series (`p1-xen-419`)

Final, conflict-free 18-patch Xen `4.19.6-7` series assembled from [`verify-carbon-p1.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1.md) (`gemini-4-neon#xhigh` on `0001`–`0011`), [`verify-carbon-p1b.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1b.md) (`gemini-4-carbon`), [`verify-opus-p1b.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-opus-p1b.md) (`claude-opus-5-5`), and [`cross-signoff-rounds-1-2-3.md`](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md). All 18 patches are classified non-QSB in [`45-MEDIUM`](../../../../advisories/02-outside-threat-model-worth-fixing/45-MEDIUM-xen-r43-hvm-vioapic-mmio-straddle-crash-and-hypervisor-hardening.md): `0012` (C6, straddling MMIO / NULL vIO-APIC host crash across Xen `4.9..staging`, reproduced & verified fixed on isolated nested Xen `4.19.6` in [Trace 40](../../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)) is a **HIGH upstream Xen XSA-class guest-to-host DoS** reachable from default `sys-net`, `sys-usb`, and Windows HVMs (`cr2=0x18`, deterministic whole-host halt with no runtime workaround for PCI/Windows HVMs; outside the Qubes QSB bar per Qubes's DoS policy), alongside `0001` (2-vCPU HVM vPIC `BUG_ON`, default `sys-net`/`sys-usb`), `0002` (all-PVH/HVM-qube compat console flood), `0013` (MSI-X `msi_list` RCU UAF & release-build cross-device masking), `0014` (`d63b2c60f7` cache-pin + error-path `WBINVD` guard), boot decompressors (`0005`–`0009`, `0011`; hardening only — `unlzma()`/`bunzip2()` still trust the caller's output-buffer size, and their only input on Qubes is dom0's own kernel image), `hypfs`/`mtrr` (`0015`–`0016`; `0015` is dom0 only, no security impact demonstrated), and `0010`, `0017`, `0018` (required companions for [`../../xen-qemu/11327-xen-419-xenstored-domain-uaf.patch`](../../xen-qemu/11327-xen-419-xenstored-domain-uaf.patch)).

**The DoS policy covers `0012`, `0001`, `0002`, `0003` and `0014` only.** `0013` (MSI-X list race) is the same bug class as XSA-491 / QSB-115, for which Qubes issued a bulletin; it is kept out of folder `01` strictly because it has not been triggered on a running hypervisor (no security impact demonstrated), not because of the DoS policy.

**Reviews:** the completed [`claude-fable-5-2` review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-xen-419-review.md) (6 December 2026) passed **19 of 19** (`0001`–`0018` plus `s1-xen-boot/0012`) with no change needed; its follow-up `F1`/`F2` (`bunzip2` truncated-stream EOF check and unsigned `1U <<` mask, hardening only with no out-of-bounds access or security impact demonstrated) is now included as `0019` and passed opposite-family [`claude-fable-5-2` review](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md) (`4,232,141` differential libFuzzer inputs + `8,256` valid decodes + `-Werror` hypervisor build). `gemini-4-carbon` passed `0001`–`0011` (`11/11` PASS on 9 December 2026 in [`gemini-4-carbon-p1-xen-419-0001-0011-review.md`](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md), completing dual review after the 5 December `gemini-4-neon` run), `0012`–`0017` ([`verify-carbon-p1b.md`](../../../../verification/verified-patches/post-saturation/reviews/verify-carbon-p1b.md)), and `0018` ([cross-signoff](../../../../verification/verified-patches/post-saturation/reviews/cross-signoff-rounds-1-2-3.md)).

## Exact Conflict-Free Application Order (from Upstream `xen-4.19.6`)

1. **Upstream tarball:** `xen-4.19.6.tar.gz` (`RELEASE-4.19.6`).
2. **Qubes OS R4.3 `qubes-vmm-xen` `v4.19.6-7` (`9a0e6ec`, in R4.3 `current-testing`/`security-testing` for [QSB-126](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-126-2026.txt) / `XSA-543`, while `current` ships `4.19.6-5`):** all `80` `Patch[0-9]+:` entries from `xen.spec.in` in spec order (includes upstream `XSA-543` `0510-xsa543.patch`, which supersedes [`../../xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch`](../../xen-qemu/11327-01-xen-419-hvm-grant-replace-p2m-type.patch)).
3. **Prior verified Xen 4.19 stack (`30` patches, all `git am --whitespace=error` clean):**
   - [`../../xen-qemu/`](../../xen-qemu/README.md) (`11` patches; skip `11327-01` on `4.19.6-7`):
     `11325`, `11327-02`, `11327-03`, `11327-04`, `11327-05`, `11327-06`, `11327-07`, `11327-08`, `11327-09`, `h10-02`, `11327-xen-419-xenstored-domain-uaf`.
   - [`../../userspace-c/`](../../userspace-c/README.md) (`3` patches):
     `11327b-xen-419-libxenvchan-init-cleanup.patch`, `m2-04-xen-419-vchan-socket-proxy.patch`, `libxl-qmp-01-xen-419-qmp-txbuf-guard.patch`.
   - [`../../saturation/s1-xen-boot/`](../../saturation/s1-xen-boot/) (`16` patches):
     `xen-4.19-domctl-createdomain-lock-leak.patch` followed by `0001..0015*.patch`.
   - *Equivalence with `p1b-xen-rest` base `6e3e1610fe51f6b4db54f6b6cd1254b349483891`:* tree diff across the entire Xen source tree shows only the local variable name difference (`exp_type` in `0510-xsa543.patch` vs `expected_type` in `11327-01`) in `xen/arch/x86/hvm/grant_table.c`.
4. **This 18-patch series (`0001..0018*.patch`, `git am --whitespace=error` clean on both the `4.19.6-7` stack and `6e3e1610`):**

| # | Patch File | Provenance & QA Integration |
|---|---|---|
| `0001`–`0011` | `0001-...` .. `0011-...` | Unchanged from `verify-carbon-p1` / `verify-carbon-p1b` (`0010` drops pending `conn->ref_list` watch-event accounting and `conn->delayed` state on `disconnect_domain()`) |
| `0012` | `0012-x86-hvm-reject-straddling-MMIO-accesses-after-domain.patch` | From `verify-carbon-p1b` (`ASSERT_UNREACHABLE()` removed for multi-IOAPIC PVH `hardware_domain` `CONFIG_DEBUG=y` safety) |
| `0013` | `0013-x86-msi-RCU-protect-pdev-msi_list-walks-and-verify-d.patch` | From `verify-carbon-p1b` |
| `0014` | `0014-x86-HVM-restrict-use-of-pinned-cache-attributes-as-w.patch` | Exact code diff identical to `verify-carbon-p1b`, with upstream author (`Jan Beulich <jbeulich@suse.com>`), date (`2025-06-18`), `Signed-off-by`, `master commit: d63b2c60f7e8fd5801d2557812a81da71f18d490`, and 4.19 backport note from `verify-opus-p1b` |
| `0015` | `0015-hypfs-allocate-per-call-path-buffer-in-do_hypfs_op.patch` | From `verify-carbon-p1b` |
| `0016` | `0016-x86-mtrr-save-each-variable-range-MTRR-instead-of-re.patch` | From `verify-carbon-p1b` |
| `0017` | `0017-tools-xenstored-delete-full-orphaned-transaction-key.patch` | From `verify-carbon-p1b` (`clean_store_()` full key + zeroed `acc` `ACC_MEM` fix, `check_store()` `static bool checking` re-entrancy guard, `conn->delayed` cleanup moved to `ignore_connection()`); inline `lu_status` lines removed so `0018` introduces `lu_abort_for_conn()` cleanly with zero duplication |
| `0018` | `0018-tools-xenstored-abort-a-live-update-session-owned-by.patch` | From `verify-opus-p1b` (`lu_abort_for_conn()` in `lu.c`/`lu.h`/`domain.c` with `syslog` and `NO_LIVE_UPDATE` inline stub; zero conflicts on top of `0017`) |
| `0019` | `0019-bunzip2-bail-out-on-EOF-in-Huffman-loop-and-avoid-31.patch` | Built & tested by `gemini-4-carbon` ([9 Dec review](../../../../verification/verified-patches/post-saturation/reviews/gemini-4-carbon-p1-xen-419-0001-0011-review.md)) and verified `PASS` by [`claude-fable-5-2`](../../../../verification/verified-patches/post-saturation/reviews/fable-5-2-p1-0019-and-p3-0019-0020-review.md) (tree `0d169e09e913` on top of `0018`; removes `1 << 31` signed shift UB on 1-in-8 valid streams and `>= 32`-bit shift UB on truncated Huffman EOF; hardening only, no security impact demonstrated; Linux fixed the two masks via `1ULL` in `d4dba3b9c03a`) |

## Verification Performed

- **Full-stack `git am --whitespace=error`:** `30/30` prior verified patches + `18/18` exported patches applied cleanly onto `qubes-4.19.6-7-base` (reapply tree match `36d4e227fb5b03334de409a07ce13dfbf70a0aa4`) AND `18/18` applied cleanly onto `6e3e1610`.
- **`tools/xenstored` `-j2 -Werror` builds (tip `0018`):** both default (`rc=0`) and `-DNO_LIVE_UPDATE` (`rc=0`) succeeded with zero warnings.
- **Isolated nested-Xen `4.19.6` HVM `0012` boot & crash/fix proof ([Trace 40](../../../../traces/40-nested-xen-419-hvm-mmio-straddle-vioapic-pre-and-post.txt)):** unprivileged HVM `dom1` straddling vIO-APIC MMIO faults pre-fix `xen.gz` in Ring -1 (`cr2=0x18`, `Panic on CPU 1`) -> post-fix `xen.gz` terminates only `dom1` (`SHUTDOWN_crash`) while Xen and `dom0` stay alive. *(Shared Qubes `dom0` untouched.)*
- **Source-bound ASan+UBSan tests (no live Qubes `dom0` tested):**
  - `t17-c5-qa` (`ACC_MEM`, `check_store` re-entrancy UAF, `ignore_connection` LU dangling): `p1-0016` **FAIL** (`fails=3`, ASan heap-UAF in `hashtable_iterate`) -> `p1-0018` **PASS** (`fails=0`, `Dom0 ACC_MEM=5029 preserved`).
  - `t18-lu-ignore` (linking all 11 real `tools/xenstored/*.o` objects with ASan+UBSan+LSan): `p1-0017` **FAIL** (`fails=1`, `lu_is_pending=1`) -> `p1-0018` **PASS** (`fails=0`, `lu_is_pending=0`, socket reference case PASS).

## Second-Pass `qubes-vmm-xen` Packaging Check

The second-pass packaging series is [`../../../qubes-vmm-xen-r4.3.patch`](../../../qubes-vmm-xen-r4.3.patch) (`13` commits: `0308` subpage MMIO offset, `0602` libvchan client unmap, `0606` libxl device remove ×3, `1009` xenconsole `-e`, `1017` IGD OpRegion, `1200` `XENMEM_get_mfn_from_pfn` ×2, `0633` libvchan blocking notify, `0634`/`0635` synchronous QMP NUL/limit, `0636` `array_index_nospec` in `get_ioreq_server`). None of these 13 packaging commits is in `verified/`.

- Tested `git am` on `qubes-vmm-xen` `origin/release4.3` (`9d37765`, `v4.19.6-6`) AND `v4.19.6-7` (`9a0e6ec`), followed by [`../../saturation/s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch`](../../saturation/s1-xen-boot/qubes-vmm-xen-r43-1011-domctl-lock-leak.patch):
  - `qubes-vmm-xen-r4.3.patch` requires `git am --whitespace=nowarn` solely because inner `.patch` files contain unified-diff empty context lines (`+<space>`), while non-`.patch` files pass `git diff --check` cleanly. All `13` commits + `s1-1011` (`git am --whitespace=error` clean on `origin/release4.3`) applied cleanly on both `v4.19.6-6` and `v4.19.6-7`.

## Checksums

Verify with `sha256sum -c SHA256SUMS.txt` (`19/19 OK`).
