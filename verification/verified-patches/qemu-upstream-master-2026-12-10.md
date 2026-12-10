# Our QEMU stubdomain patches vs. upstream QEMU master (checked 10 Dec 2026)

**Bottom line.** Most of our QEMU patches are backports of fixes that upstream QEMU master already has. They need no upstream action. Five groups of our own changes are still missing from master. Four touch Xen code that QEMU flags as inside its security boundary: the `xen-hvm` dirty bitmap, the Xen map cache, the `xen-usb` (`qusb`) backend, and Xen PCI passthrough. None of the four has a guest-triggered reproduction on current master. The rest are in devices QEMU treats as ordinary bugs, or in Qubes-only code.

**Rule that blocks everything else.** QEMU forbids AI-written commit messages, cover letters, issue text and replies to reviewers. It also forbids automated posting. Every upstream step below must be taken, and written, by a human. This report is an internal working note, not text for QEMU maintainers.

## What was checked

| Item | Value |
|---|---|
| QEMU master tree | `7223ad1c9ba358d5ead37c5b536061dfe2b3257c` (committed 2026-12-08, `pull-ppc-for-11.2-rc4` merge), shallow clone `--depth=30` in `qemu/` |
| History for "is this commit in master?" | Full commit graph in `qemu-history.git` (tree-less) and `qemu-blobless.git` |
| Latest tags on master | `v11.1.0`, then `v11.2.0-rc0` … `rc3` (rc4 pull in progress) |
| Security process page | `https://www.qemu.org/contribute/security-process/` (saved as `security-process.html` / `.txt`) |
| Our patches | Read-only copies of `xen-qemu/11326a..d`, `saturation/s2-qemu-stubdom/`, `post-saturation/p3-qemu-902/` in `inputs/` (identical to the tracker copies, `sha256sum -c` clean) |
| Raw evidence | `upstream-sha-check.txt` (59 p3 `Upstream:` SHAs), `s2-sha-check.txt` (23 s2 SHAs), `file-history-1.txt`, `master-evidence.txt` (grep lines from master), `maintainer-sections.txt` |

Evidence type: initial **source comparison** against master, followed on 10 December 2026 by **full `--enable-xen --enable-libusb --enable-werror --enable-asan --enable-ubsan` builds of QEMU `master` `7223ad1c9ba3` and compiled-object ASan/UBSan pre/post verification (`8/8` pre-fix FAIL -> `8/8` post-fix PASS in [Trace 50](../../traces/50-qemu-master-xen-usb-hvm-mapcache-asan-ubsan.txt); unit suite `105/105` OK; clean `CC0-1.0` diffs in [`patches/verified/qemu-upstream-master/`](../../patches/verified/qemu-upstream-master/README.md); `hw/usb/xen-usb.c` reported to `security@xenproject.org` on 10 Dec 2026; not tested in a live Xen guest)**.

## 1. QEMU's upstream rules (as of this master tree)

### Security boundary (`docs/system/security.rst`, root `AGENTS.md`)

- **Accelerator and machine.** Security support needs a hardware accelerator. The docs name KVM and HVF. The `xen` accelerator type is also flagged secure, and QEMU's `AGENTS.md` names "KVM and Xen". Supported x86 machine types are `microvm`, `xenfv`, `xenpv`, `xenpvh`, `pc` and `q35`. `xenfv-4.2` is declared with `DEFINE_SECURE_PC_MACHINE`. TCG is never a security boundary.
- **Per-type flag decides CVE eligibility.** "Only those [machine, accelerator and device types] annotated with the 'secure' flag will be eligible for CVE assignment." So `lsi53c895a` isn't excluded by name in `security.rst`. It's excluded because its type has no `.secure` flag. These annotations (`46b1d31d76` for Xen, `75cad51ead` for USB) are not in `v11.1.0`; they first ship in `v11.2.0`.
- **Scope rules that matter here:**
  - An `assert`/`abort` that needs guest kernel (root) privileges is "self inflicted denial of service", which is hardening only.
  - Unbounded memory use, degraded device behaviour from a privileged guest, nested-virt, migration-stream and uninitialised-stack bugs are normally not security bugs.
  - "Low severity" issues are routine bugs.
- **Untrusted inputs** include the guest and passthrough devices (PCI, USB).

`.secure` status of the types our patches touch:

| Flagged secure (inside boundary) | **Not** flagged (ordinary bugs) |
|---|---|
| `xen` accel, `xenfv` machine, `xen-platform`, `xen-pci-passthrough`, Xen legacy backends (`qusb`, …), `xen-disk`/`xen-cdrom` | `lsi53c895a`, `lsi53c810` |
| `VGA` (std VGA), `secondary-vga` | `cirrus-vga` |
| `piix3-ide`, `piix4-ide`, `ide-hd`, `ide-cd` | `usb-uas` |
| `qemu-xhci`, `nec-usb-xhci`, `usb-host`, `usb-tablet`/`-mouse`/`-kbd` | `usb-ehci`, `ich9-usb-ehci*`, `piix3-usb-uhci` (UHCI) |
| `scsi-hd`, `scsi-cd`, `rtl8139`, `e1000`, `e1000e`, `intel-hda`, `hda-*`, `mc146818rtc` | `i8257` DMA |

### How to report (`qemu.org/contribute/security-process`)

- Email reporting has been withdrawn. Report each potential issue as a **GitLab issue marked "confidential"** before submitting.
- Attachments on confidential issues are **not** confidential. All disclosures become public eventually.
- Put the key facts in the description. Attach individual files, not archives.
- Out-of-boundary reports get switched to public bugs. In-boundary ones get a lightweight triage that aims to merge a fix to master fast.
- Reporters are encouraged to propose patches. Maintainers add `Fixes: CVE-…` and `Resolves: <issue URL>` trailers, then remove the confidential flag when patches go to `qemu-devel`.
- **No arbitrary embargoes.** Findings from automated or AI tools are assumed likely to be rediscovered soon.
- `docs/devel/secure-coding-practices.rst` still links the old wiki "SecurityProcess" page. The qemu.org page is the current one.
- Non-security bugs go to normal public GitLab issues or patches to `qemu-devel@nongnu.org`. Add `Cc: qemu-stable@nongnu.org` when a fix suits the stable branches.

### Sign-off (DCO, `docs/devel/code-provenance.rst`)

- `Signed-off-by:` is mandatory on every commit.
- **A legal name is NOT required.** It is "the identity you choose to be known by in the community, but should not be anonymous, nor misrepresent whom you are." This corrects the premise in our task brief.
- The sign-off should match the commit `Author`. Every co-author signs off in order of authorship.

### AI-generated content (`docs/devel/llm-usage.rst`, root `AGENTS.md`)

- **Must be written by humans:** commit messages, cover letters, replies to reviewers, and issue descriptions and comments.
  - One exception: verbatim output of fuzzers or LLM defect-detection tools may go in an issue, but a human must review it, create the issue and do all the talking.
  - Light copy editing is allowed.
- **No automated posting.** Agents must not post to the mailing list, create or edit GitLab issues, or comment on issues or commits. No official project agent exists.
- **Code volume.**
  - Small LLM-assisted bugfixes (rule of thumb under 10 lines) are allowed with disclosure.
  - LLM help with tests, adaptations and boilerplate is generally allowed, with disclosure.
  - "Large, heavily LLM-assisted contributions where LLMs write large parts of functional code are currently not allowed."
  - LLM-created work faces a higher testing bar.
- **Disclosure trailer.** Use `AI-used-for: code|tests|docs` placed **before** `Signed-off-by`. QEMU does **not** accept `Co-authored-by`, `Assisted-by` or `Generated-by` trailers for AI. Do not name the model or tool.
- The human must understand and explain the change and its design choices. Violations can be treated as code-of-conduct breaches.

**Our patches fail these rules as written.**
- 27 of 28 are authored by the pseudonym "Qubes Security Lab" or by an AI account.
- None of our own patches carries a `Signed-off-by`. The one exception is the upstream cherry-pick `0016`.
- All carry `Co-authored-by: sisyphus-dev-ai`.
- Their commit messages are AI-written.

None of them can be sent upstream as they are.

## 2. Matrix

### 2a. Already fixed in QEMU master (no upstream action)

All 59 `Upstream:` SHAs in p3 and all 23 cited in s2 are ancestors of master. "11.2" means after `v11.1.0`, which is currently in the `v11.2.0-rc` series.

| Our patch | Upstream commit(s) in master (first release) | CVE named in upstream commit |
|---|---|---|
| p3 `0001` std VGA panning_buf | `95687639e647` (11.1) | CVE-2026-17516 |
| p3 `0002` std VGA text-mode OOB | `418396be8013` (11.2) | CVE-2026-77913 |
| p3 `0003` std VGA surface size | `35164929cfa3` (11.2) | CVE-2026-77913, CVE-2026-97889 |
| p3 `0004` console/VGA | `7e078153c7a8` (11.2). The rest is Qubes GUI only, see 2c | – |
| p3 `0005` usb core | `68809288c7e5`, `a525551d86ae` (11.1) | – |
| p3 `0006` xHCI | `8b604732242e` (11.2), `92abc3c51ebb` (11.1), `aca4967567aa` (10.1), `bb5b7fced6b5` (10.0) | – |
| p3 `0007` EHCI/usb-host, upstream part | `2b2a0e4f465a`, `911788a27918`, `e1b7f5e2a671` (11.2) | – |
| p3 `0008` usb-uas, upstream part | `b7520c9a5912` (11.1), `15700a66ecb5` (11.2) | – |
| p3 `0009` lsi53c895a | `1ca38f84e194`, `64807c84e83f`, `7c7aaaa342b5`, `d459131ff590` (11.0), `5297a0fc6531` (11.1) | – |
| p3 `0010` scsi-disk | `d149a11c6c82`, `e2da3d92744d` (11.1), `0f410adf6b0d`, `d30254aec931` (11.2) | – |
| p3 `0011` IDE/ATAPI | `59c1d3113668` (11.0), `443e02410695`, `9b899ddb2706` (11.1), `1332990194b5`, `f2a3eb6bcf80` (11.2) | – |
| p3 `0012` cirrus | `27d14251b904`, `aefeecb413a8` (11.1) | – |
| p3 `0013` audio/HDA | `626b39006d2f`, `f27206ceedbe` (9.2), `5ddd6c8dc849` (10.1), `cb1e8c18df62` (11.0) | – |
| p3 `0014` i8257/RTC/PCI | `42e2a7a0ab23` (10.0), `03071f99a3e1`, `4b6c088c88cc`, `c7209c567181` (11.1) | – |
| p3 `0015` + `0016` net padding | `f448e6d9cf0a`, `f996ee991c1f`, 8 `net/eth.c` commits (all 11.2) | CVE-2026-118490 |
| p3 `0017` Xen ioreq/mapcache/physmem | `337265dbf2c3`, `410b4d560dfa`, `596ccccdbfa1` (9.1), `a4b20f737cda` (10.1), `2dbaf58bbe78` (10.2), `bc1237db3472` (11.2) | – |
| p3 `0019` TRIM/drain deadlock | `34a67637767d`, `53074ba0330a`, `095c08a7ba68`, `c1c71a7e167f` (11.1) | – |
| s2 `04` xHCI + usb-host, upstream part | `4daeaa2fe0`, `5257259428`, `12d8ee9d53`, `cc479aa897`, `054ef33f67` (11.1); `f91b0544fe`, `cfa70f3a82`, `89e653b773`, `45684127cd`, `59cb510910`, `a86338565c`, `322894eed3` (11.2) | CVE-2026-16043, -17588, -111819 |
| s2 `05` net/audio/IDE/virtio-blk (whole patch) | `8e4649cac9`, `a01344d9d7` (10.2); `b1e73b2ddb`, `c257745248`, `aeea0c2804` (11.1); `59fc7b747d`, `f3a10c1c45`, `4ffa12178c`, `6c712a86f6`, `434b0d52dc`, `811ec415a6` (11.2) | CVE-2026-48914, -127233, -128868. CVE-2025-12464 is real (NVD / Red Hat: e1000 loopback short-frame overflow, fixed in 10.1.3), but upstream `a01344d9d7` cites GitLab #3043, not the CVE |
| 11326c, reentrant-unplug UAF (its main item) | `4862d2c951` "keep a reference to the device while SCRIPTS execute" (11.0), plus tag-byte clearing in `4494dec8c2` (11.1) | – |
| 11326d, usb-host interface-number bound (one item) | `e1b7f5e2a6` (11.2) | – |

### 2b. Still missing from QEMU master

"Boundary" = QEMU's own classification from section 1, not ours. "Evidence" = what our lab actually showed.

| Patch (still-missing part) | Master file / state | Boundary | Our evidence | Proposed upstream route (human decides) |
|---|---|---|---|---|
| **11326a** `xen-hvm` dirty bitmap: buffer sized once for the first section; start-only physmap match; dirtying from offset 0 | `hw/i386/xen/xen-hvm.c` unchanged in these spots | **Inside**: `xenfv` machine, `xen` accel | Source-extracted unit harness with a stubbed `xen_track_dirty_vram()`. ASan heap overflow before the fix, clean after. **No guest-triggered run**, not on master, not on Xen | First show a guest can cause a second, larger sync. If yes: confidential GitLab issue. If no: public hardening patch |
| **11326b** `xen-mapcache`: match by `(paddr_index, size)` without a `vaddr_base` check; invalidation walks only the bucket head; replace does not rebucket | `hw/xen/xen-mapcache.c` unchanged in these spots (`a4b20f737cda` fixed a different chain bug) | **Inside** (Xen machine path) | Source-extracted unit harness (wrong address returned before, correct after). **No guest-triggered run** | Same as 11326a. The patch is about 124 changed lines, so it is too large to send as LLM-written code. A human must redesign it |
| **s2 `03`** `xen-usb` (`qusb`): 16-bit frontend `wValue` indexes `addr_table[128]`; pipe port 0 indexes `ports[-1]` | `hw/usb/xen-usb.c` unchanged. Static reading shows an out-of-bounds pointer write from a PV USB frontend (guest kernel) | **Inside**: Xen legacy backends are flagged secure | **Static reading only.** Never run. Qubes never creates `qusb` (our coverage ledger: unreachable in Qubes) | Strongest upstream candidate. Reproduce on a Xen host with a `qusb` controller and current master under ASan first. If it reproduces: confidential GitLab issue with a small, human-written bounds fix |
| **11326d / s2 `03`** Xen PCI passthrough: MSI-X BIR not bounded; duplicate MSI/MSI-X capability; unbounded capability walk; `s->msi` not cleared; wrong `munmap` base; early-exit removal of `del_subregion` | `hw/xen/xen_pt*.c` unchanged in these spots | **Inside** type (`xen-pci-passthrough`). Input is the assigned **physical device**, listed as untrusted | Unit harness (UAF before, clean after). Needs a malicious or broken device at realize time | Likely low severity. Ask maintainers via a public patch unless a human finds a guest-only trigger |
| **11326d** PCIe v1 `linkctrl`/`devctrl2` init overwrites `XEN_PT_INVALID_REG` | `hw/xen/xen_pt_config_init.c` | Functional bug | Code reading | Plain public patch |
| **s2 `03`** `xen-block` dataplane `sector_number * sector_size` not overflow-checked | `hw/block/dataplane/xen-block.c` | Inside type, but the block layer rejects `offset < 0` (`block/block-backend.c`), so no memory-safety effect is expected (not run) | Code reading | Public hardening patch, or drop |
| **s2 `03`** legacy-backend gnttab handle leak, `xen_pvdev` cleanup, `xen-host-pci-device` short read returns 0 | `hw/xen/*` | Not guest-triggered (toolstack and host sysfs) | Code reading | Public cleanup patch, low priority |
| **p3 `0018`** `piix3-ide`: `bmdma_reset()` leaves `dma_cb` armed; `ide_cancel_dma_sync()` orphans only one drive's requests; `abort()` in `ide_dma_cb()`; CHS divide by zero | `hw/ide/core.c`, `hw/ide/pci.c` unchanged in these spots | Type inside, but the effect is assert/abort/SIGFPE/leak from guest **kernel** port I/O, so **hardening, not security** | qtest scenarios on the 9.0.2 tree with LeakSanitizer. Not re-run on master | Public bug and patch to `qemu-block` (IDE is "Odd Fixes"). Large and LLM-heavy, so a human must re-derive and split it |
| **p3 `0020`, p3 `0008` extras, s2 `04` extras** `usb-uas` guest-triggerable asserts (cancel of an orphaned data packet, stale `data_async`, task `tag > 16` hits `assert(st->stream <= UAS_MAX_STREAMS)`, duplicate status/data packets) | `hw/usb/dev-uas.c` | **Outside**: `usb-uas` has no `.secure` flag | qtest on 9.0.2 | Public GitLab bugs. The USB subsystem is **Orphan**, so expect slow review. `0020` is only 2 lines, so it qualifies as a small disclosed fix |
| **p3 `0007` extra** EHCI: return to `EST_ACTIVE` after a failed descriptor fetch | `hw/usb/hcd-ehci.c` (master resets the HC when `again < 0`; whether it still asserts is **not verified on master**) | **Outside**: `usb-ehci` has no `.secure` flag | qtest on 9.0.2 | Re-test on master before doing anything |
| **11326c rest** `lsi53c895a` MSGOUT `dbc` underflow, `assert(s->current == NULL)`, exit-time request cleanup | `hw/scsi/lsi53c895a.c` | **Outside**: `lsi53c895a` has no `.secure` flag | Unit harness on 9.0.2 | Public patch to the SCSI maintainers, after rebasing on the reworked master code |
| **s2 `04` extras** usb-host `actual_length` / `speed_map` / port-path clamps | `hw/usb/host-libusb.c` | The values come from host libusb, not the guest | Code reading | Optional hardening, or drop |

### 2c. Qubes-only (not QEMU upstream)

- s2 `01c` and the Qubes GUI part of p3 `0004` touch the Qubes `ui/gui-agent` surface hooks.
- s2 `01`/`01b`, `02`/`02b` and `11326e` live in Qubes repositories.

These go to Qubes, not QEMU.

## 3. Upstream action plan (rule-compliant)

0. **A human owns every step.** An agent may research, test and draft code privately. It must not file issues, post to `qemu-devel`, or write the commit messages, issue text or replies. Anything drafted for maintainers must be marked "draft – rewrite by a human before sending".
1. **Re-check freshness on the day.** Master moves fast. Sixteen of the upstream fixes cited above were authored between 30 Oct and 24 Nov 2026. Re-run `git merge-base --is-ancestor` and the grep lines in `master-evidence.txt` before acting.
2. **Inside-boundary candidates (11326a, 11326b, xen-usb `qusb`): reproduce first.**
   - Build current master with `--enable-asan`. Run it as a real Xen `xenfv` device model, with a `qusb` controller for xen-usb. Drive the bug from the guest.
   - If it reproduces, a human files **one confidential GitLab issue per bug**.
     - Write the description by hand. Include the verbatim ASan output. Attach plain files only, no archives.
     - Propose a small fix written by a human. Disclose any AI help with an `AI-used-for:` trailer.
     - Say plainly that our 9.0.2 patches are **already public** in the `qubes-os-security-lab` GitHub repository, so there's nothing to embargo.
   - If it doesn't reproduce from a guest, send it as a normal public hardening patch, or drop it.
3. **Outside-boundary and hardening items (lsi53c895a, usb-uas, EHCI, IDE asserts, xen_pt, xen-block, backend leaks).**
   - Use public GitLab issues or patches to `qemu-devel`, Cc the subsystem list from `maintainer-sections.txt`, and Cc `qemu-stable` where it fits.
   - Send **one small series at a time**. Each needs a qtest reproducer and passing `scripts/checkpatch.pl`.
   - USB is **Orphan** and IDE is "Odd Fixes". Don't flood them.
4. **Fix identity and trailers before anything leaves the lab.**
   - Use a real, non-anonymous author identity, with a matching `Signed-off-by` from each human author.
   - Remove `Co-authored-by: sisyphus-dev-ai`.
   - Add `AI-used-for: code` (or `tests`) only where AI wrote patch content.
   - Don't name any model.
5. **Large patches (11326b at about 124 lines, p3 `0018`) can't go upstream as LLM-written code.** A human must understand them, redesign them and split them. Our lab tests can guide that work, but the patches themselves can't be submitted.
6. **Qubes side (separate channel).** Everything in 2a is fixed upstream. The Qubes action is to rebase the stubdomain QEMU (currently 9.0.2), or keep backporting downstream. This report did not check the current `qubes-vmm-xen-stubdom-linux` branch.

## 4. Decisions left to the human

- **11326a/b:** spend Xen-lab time proving guest reachability, or send them as public hardening and accept that a maintainer may later reclassify them?
- **xen-usb:** confidential issue now, citing static analysis and saying the patch is already public, or reproduce on Xen first? QEMU says "err on the side of caution" (confidential) when unsure. Our own lab rule requires a demonstration before claiming a vulnerability.
- **Out-of-boundary asserts:** upstream them at all, given the orphaned USB subsystem? `0020` (2 lines) is the cheapest candidate.

## 5. Limits of this report

- This is a source comparison only. No patch was built, applied or tested against master. No Xen or guest run was done.
- "Inside boundary" means QEMU's type flags put the code in scope. It does **not** mean a vulnerability was shown. None of the four inside-boundary items has a guest-triggered reproduction.
- The EHCI recovery item and the remaining lsi53c895a items were not re-checked against master's reworked code in detail.
