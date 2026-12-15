# EXP-U60 Summary: 15 December 2026 Xen Advisories (XSA-533, 534, 536-541), #11325 Check, Kernel 7.3.9 Revert Check, and EXP-U16-01 Recheck

Checked: **2026-12-15 12:45 UTC** (post-12:00 UTC public release). Read-only source, patch-apply, yum metadata, Qubes security page, bare-metal `perf3bm`, and `aws4` R4.4 base image audit. No exploit run, no public post, no PR or issue queued.

## 1. Orchestrator Delta Check: `qubes-linux-kernel` 7.3.9 XSA-544 and XSA-546 Reverts — SAFE (No Fix Missing)

**No regression: all four December Linux Xen fixes (XSA-544, XSA-545, XSA-546, XSA-547) are included upstream in Linux `v7.3.9`, `v6.18.68`, and `v6.12.122`.**

Marek's reverts of `Apply XSA-544 patches` and `Apply XSA-546 patch` on `qubes-linux-kernel` `main` (`18a5b15`, `0e2a15b`, merged in `869282a` on `7.3.9-1`), `stable-6.18` (`3c5360d`, `ada3d61`, merged in `bca48be` on `6.18.68-1`), and `stable-6.12` (`7a05b74`, `5d1d6b9`, merged in `5c1ab40` on `6.12.122-1`) remove redundant downstream patches cleanly. Every patch file from XSA-544 through XSA-547 reverse-applies cleanly (`git apply --cached --check -R` -> `REVERSE-OK`) on all three upstream tags (full trace in `evidence/linux-739-xsa544-547.txt`):

| Upstream Linux tag | Commit | XSA-544 1/2 (`xen/events`) | XSA-544 2/2 (`xen/blkback`) | XSA-545 (`xen/pciback`) | XSA-546 (`xen-netback` mcast) | XSA-547 (`xen-netback` hash) |
|---|---|---|---|---|---|---|
| `v7.3.9` (`main`) | `d88db0afbbce` | `5c1bc78775` (REVERSE-OK) | `17982623c0` (REVERSE-OK) | `6e96eea17a` (REVERSE-OK) | `5b8278bd00` (REVERSE-OK) | `3aa9fd6ae6` (REVERSE-OK) |
| `v6.18.68` (`stable-6.18`) | `a3c82e3f4eda` | `32f2d674c0` (REVERSE-OK) | `2f5d0c6f88` (REVERSE-OK) | `9c77dbde5e` (REVERSE-OK) | `9d9c2bcfca` (REVERSE-OK) | `b3ac1cb3df` (REVERSE-OK) |
| `v6.12.122` (`stable-6.12`) | `d55bde465369` | `16c47eb5ad` (REVERSE-OK) | `fe8d74082f` (REVERSE-OK) | `97fed5b967` (REVERSE-OK) | `74f80df37c` (REVERSE-OK) | `a030d0a7f5` (REVERSE-OK) |

## 2. Orchestrator Check for 12:30 UTC Re-check: `QubesOS/qubes-issues#11325` — NOT COVERED

**None of the eight advisories published on 15 December 2026 (XSA-533, 534, 536-541) covers `QubesOS/qubes-issues#11325`.**

All eight advisories, all 12 official patches, and all 15 new commits pushed to `xen.git` `origin/staging` between `8deb1ca947a0` and `217b999d4264` (`2026-12-15 12:16:41 UTC`) were checked (`evidence/xen-git-11325-check.txt`): zero commits touch `xen/arch/x86/hvm/ioreq.c` or `xen/common/ioreq.c`.

- **XSA-533** (`7676fb07b1`): userspace `tools/9pfsd/io.c` `memcpy` overlap. Unrelated to `ioreq`/P2M.
- **XSA-534** (`49aba11556`): 64-bit PV XPTI per-domain L3 isolation. Unrelated to HVM `ioreq`.
- **XSA-536** (`6bf3f89805`): Arm `tools/helpers/init-dom0less.c` Xenstore permissions. Unrelated.
- **XSA-537** (`1de334a3ef`): IOMMU IOTLB flush width in `xenmem_add_to_physmap()`. Does not touch `guest_remove_page()`, `ioreq.c`, or `hvm_add_ioreq_gfn()`; `#11325` re-inserts a freed legacy ioreq page into EPT/NPT and IOMMU via `hvm_add_ioreq_gfn()` -> `p2m_add_page()` after `XENMEM_decrease_reservation`.
- **XSA-538** (`366ad1900b`): upper-bit GFN bounds check in AMD NPT `p2m_pt_set_entry()`. `#11325` uses in-bounds legacy GFN `0xfeff0` and affects both Intel EPT and AMD NPT.
- **XSA-539** (`1c8c7a3039`): userspace `tools/libs/light/libxl_genid.c` mapping size. Unrelated.
- **XSA-540** (`d2cb35d1b1`): grant table v2 status frame lifetime in `xen/common/grant_table.c`. Unrelated to `ioreq.c`.
- **XSA-541** (`217b999d42`): Arm `xen/arch/arm/mm.c` grant unmap validation. Unrelated.

**Action for orchestrator:** keep `QubesOS/qubes-issues#11325` open (still unfixed on `xen.git` `staging` `217b999d4264`, `master` `3ddf525d3706`, and `stable-4.17`..`stable-4.22`). The 15 Dec embargo dependency on `JUDGE-QUEUE/items/XEN-11325-RFC.json` is cleared. (Note also that none of the eight advisories covers the other held Xen items referencing the 15 Dec embargo: MSI-X desc/entry races, `ioreq_server_alloc_pages`, `stime2tsc`, or `vpic`.)

## 3. Master Applicability, Package, and QSB Table (XSA-533, 534, 536-541)

None of the eight advisories names Linux drivers; all 12 official patch files target `project: "xen"`. Checked against `QubesOS/qubes-vmm-xen` `release4.3` (`9a0e6ec386ae`, Xen `4.19.6-7`), `main` (`9b0525df4bcc`, Xen `4.22.0-1`), `QubesOS/qubes-secpack` `main` (`808dbca88743`, latest QSB-129), `qubes-os.org/security/xsa/` (checked `12:44 UTC`), `yum.qubes-os.org` (`12:41 UTC`), bare-metal R4.3.2 `perf3bm`, and R4.4 base image `aws4:/srv/e2e/base/base-r44dev-20261214.qcow2`.

| Advisory | CVE | Affected Qubes OS configurations | R4.3 status (`release4.3` / yum) | R4.4 status (`main` / `rdevel`) | QSB / Qubes tracker | Covers `#11325`? |
|---|---|---|---|---|---|---|
| **XSA-537** | CVE-2026-119786 | **Affected in default Qubes OS (Intel VT-d including Shared EPT, and AMD-Vi).** Any HVM/PVH qube with PCI devices assigned (`sys-net`, `sys-usb` by default). No mitigation. | **Unpatched** (`4.19.6-5` current; `4.19.6-7` security-testing & current-testing) | **Unpatched** (`4.22.0-1.18` rdevel & R4.4 image) | **None yet** / not listed | No |
| **XSA-538** | CVE-2026-119787 | **Affected in default Qubes OS on AMD and Hygon hosts.** Any HVM/PVH qube (default qubes are PVH; `sys-net`/`sys-usb` are HVM with PCI passthrough). Intel hosts use EPT and are unaffected. No mitigation. | **Unpatched** (`4.19.6-5` current; `4.19.6-7` security-testing & current-testing) | **Unpatched** (`4.22.0-1.18` rdevel & R4.4 image) | **None yet** / not listed | No |
| XSA-534 | CVE-2026-142561 | **Rare / opt-in hardware only.** Meltdown-vulnerable Intel hosts with **> 5 TiB RAM** (`CONFIG_BIGMEM=n`, `CONFIG_DEBUG=n`) and XPTI active running 64-bit PV domains (HVM Linux stubdoms `<qube>-dm` and `virt_mode=pv` qubes). Hosts <= 5 TiB RAM, `RDCL_NO` CPUs, and AMD hosts are unaffected. | Unpatched (`4.19.6-5` / `4.19.6-7`) | Unpatched (`4.22.0-1.18`) | None yet / not listed | No |
| XSA-540 | CVE-2026-142560 | **Mitigated by default; opt-in override vulnerable.** Qubes patch `1015` sets `GNTTAB_MAX_VERSION=1` (matches `gnttab=max-ver:1`; live `perf3bm` reports `gnttab-v1` only). Exposed only if admin passes `gnttab=max-ver:2` on Xen cmdline. | Unpatched in code (10/11 hunks apply; mitigated by default via `1015`) | Unpatched in code (9/10 hunks apply; mitigated by default via `1015`) | None yet / not listed | No |
| XSA-533 | CVE-2026-119785 | **Not affected.** Requires C xenstore-stubdom live update via `xen-9pfsd` (Xen 4.21+); Qubes builds with `build_stubdom=0` and runs `/usr/sbin/xenstored` daemon in dom0. DoS-only. | Not applicable (no 4.19 upstream patch; `xen-9pfsd` unused) | Not applicable (`xen-9pfsd` unused) | None / not listed | No |
| XSA-536 | CVE-2026-119784 | **Not affected.** Arm `dom0less` only; Qubes is x86_64-only and does not package `init-dom0less`. | Not applicable | Not applicable | None / not listed | No |
| XSA-539 | CVE-2026-119788 | **Not affected in Qubes-managed qubes.** Requires `ms_vm_genid="generate"`; libvirt 10.5.0 (R4.3) and 12.8.0 (R4.4) disable `VIR_DOMAIN_CAPS_FEATURE_GENID` in `libxl`, and `qubes-core-admin`/`qubes-core-libvirt` never set it. | Unpatched in `xen-libs` (unreachable via Qubes/libvirt) | Unpatched in `xen-libs` (unreachable via Qubes/libvirt) | None / not listed | No |
| XSA-541 | CVE-2026-142562 | **Not affected.** Arm-only grant unmap; Qubes is x86_64-only. | Not applicable | Not applicable | None / not listed | No |

## 4. Ranked Gaps Recorded in `findings.json` (All Tracker-Only)

Per Qubes policy (`qubes-vmm-xen#229`, `#230`), Qubes applies upstream Xen advisories via its own packaging and QSB process; no PRs or issues are queued.

| ID | Advisory | Severity | Scope | Default / Opt-in | Evidence tier | Report |
|---|---|---|---|---|---|---|
| `EXP-U60-01` | XSA-537 (`CVE-2026-119786`) | high | R4.3 & R4.4 Xen (`xenmem_add_to_physmap`) | Default (Intel VT-d & AMD-Vi; `sys-net`, `sys-usb`) | Source/patch-apply + yum + bare-metal `perf3bm` (no exploit) | `finding-01/report.md` |
| `EXP-U60-02` | XSA-538 (`CVE-2026-119787`) | high | R4.3 & R4.4 Xen (`p2m_pt_set_entry`) | Default on AMD/Hygon (HVM & PVH qubes) | Source/patch-apply + yum (no exploit) | `finding-02/report.md` |
| `EXP-U60-03` | XSA-534 & XSA-540 | low | R4.3 & R4.4 Xen (XPTI L3 / grant v2) | Non-default (>5 TiB Intel RAM or `gnttab=max-ver:2`) | Source/hunk-apply + Xen config + bare-metal `perf3bm` (no exploit) | `finding-03/report.md` |

## 5. Recheck of `EXP-U16-01` on R4.4 `rdevel` (Duplicate of `EXP-U16-01` — Still Unfixed)

Re-checked `QubesOS/qubes-vmm-xen` `main` (`9b0525df4bcc`, unchanged since `2026-12-08`), `yum.qubes-os.org/rdevel/current-testing/host/fc41` (`2026-12-15 08:10 UTC`), and R4.4 base image `aws4:/srv/e2e/base/base-r44dev-20261214.qcow2` (`xen-hypervisor-4.22.0-1.18.fc41`, build-id `0996e8ad9f9b3b3cc52d4f59fe29404eec3576d5`).

- **All four earlier fixes (XSA-524, XSA-525, XSA-535, XSA-543) are still missing from `main` / `rdevel`** (all 8 SHA-256-verified patches forward-apply cleanly on `q-main` and `base-4.22.0`; trace in `evidence/u16-rdevel-recheck.txt`). Recorded as a status update on `EXP-U16-01` (not duplicated in `findings.json`).
- Including today's XSA-537 and XSA-538, R4.4 `rdevel` now lacks six default-config Qubes-affecting Xen security fixes (XSA-524, 525, 535, 543, 537, 538).
- **R4.3 `current` vs `security-testing` note:** `r4.3/current/dom0/fc41` (`2026-11-30`) still ships `xen-hypervisor-4.19.6-5.fc41` (`2026-11-17`) and `kernel-6.18.64-1`. QSB-125 (`4.19.6-6`, `2026-11-26`), QSB-126 (`4.19.6-7`, `2026-12-04`), and QSB-129 (`kernel-6.18.66-2`, `2026-12-11`) remain in `r4.3/security-testing` and `current-testing` only as of `2026-12-15 12:41 UTC`.

## 6. Clean Surfaces Audited (`covered-clean.md`)

- `qubes-linux-kernel` `7.3.9`, `6.18.68`, `6.12.122` upstream inclusion of XSA-544, 545, 546, and 547.
- XSA-533, XSA-536, XSA-539, and XSA-541 verified non-applicable to Qubes OS R4.3 and R4.4.
- XSA-534 (<= 5 TiB RAM / `RDCL_NO` / AMD) and XSA-540 (default `1015` patch `GNTTAB_MAX_VERSION=1`) verified mitigated/unaffected on default Qubes systems.
- Zero Linux drivers referenced in XSA-533, 534, 536-541.

## 7. `style-check` Results on Internal Finding Reports

Ran `~/.omo/agent/skills/qubes-description-quality/tools/style-check --kind issue` on `finding-01/report.md`, `finding-02/report.md`, and `finding-03/report.md` (`evidence/style-check-reports.txt`): **0 FAIL** on all three. Remaining `WARN` items answered:
- `finding-01/report.md` (2 `W11` warnings, line 21): each sentence pairs one branch name, its commit SHA, and the exact upstream patch filename required for deterministic verification.
- `finding-02/report.md` (1 `S11`, 1 `W11`, line 21): single verification sentence naming both branches with their exact commit SHAs.
- `finding-03/report.md` (3 `W11` warnings, lines 9 and 17): branch+SHA+patch filenames and the exact XSA-540 hunk verification count (`release4.3`, `main`, `gnttab_unpopulate_status_frames()`).

## 8. Model Record, Writer Handoff, and Verifier Independence Note

Measured directly from `attempt-1/out.jsonl` and `out.jsonl`:
- **Initial fetches, tree build, `x3b.py`, yum/perf3bm/libvirt/repo inspection (attempt-1, 26 `toolUse` turns before 12:22Z suspension):** `anthropic/claude-opus-5-5`.
- **Recovery, duplicate checks, Linux `v7.3.9`/`v6.18.68`/`v6.12.122` XSA-544/546 verification (attempt-2, 18 `toolUse` turns before provider refusal):** `openai/gpt-6.3-astra`.
- **Final source/hunk verification (XSA-533..541, XSA-540 hunk check, XSA-537 Shared EPT, XSA-538 AMD NPT, XSA-534 >5 TiB/stubdom, XSA-539 libvirt/qubes), post-12:00 UTC upstream git/Qubes tracker/yum refresh, Linux XSA-545/547 check, `#11325` `xen.git` `staging` check, `EXP-U16-01` 4-XSA recheck, and internal lane reports (attempt-2 refusal-fallback turn):** `ai-gateway/gemini/gemini-4-neon` (thinking xhigh).
- **Public prose handoff:** because Gemini completed the final turn, no user-facing tracker doc or `proof-for-publish/*/README.md` was written. If a public tracker note is desired, pass `PROSE-SPEC.md` and `evidence/` to a Claude Fable 5.1 / Opus 5.5 writer.
- **Verifier independence warning:** because `ai-gateway/gemini/gemini-4-neon` ran the refusal-fallback turn of `EXP-U60`, running `EXP-U60-ver` on Gemini would **not** be an independent model family; route `EXP-U60-ver` to an Anthropic or OpenAI model instead.
