# XEN-RECHECK-20261221-rev: summary

Independent read-only review of `R/XEN-RECHECK-20261221/` (written by Claude Opus 5.5) performed by Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`), checking all 17 Step 1 items (all `sec:high` and `sec:mid` items plus stub-domain items 3 and 5), 10 randomly sampled remaining items (`26, 43, 45, 46, 47, 48, 52, 54, 56, 60`, selected with `shuf -n 10 --random-source=<(yes RECHECK)`), and the full inventory against `inputs.txt` and tracker advisories/proofs.

## Verdict

`VERDICT: changes` — **6 disagreements** out of 27 reviewed items (`Items 5, 26, 47, 48, 54, 60`), plus missing tracker Xen items and over-merged catch-all items in the inventory.

## Summary of the 6 disagreements

| Item | Recheck claim | Verified status / grade |
|---|---|---|
| 5 | `sec:low`, non-Qubes nested lab only, Qubes patch 0619 grants interrupt control, 8 EXP-U39 findings bundled | `EXP-U39-01` (VT-d Dom0 IRTE overwrite), `03` (`MULTI_MSI` `#GP` crash), and `05` (NULL `pdev->msix` crash) are **`sec:mid`** (same bar as Item 4) and were reproduced **live on shipped Qubes OS 4.3.2 (`4.19.6-7`)** in `EXP-U39-XEN-FABLE`; `04` returned `-EBUSY` on Qubes (`sec:low` Qubes); `06` has no attacker (`bug:mid`/`bug:low`). Patch `0619` (`0617` on `main`) only configures `xen-pciback` sysfs, not the Xen hypercalls. All 8 confirmed unfixed in Xen `staging` `4d908c5e`. |
| 26 | `R4.3 not fixed` (`4.19.6-9`) | **`R4.3 n/a`**: `stable-4.19` (`tools/xenstored/domain.c:1334-1352`), `4.20`, and `4.21` do not take `conn` or handle `DOMID_ANY`/`conn->domain->features` in `domain_alloc_permrefs()`. Only R4.4 (`4.22.0-1`) and upstream 4.22/staging are affected. |
| 47 | `R4.3 n/a \| R4.4 n/a` | **`R4.3 not fixed \| R4.4 not fixed`** (grade `bug:low` agreed): `CONFIG_XEN_PRIVCMD=m` ships unfixed in R4.3 and R4.4 PVH/HVM qube kernels (and RFC `msg00921` reproduced it in a Qubes 4.3.2 PVH domU); only PV dom0/stubdoms return early in `privcmd_close()`. |
| 48 | `R4.3 n/a \| R4.4 n/a` | **`R4.3 not fixed \| R4.4 not fixed`** (grade `bug:low` agreed): `privcmd_ioctl_mmap_resource()` is shipped (`CONFIG_XEN_PRIVCMD=m`) in R4.3 and R4.4 and omits VMA bounds checks in both PVH/HVM qube and PV dom0 (`xen_remap_domain_mfn_array`) paths, as Advisory 28 Bug 7 notes. |
| 54 | `upstream none \| R4.3 not fixed \| R4.4 not fixed` (not re-read) | **`upstream fixed partly \| R4.3 fixed partly \| R4.4 fixed partly`**: Advisory 39 `xen-pciback` negative offsets are fixed by **XSA-545** (`valid_request()` in `conf_space.c:107-114`) and Advisory 48 patch `0006` (`gntdev` deadlock) is fixed by **`7620a997e485`**, both present in mainline `7.4` and shipped R4.3/R4.4 kernels (`6.18.68-1`, `7.3.9-1`, `6.12.122-1`). `msg00938` follows up `7620a997e485`, not Advisory 28; `scsiback` is in Advisory 31, not 28/39/48. |
| 60 | `R4.4 not fixed` | **`R4.4 fixed partly`**: `qubes-vmm-xen-stubdom-linux` `main` (`4.4.0`, `33cfacf`) already ships **QEMU `11.1.3`** (verified CVE-2026-17516 and CVE-2026-17588 fixes present in `v11.1.3`), and `qubes-gui-agent-xen-hvm-stubdom` `main` (`4.4.0`, `e859d11`/`766724f`) fixes the GUI grant-page leak. Only Qubes-specific and still-unfixed QEMU bugs remain on R4.4. |

## Key confirmations

- **Item 3 (Qubes libxl mitigation):** Confirmed directly from `0612-libxl-Properly-suspend-stubdomains.patch` (`0610` on `main`), `0618` (`0616` on `main`), and `1003` plus `libxl_create.c` and `libxl_domain.c` that default R4.3 and R4.4 HVM qubes fail `domain_soft_reset_cb()`'s `rename(savefile, restorefile)` with `ENOENT` before `XS_INTRODUCE`, while `libxl__domain_destroy()` destroys the stub domain before the target domain dies. Grade `sec:low` for Qubes confirmed.
- **Items 1, 2, 4, 8, 9, 11, 17, 18, 19, 33, 34, 38, 39, 40, 43, 45, 46, 52, 55, 56:** Agreed on upstream status, R4.3/R4.4 status, and grade (also verified Linux `7.3.y` `7.3.9` directly for Items 39, 40, 43, 45, 46, 47, 48, 52, 54, which the original recheck could not fetch). Noted minor rationale wording fix on Item 40 (`sys-firewall` is trusted over client AppVMs, not "an untrusted qube") and repo detail on Item 55 (`qubes-windows-tools-4.3.0-1` is in `current-testing`; `current` has `4.2.2-1`).
- **Inventory:** All 34 lines of `inputs.txt` are covered. Missing from the 61 items are the non-lazy-FPU parts of `qubes-issues#11369`, `qubes-linux-kernel#1427` (provenance), 5 Xen/Linux-Xen bugs in Advisory 31 (`libxl_qmp`, `vchan-socket-proxy`, `get_paged_frame()`, `xen-pciback` disconnect, `xen-scsiback`), 3 bugs in Advisory 10, and 9 tracker-only Xen/stubdom/PV-dom0 proof folders (`hvm-s3-vioapic-dmop-hardening`, `4.22-guest-reachable-source-review` non-FRED bugs, `rdevel-4.22.0-releasedomain-watch`, `xenoprof-build-option`, `libxl-detach-desync-and-parsers`, `xen-efi-custom-dir`, `r43-kernel-6.6.44-{xsa,net-path}-audit`, `qubes-vmm-xen-unified`, `e820-acpi-nvs-s3`). Catch-all items 5, 54, 60, 36, 33, 20, and 42 merge distinct fix statuses or severities and should be split.

## Models used

| Step | Model |
|---|---|
| Independent source verification, Item 3 patch analysis, 10-item sample check, inventory audit, `REVIEW.md`, this summary | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`). Checked from this session's transcript (`PI_SESSION_FILE`): all assistant turns ran on `ai-gateway/gemini/gemini-4-neon`, with no refusal fallback and no subagents. |

## Notes on lane rules

- `skills loaded: none, 2026-12-21 UTC`. Read-only internal review; no code or public prose written, nothing posted, mailed, pushed, or queued in `JUDGE-QUEUE`.
- Scratch clones and downloaded pages lived under `/var/tmp/XEN-RECHECK-20261221-rev` on `aws2` and were deleted before completion.
