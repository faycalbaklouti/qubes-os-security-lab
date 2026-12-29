# Cross-Family Code Review and Removal-Only Shape Review (R2): this-finding

- Review lane: `review-lane`
- Previous review lane: `review-lane` (R1 verdict: `CHANGES_NEEDED`)
- Reviewed fix lane: `review-lane`
- Reviewer model: `ai-gateway/gemini/gemini-4-neon` (cross-family review of R2 fixes written by `ai-gateway-anthropic/claude-sonnet-5-5`)
- Finding: `this-finding` (`[sec:low]`)
- Date: 2026-12-29
- Overall verdict: **`SHIP`**
- Shape verdict: **`ship`**

## Per-Component Summary

| Component | Verdict | Shape Verdict | Blocking Issues |
|---|---|---|---|
| Upstream Xen RFC (`0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch`) | `SHIP` | `ship` | 0 |
| `QubesOS/qubes-vmm-xen` `1019` (`main` and `release4.3`) | `SHIP` | `ship` | 0 |
| `QubesOS/qubes-vmm-xen` `1021` (`main` and `release4.3`) | `SHIP` | `ship` | 0 |
| `QubesOS/qubes-vmm-xen-stubdom-linux` `0022` (`main` and `release4.3`) | `SHIP` | `ship` | 0 |

## Resolution of All R1 Findings

| R1 ID | Status | R2 Verification |
|---|---|---|
| `B1` (Upstream Xen RFC) | RESOLVED | `pci_devs_have_igd()` and `pci_is_igd(gc, pci)` verify BDF `0000:00:02.0`, vendor `0x8086` (`pt_vendor != 0xffff && pt_device != 0xffff`), and display class (`0x030000 \|\| 0x038000` on `staging`, `0x030000` on `stable-4.19`) across `libxl__is_igd_vga_passthru()`, `libxl__grant_vga_iomem_permission()`, and `pci_remove_detached()`. Independent scratch ASan/UBSan run: `up-r1` fails 5/28 (`grant_nonintel_vga_at_igd_bdf` + 4 non-IGD `00:02.0` detach cases), `up-after` passes 28/28 with 0 sanitizer errors. |
| `B2` (`qubes-vmm-xen` `1019`+`1021`) | RESOLVED | `1019` extracts `pci_devs_have_igd(gc, pcis, num)` (avoiding an unused-function `-Werror` failure when `1019` is built alone) and `1021` defines `pci_is_igd(gc, pci)` to gate `libxl__revoke_igd_permissions(gc, domid)` in `pci_remove_detached()`. Independent scratch ASan/UBSan run confirms `r43-r1` and `main-r1` fail all 4 non-IGD `00:02.0` detach scenarios (Virtio SCSI `0x1af4`, PCIe root port `0x1b36`, Intel NIC `0x8086`/`0x020000`, non-Intel VGA `0x1234`/`0x030000`), while `r43-after` and `main-after` pass with `config_opens == 0` (offset `0xfc` never opened or read), zero VGA/ioport/OpRegion revocations, and zero error logs. |
| `B3` (`qubes-vmm-xen` `1021`) | RESOLVED | `libxl__igd_opregion_mfn(gc, domid, &mfn)` rejects `ASLS == 0` and `ASLS == ~0U` (`0xffffffff`) by returning `*mfn_r = 0` (sub-page `< 0x1000` values also shift to `0`), sets `ret = ERROR_FAIL` on `fseek()` and `fread()` failure, and shifts `igd_host_opregion >> XC_PAGE_SHIFT` once. Both grant and revoke skip OpRegion hypercalls cleanly on `!mfn` with zero error logs. Independent scratch ASan/UBSan run confirms `r43-r1`/`main-r1` fail all 5 ASLS/fseek cases and `r43-after`/`main-after` pass 36/36 (0 sanitizer reports). |
| `M1` (VBIOS mapping comment) | RESOLVED | Comment on `libxl__revoke_igd_permissions()` states that the stubdomain VBIOS mapping is not undone because Xen ignores `XEN_DOMCTL_memory_mapping` for PV stubdomains (`!paging_mode_translate`). |
| `M2` (Revocation scope wording) | RESOLVED | `1021` commit message states that revocation removes permission to map while QEMU removes active mappings when it deletes the device. |
| `M3` (Style and `same-stmt`) | RESOLVED | All added C lines are <= 75 columns (`max_added_col=75` in `libxl`, `74` in QEMU); Allman braces used on all rewritten/added functions; `// vga ram + vbios` replaced with `/* VGA RAM, no VBIOS */`; all 3 R1 `same-stmt` warnings are cleared on `xen-4.22-tree` and `xen-4.19-tree`. |
| `0022` (Vendor check & harness) | RESOLVED | `is_igd_vga_passthrough()` adds `dev->vendor_id == PCI_VENDOR_ID_INTEL`; `quilt push -a` exits 0 on QEMU 9.0.2 (22 patches) and 11.1.3 (20 patches) with zero offset/fuzz for `0022`; `qemu_build_run.sh` generates `XenHostPCIDevice` from post-quilt trees (so 9.0.2 includes `local_*` fields from `0002`); header harness flips 4/10 PASS to 10/10 PASS on both QEMU versions. |

## Exact R2 Reviewed Trees and Artifact SHA-256 Sums

All reviewed git worktrees are clean (`git status --short` empty), exported patch files match committed files byte-for-byte, and all 4 git bundles match their repo HEAD commits.

### Git Commits and Trees

| Target | Base Commit | Commit | Exact Tree (`HEAD^{tree}` / commit tree) |
|---|---|---|---|
| Upstream Xen RFC (`work/xen-staging`) | `3f7532382465341db50c4055f23b0012cf10ed5f` | `8833b35d56e2d0793a1ee2a801489bf835c45f6e` | `022517d47f8c874f8ae2fc41e88af2e62f8b8247` |
| `qubes-vmm-xen` `main` commit 1 (`1019`) | `2b5ce0da24613a60fce335a47cbf0f646e306769` | `a628bb4abff81cc09310151623260819eb2964de` | `d7de5c98fb0be9a69bdf28e9d01bf5b1eaaae3ce` |
| `qubes-vmm-xen` `main` commit 2 (`1021`, HEAD) | `a628bb4abff81cc09310151623260819eb2964de` | `e5a2054b5c22266724995dc47e4c0bb45753fdd1` | `26fee1155d8d40de9a81f5d0ddac527fea9b5d37` |
| `qubes-vmm-xen` `main` applied Xen C (`work/xen-4.22-tree`, `1019`) | `6c24fb4d7ef239fe2e5469b835eaf077ae8cbd4d` | `0edb865af20de1224d843aa5cb6f7d4a8f3e3d6f` | `5fbd2c4834a1b302a051915e7805331bce546156` |
| `qubes-vmm-xen` `main` applied Xen C (`work/xen-4.22-tree`, `1021`) | `0edb865af20de1224d843aa5cb6f7d4a8f3e3d6f` | `dafcf5118d8edee5672d2e3845fedf3cb750b3c8` | `d7037fec65be79348efb97231d615a458c3d9535` |
| `qubes-vmm-xen` `release4.3` commit 1 (`1019`) | `bc267922e79e60d5e75827c02862807404a43011` | `4a91e21fae7e08a0c6df2e873ef231e2ef350737` | `f3a5e0ef3899a58251b60faba2c7c286a926e121` |
| `qubes-vmm-xen` `release4.3` commit 2 (`1021`, HEAD) | `4a91e21fae7e08a0c6df2e873ef231e2ef350737` | `f026dd75cbaa74905c91793aebf79a5d9493917e` | `50b6a32866b825f25303db4aa90686f2226edbb8` |
| `qubes-vmm-xen` `release4.3` applied Xen C (`work/xen-4.19-tree`, `1019`) | `2bf6211e0b911ffaa7614a5e5f87af6eed123719` | `c21f23f4c32a685bc42a9e9a911eacb0df3c51f7` | `37d65c114c00f6a7d549d8b22add952de6ca18ad` |
| `qubes-vmm-xen` `release4.3` applied Xen C (`work/xen-4.19-tree`, `1021`) | `c21f23f4c32a685bc42a9e9a911eacb0df3c51f7` | `4526937cc1e6cf27d314c90fd48919936950698e` | `8f1805a4b06948ed32660ffe025c19adf601709d` |
| `qubes-vmm-xen-stubdom-linux` `main` (`0022`) | `33cfacfd50a1b22b1b72a77acc82c3218b1ee1b8` | `8db03cf0031359381447af597c100a9a790b9c55` | `fa8e5d2df3815de769c555733613f766d1adae4b` |
| `qubes-vmm-xen-stubdom-linux` `release4.3` (`0022`) | `45b6b8687b080947b2643910c5897ad3d95ddc50` | `1f2ecfa0bcf1feeaca3710bb4a27b97e406e80d5` | `0399890201d7f66b466b0c19e2a71b2a67dada18` |
| QEMU `0022` applied C (`work/qemu-patch-repo`) | `9ec23e06ed4fce60ed0446feabeee3c04bbc3232` | `f194bed0733b0cd0a5348048510dee0b3e4ae783` | `593b34dd8ebe46eee089a8f7939cbee130823f83` |

### Deliverable Patch SHA-256 Sums

| File (under `<workdir>/`) | SHA-256 |
|---|---|
| `upstream-xen/0001-RFC-libxl-pci-restrict-IGD-and-revoke-VGA-iomem.patch` | `8e2b08fd28b69b3e2667c12c3f44895f04edc5516505ad4a93d8babcb7b6f2ec` |
| `qubes-vmm-xen/main/stack-patches/1019-libxl-only-consider-0000-00-02.0-an-IGD.patch` | `381c09f22418da896b71f5304bb95174920cece1d70f60c17d66046be5c0914e` |
| `qubes-vmm-xen/main/stack-patches/1021-libxl-revoke-IGD-permissions-on-detach.patch` | `3ef569b73eae539878fc0f747aa52a7f65dd8d975313c440ea3a1aed9e04602b` |
| `qubes-vmm-xen/release4.3/stack-patches/1019-libxl-only-consider-0000-00-02.0-an-IGD.patch` | `5f7137fc2f162725021aed1ca1ddebbb3f6c2b3c4a8e506b5d2c13d5fd26764e` |
| `qubes-vmm-xen/release4.3/stack-patches/1021-libxl-revoke-IGD-permissions-on-detach.patch` | `740323af404f14aba8f2a262a1900579efddc3c9833422ff75b5726bc46828fc` |
| `qubes-stubdom-linux/0022-hw-xen-only-consider-0000-00-02.0-an-IGD.patch` | `aa97c7e49a16e0fced64af328d370743554aa6bffcff6215c30b7c17b44ec47d` |
| `qubes-vmm-xen/main/repo-commits/0001-libxl-only-consider-0000-00-02.0-an-IGD.patch` | `543563eec00fbb4e40eb16e0692421f690105cda20a5eef83360f1fff7be2e30` |
| `qubes-vmm-xen/main/repo-commits/0002-libxl-revoke-IGD-permissions-on-detach.patch` | `bde00473b6496f97574e76bac5bd3951d2072a7246d8392ca210ca8c629f6263` |
| `qubes-vmm-xen/release4.3/repo-commits/0001-libxl-only-consider-0000-00-02.0-an-IGD.patch` | `daa54b3ff6093f428c78ca0fc6d5af04410aefb9378eb0452d6c340548d73a21` |
| `qubes-vmm-xen/release4.3/repo-commits/0002-libxl-revoke-IGD-permissions-on-detach.patch` | `00b14d9061b5c83a1615c96654eac7ee72248bef4f662f426ece97df1473ce06` |
| `qubes-stubdom-linux/main/0001-Only-consider-0000-00-02.0-an-IGD.patch` | `8d90e59c745695fc2758a725f66bb96e8f6943e1037f436cbd1a2e43c2f7ab97` |
| `qubes-stubdom-linux/release4.3/0001-Only-consider-0000-00-02.0-an-IGD.patch` | `e7998952476ca7420ec8b9543253e07bf5308decfeae073575aecd1c465e41c1` |

## Independent Verification Checks Run in R2

1. **Apply checks (`git apply --check --whitespace=error` in scratch copies):**
   - Upstream Xen RFC on `staging` (`3f75323824`), `stable-4.19` (`f671f965a5`), and `RELEASE-4.19.6` (`54ee7c511a`): exit 0 on all three. Verified `stable-4.19` keeps its native `class == 0x030000` check intact inside `pci_devs_have_igd()`.
   - Qubes `1019` and `1021` sequentially on `work/xen-4.22-tree` base (`6c24fb4d7e`) and `work/xen-4.19-tree` base (`2bf6211e0b`): exit 0 on both.
2. **Compiler checks (`-Werror`):**
   - Independently compiled `libxl_pci.c` with `-Werror -Wall -Wstrict-prototypes -Wmissing-prototypes -Wshadow` into scratch `.o` files for `work/xen-staging`, `work/xen-4.22-tree`, and `work/xen-4.19-tree`: all 3 exited 0 with empty stderr.
   - Verified `logs/xen-4.19-tree-p1-pci.o.log` and `logs/xen-4.22-tree-p1-pci.o.log` (`1019` standalone with `-Werror`), and `logs/stable419-patch-apply.log` + `logs/stable419-make-libs.log` (`stable-4.19` full `tools/libs` build with `-Werror`, 0 warning/error lines).
3. **Packaging and quilt checks:**
   - `logs/rpmbp-main.log`: `rpmbuild -bp` with `--fuzz=0`, 63 patches applied (`Patch1019` and `Patch1021` included), exit 0.
   - `logs/rpmbp-r43.log`: `rpmbuild -bp` with `--fuzz=0`, 87 patches applied (`Patch1019` and `Patch1021` included), exit 0.
   - `logs/quilt-main-qemu11.1.3.log` and `logs/quilt-release4.3-qemu9.0.2.log` (`logs/quilt-exit.txt`): `quilt push -a` exit 0 on QEMU 11.1.3 (20 patches) and QEMU 9.0.2 (22 patches); `0022` applies with zero offset and zero fuzz on both.
4. **Sanitizer harness checks (independent scratch compile and run):**
   - `r43-r1`: 27/36 PASS, 9 FAIL (exact B2 and B3 failures); `r43-after`: 36/36 PASS, 0 FAIL, 0 ASan/UBSan reports.
   - `main-r1`: 27/36 PASS, 9 FAIL (exact B2 and B3 failures); `main-after`: 36/36 PASS, 0 FAIL, 0 ASan/UBSan reports.
   - `up-r1`: 23/28 PASS, 5 FAIL (exact B1 failures); `up-after`: 28/28 PASS, 0 FAIL, 0 ASan/UBSan reports.
   - MSan logs (`r43-after-msan.run.log`, `main-after-msan.run.log`, `up-after-msan.run.log`): 36/36, 36/36, and 28/28 PASS with 0 MSan reports.
   - Legitimate IGD parity (`harness/out/compare-legit.log`): 8/8 legitimate scenarios identical before/after on `main` and `release4.3` (45 calls), 7/7 on upstream (15 calls).
   - QEMU header harness (executed directly): `qemu9.0.2-before` 4/10 PASS -> `qemu9.0.2-after` 10/10 PASS; `qemu11.1.3-before` 4/10 PASS -> `qemu11.1.3-after` 10/10 PASS.
5. **Trailers and author identity:**
   - Zero `Signed-off-by:` or `Co-authored-by:` trailers across all 12 patch files and commits (only the prose RFC note below `---` on the upstream Xen patch mentions `no Signed-off-by`).
   - Author and committer across all commits: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
6. **Independent `style-check` outputs:**

| Target | `--kind commit-msg` | `--kind shape` | Tree |
|---|---|---|---|
| `qubes-vmm-xen` `main` (repo) | `0 failures, 0 warnings` (1019 & 1021) | `0 failures, 0 warnings` | `26fee1155d8d40de9a81f5d0ddac527fea9b5d37` |
| `qubes-vmm-xen` `release4.3` (repo) | `0 failures, 0 warnings` (1019 & 1021) | `0 failures, 0 warnings` | `50b6a32866b825f25303db4aa90686f2226edbb8` |
| `qubes-vmm-xen` `main` (`xen-4.22-tree` C tree) | n/a | `0 failures, 1 warning` (`WARN size: 179`, C3.1 justified) | `d7037fec65be79348efb97231d615a458c3d9535` |
| `qubes-vmm-xen` `release4.3` (`xen-4.19-tree` C tree) | n/a | `0 failures, 1 warning` (`WARN size: 179`, C3.1 justified) | `8f1805a4b06948ed32660ffe025c19adf601709d` |
| `qubes-vmm-xen-stubdom-linux` `main` (repo) | `0 failures, 0 warnings` | `0 failures, 0 warnings` | `fa8e5d2df3815de769c555733613f766d1adae4b` |
| `qubes-vmm-xen-stubdom-linux` `release4.3` (repo) | `0 failures, 0 warnings` | `0 failures, 0 warnings` | `0399890201d7f66b466b0c19e2a71b2a67dada18` |
| QEMU `0022` (`qemu-patch-repo` C tree) | n/a | `0 failures, 0 warnings` (`INFO size: 6`) | `593b34dd8ebe46eee089a8f7939cbee130823f83` |
| Upstream Xen RFC (`xen-staging` C tree) | `1 failure, 0 warnings` (70-char Qubes threshold; conforms to Xen `sending-patches.pandoc`) | `0 failures, 1 warning` (`WARN size: 48`, C3.1 justified) | `022517d47f8c874f8ae2fc41e88af2e62f8b8247` |

## Removal-Only Shape Review (C5.5)

1. **Smallest change that fixes the symptom?**
   Yes across all four deliverables. `0022` adds 5 lines / removes 1 line. Upstream Xen RFC is 48 changed lines (`+42/-6`), the minimum required to share `pci_devs_have_igd()`/`pci_is_igd()` across detection, grant, and detach while keeping the loop body unchanged so the patch applies cleanly with `--fuzz=0` on both `staging` and `stable-4.19`. Qubes `1019` (`+27/-32`, net `-5`) and `1021` (`+99/-21`, total 179 changed lines) are sized to unify IGD identity, fix `1017`'s broken `fread()` and `ASLS` edge cases (`0` / `~0U`), and mirror `1017`'s exact VGA/ioport/OpRegion grants on detach.
2. **Owner of the state and duplicated logic:**
   - Owner: `tools/libs/light/libxl_pci.c` (libxl IGD identity, OpRegion MFN read, VGA/OpRegion grants and revocations) and `include/hw/xen/xen_igd.h` (QEMU IGD predicate).
   - Duplication: Eliminated. One IGD identity function (`pci_devs_have_igd()`, wrapped by `pci_is_igd()` for single devices) serves detection, grant, and detach; one OpRegion helper (`libxl__igd_opregion_mfn()`) performs `igd_host_opregion >> XC_PAGE_SHIFT` once; file-scope `static const` range constants are shared by grant and revoke. Zero `same-stmt` or `prod-copy` warnings remain.
3. **Existing helpers, constants, and fixtures searched and reused:**
   Reuses `sysfs_dev_get_vendor()`, `sysfs_dev_get_device()`, `sysfs_dev_get_class()`, `libxl__is_igd_vga_passthru()`, `libxl_get_stubdom_id()`, `XC_PAGE_SHIFT`, `ERROR_FAIL`, and QEMU `PCI_VENDOR_ID_INTEL`, `PCI_CLASS_DISPLAY_VGA`, `PCI_CLASS_DISPLAY_OTHER`. Verified `pci_remove_detached()` runs for the guest domain and recursively for `stubdomid != 0` via `libxl__device_pci_remove_common()` (never `domid == 0`).
4. **Hunks, branches, or tests to delete:**
   None. Every added hunk, branch, and regression test corresponds directly to this-finding or a verified R1 bug (`B1`, `B2`, `B3`, `0022` vendor check).
5. **Changes beyond the bug:**
   None. Fixing `1017`'s `fread() < 0` check, `fseek()` error code, and `ASLS == 0` / `~0U` handling inside `libxl__igd_opregion_mfn()` is strictly necessary so detach revocation cannot act on uninitialized memory or bogus MFNs (`0..2`, `0xfffff..0x100001`). No `version`, `rel`, `Epoch:`, `%changelog`, or unrelated files were modified.

## Submission Notes (Non-Blocking)

- Code and shape review pass (`SHIP` / `ship`) for the exact trees listed above.
- Per `summary.json`, live Xen / Qubes OS 4.3 end-to-end verification (package build via `qubes-builderv2`, full QEMU build, and live permission/detach verification) and Xen security routing (`security@xenproject.org` before `xen-devel`) remain prerequisites before external posting.
