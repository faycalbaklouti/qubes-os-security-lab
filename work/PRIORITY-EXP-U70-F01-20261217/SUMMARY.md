# PRIORITY-EXP-U70-F01-20261217: Independent Priority and Routing Judgment for `EXP-U70-F01`

**Verdict:** `kind=sec:low`, `route=submit-now` (one short `[sec:low]` issue on `QubesOS/qubes-issues`; no PR on the force-pushed `QubesOS/linux-next` branch; keep non-security `EXP-U70-F02` and `EXP-U70-ver-NEW-01` tracker-only).

**Scope compliance:** No code was edited, no upstream issue/PR/comment/mail was sent, and no tracker or `JUDGE-QUEUE` file was modified.

---

## 1. Four Security Grounds (Qubes OS Threat Model & Rule 7b)

Directly verified against `QubesOS/linux-next` `qubes-dev` (`3d13cb0c61f3`, commit `625da9654a880f28b755dded0c7f68cdd3e66c40` at `drivers/xen/privcmd.c:815,836,1227-1240,1266-1305` and `arch/x86/xen/mmu_pv.c:2550-2564`), both `EXP-U70` (Claude Opus 5.5) and `EXP-U70-ver` (Gemini 4 Neon/Carbon) live 3-arm Xen runs, and the factual audit in `EXP-U70-VER-README`:

1. **Attacker and what they control:** A compromised PVH guest qube with a VirtIO-GPU device attached through `qubes-vhost-frontend` running in PV dom0. The guest controls all MMIO writes to its registered virtio-mmio register window (including arbitrary 32/64-bit `ioreq->data`, register offsets, access size, and timing), which Xen writes into the guest's shared `struct shared_iopage` ioreq page. Dom0's `qubes-vhost-frontend` invokes `IOCTL_PRIVCMD_MMAP_RESOURCE` and `IOCTL_PRIVCMD_IOEVENTFD` automatically during normal device setup (`XenMmio::new`); this is **not** a dom0-self-inflicted misuse of `/dev/xen/privcmd`.
2. **Boundary crossed:** Guest qube -> **PV dom0 kernel memory** (page-level memory isolation in `init_mm`'s linear direct map). In PV mode, `XENMEM_acquire_resource` returns **machine frame numbers (MFNs)**, not dom0 PFNs. Commit `625da9654a88` stores `pfns[0]` in `vma->vm_pgoff` (`drivers/xen/privcmd.c:836`) and then passes it directly to `pfn_to_kaddr(pfn)` inside `alloc_ioreq()` (`drivers/xen/privcmd.c:1286-1301`), calling `xen_remap_domain_mfn_array_kernel((unsigned long)pfn_to_kaddr(pfn), &pfn, 1, &err, PAGE_KERNEL, ioeventfd->dom)`. That rewrites dom0's `init_mm` direct-map PTE for dom0 RAM page `pfn == mfn` to point at the guest's ioreq page MFN while dom0's `p2m[mfn]` still maps that PFN to dom0's original RAM frame `M_orig`. `ioreq_free()` (`drivers/xen/privcmd.c:1227-1240`) never clears the foreign PTE.
3. **Precondition and reachability:**
   - **Today (shipped Qubes OS):** Zero shipped users are affected. Commit `625da9654a88` exists only on `QubesOS/linux-next` `qubes-dev` (`3d13cb0c61f3`, rebased `2026-12-14`), not in `QubesOS/qubes-linux-kernel` (`main` 7.3.9, `stable-6.18`, `stable-6.12`) or any shipped R4.3.2 kernel (`config-qubes:154` and `perf3bm` `/boot/config-6.18.66-2.qubes.fc41.x86_64` all have `# CONFIG_XEN_VIRTIO is not set`, so `CONFIG_XEN_PRIVCMD_EVENTFD` is not even compiled). Published `QubesOS/qubes-vhost-frontend` (`xenbus` `2df70bc`) and `QubesOS/qubes-virtgpu-host` (`main` `b81683f`) also cannot yet interoperate (both READMEs carry *"This is NOT used in Qubes YET"*).
   - **Once R4.4 VirtIO-GPU ships/previews:** The precondition is **reachable and realistic**, not unreachable:
     - Qubes OS dom0 runs as PV on x86-64 by default; Val Packett specifically authored `625da9654a88` (`"xen/privcmd: fix ioeventfd crash under PV domain"`) to run the virtio backend in PV dom0; `qubes-vhost-frontend`'s README provisioning script sets `backend-id 0` (dom0); and Val's comment on `QubesOS/qubes-issues#8552` (`2026-10-28`) states `"explicitly granted to dom0(/domGPU in the future)"`.
     - The direct-map RAM collision hits a valid dom0 RAM page whenever Xen allocates the guest's ioreq page from an MFN below dom0's `max_pfn`. On lightly loaded large-RAM dev hosts Xen allocates top-down above dom0's `max_pfn`, but under normal multi-qube memory load on real hardware (reproduced in the 8 GiB nested Xen lab with a single 256 MiB filler guest) Xen allocates MFNs below dom0's `max_pfn`.
     - Even when the MFN lands above dom0's `max_pfn`, the missing unmap in `ioreq_free()` (permanent stale foreign PTE + dying `(null)` domain) and the in-place `vma->vm_pgoff = pfns[0]` corruption of `/dev/xen/privcmd`'s shared `mapping->i_mmap` interval tree trigger unconditionally on every PV setup.
4. **Demonstrated effect (and limits):**
   - **Demonstrated live (two independent model families, 3 fresh boots `stock`/`fixed`/`reverted` on nested Xen `4.19.6-9.fc41`, `KSM=0`):**
     - Dom0's `init_mm` direct-map PTE for valid dom0 RAM PFN `0x1b02ef`/`0x1b02ee` (`p2m=0x16766b`/`0x16766a`) was silently overwritten to point at the guest's ioreq page MFN (`marker_at=3200`).
     - Dom0's `clear_page()` wrote zeros into the guest's ioreq page (`MARKER_AFTER 0`) while returning `511/511` uncleared words of prior dom0 RAM (`0x4f4d30444c4f4c44` in `EXP-U70`, `0x5345435245544430` in `EXP-U70-ver`) to a freshly faulted dom0 userspace anonymous page, breaking kernel page-zeroing isolation in dom0.
     - Guest MMIO request header words appeared inside dom0's aliased kernel direct-map RAM page (`addr=0x200000050` in `EXP-U70` arm 3; `struct ioreq` words + `marker_at=3200` in `EXP-U70-ver` arms 1 & 3). *(Correction noted from `EXP-U70-VER-README`: `EXP-U70-ver`'s `targeted-stock-run1.log` proved only that userspace served the `0xdeadc0de` write while the alias existed, not that `0xdeadc0de` was dumped from the aliased page, and verifier arms 1 & 3 had `KICKS_RECEIVED 0 of 3`; the alias, uncleared page, and dying domain reproduced regardless.)*
     - After deassign, server destroy, and `xl destroy`, the foreign PTE persisted (`mismatches=1`) and every destroyed guest remained stuck as a dying `(null)` domain (`--p--d`).
     - In the same commit (`drivers/xen/privcmd.c:836`), `vma->vm_pgoff = pfns[0]` mutates the interval-tree key in place without `i_mmap_lock_write`, verified live to corrupt `/dev/xen/privcmd`'s shared `mapping->i_mmap` RB-tree (`order_violations=1 subtree_last_violations=1` in `targeted-stock-run2.log`; `subtree_last_violations=1` still present on `EXP-U70`'s prototype-fixed kernel).
   - **Source reading only (not run):** `alloc_ioreq()` (`drivers/xen/privcmd.c:1275-1286`) releases `mmap_write_unlock(mm)` before reading `vma->vm_private_data` and `vma->vm_pgoff` (dom0 same-process VMA UAF race against concurrent `munmap()`).
   - **Not demonstrated:** Guest choosing which dom0 PFN collides, dom0 privilege escalation/code execution, dom0-to-guest secret readout over MMIO, or end-to-end execution through the non-interoperating `qubes-vhost-frontend` + `qubes-virtgpu-host` pair.

**Trust boundary verdict:** **Yes.** Once `625da9654a88` ships in a PV dom0 kernel, normal device setup for an untrusted guest aliases a live dom0 kernel direct-map RAM page to the guest's ioreq page, breaking the core guest-to-dom0 memory isolation boundary (neither dom0-self-inflicted nor DoS-only).

---

## 2. Classification: `[sec:low]` (Not `[bug:low]` and Not `[sec:mid]`)

- **Why `sec` (not `bug`):** Under `~/.omo/agent/AGENTS.md` rule 7b (*"Kind follows demonstrated impact, not support status"*):
  > *"decide `sec` or `bug` only from the four grounds under the project's own threat model. Security support or a QSB, tracker folder or advisory placement, rarity and opt-in status never turn a demonstrated boundary break into `bug` (they only lower the priority)"*
  All four grounds are demonstrated live by two independent model families on real Xen 4.19.6-9, targeting the highest-trust boundary in Qubes OS (guest -> PV dom0 kernel memory), and the PV dom0 precondition is realistic in R4.4 because Val Packett explicitly wrote and actively rebases `625da9654a88` for PV dom0. Treating unreleased status as grounds to downgrade a demonstrated guest-to-dom0 memory-aliasing break to `bug` directly contradicts rule 7b.
- **Why `low` (not `mid`):** Zero shipped Qubes OS users (R4.3.2 or R4.4 packages) are affected today (`CONFIG_XEN_VIRTIO` is off in all `qubes-linux-kernel` configs, and the userspace components do not interoperate yet); VirtIO-GPU is an opt-in future preview; hitting a valid dom0 RAM page requires the ioreq MFN to fall below dom0's `max_pfn` (not guest-chosen); and no dom0 takeover or secret exfiltration was shown.
- **Why `EXP-U35-F01`'s `bug:low` label does not force `bug:low` here:** `EXP-U35-ver` classified `EXP-U35-F01` on 14 Dec before the 14–16 Dec rule-7b sweep standardized kind classification, and `EXP-U35-F01` targeted the unprivileged `qubes-virtgpu-host` userspace prototype (untouched since Aug 2026, README explicitly noting sandboxing/inlining is still pending) rather than PV dom0 kernel memory.

---

## 3. Routing Decision: Option 1 (`submit-now`)

**Recommendation:** **Option 1 (`submit-now`)** — file **one short `[sec:low]` issue on `QubesOS/qubes-issues`** (once the Claude writer update, proof publication, and submission council finish). Do **not** open a PR on `QubesOS/linux-next`, and do **not** file separate issues for non-security `EXP-U70-F02` or `EXP-U70-ver-NEW-01`.

### Why Option 1 (`submit-now`) beats Option 2 (`tracker-until-r44-preview`)

1. **Silent dom0 corruption in a 13-month-old `Signed-off-by:` commit slated to ship and go upstream:**
   - Unlike `EXP-U35-F01` (where `qubes-virtgpu-host` hits an immediate `SIGSEGV` (`EXIT_CODE=139`) on the very first real Xen grant reply — making it impossible to ship silently in a working preview) and `N3v` (availability panics on a Rust branch Val was fixing daily), commit `625da9654a88` was authored **2025-11-26** with `Signed-off-by: Val Packett <val@invisiblethingslab.com>` and **no `[XXX]` WIP marker**, was freshly rebased onto `next-20261214` on **2026-12-14**, and `qubes-vhost-frontend`'s README states *"The corresponding Linux changes are not upstream yet!! Patches will be sent soon."*
   - On a lightly loaded dev workstation with ample free high RAM, Xen allocates the guest's ioreq page above dom0's `max_pfn`, so `pfn_to_kaddr(mfn)` writes an unused direct-map slot, kicks work (`3 of 3`), and `CONFIG_DEBUG_VM_RB` prints nothing for the corrupted `mapping->i_mmap` tree. The commit looks "working" to its author and can easily ship into the R4.4 technical preview (or go out to `xen-devel`/LKML) unless reported now.
   - Waiting to "re-check at first R4.4 preview" also risks never delivering the report before the audit winds down, leaving preview testers' PV dom0 kernels exposed to silent direct-map corruption under memory pressure.
2. **Matches marmarek's steer, rule 7b, and audit precedent:**
   - marmarek's `qubes-devel` steer (`AGENTS.md` rule 7g) explicitly exempts security issues (*"Ofc this criteria does not apply to security issues if you find any"*).
   - The user's 13–14 Dec standing rules stop non-security submissions while prioritizing delivery of verified security findings.
   - Across `SUBMISSION-GAP-20261217/TABLE.md`, other confirmed `[sec:low]` findings on unreleased, opt-in, or tech-preview paths (`EXP-U41-01` on open PR `qubes-core-admin#1013`, `EXP-U56-F01` and `EXP-U71-F02` on Xen FRED tech preview, `EXP-U48-01` on upstream `fwupd`, `qi-11386` on unpublished R4.3 Gentoo template) are routed upstream rather than held indefinitely in the tracker.
3. **Target repository and noise control:**
   - **Target:** `QubesOS/qubes-issues` is the only valid issue tracker (`QubesOS/linux-next`, `QubesOS/qubes-linux-kernel`, and `QubesOS/qubes-vhost-frontend` all have `has_issues: False`; upstream Linux does not carry commit `625da9654a88`).
   - **Template & triage courtesy:** Use GraphQL `createIssue` with `"Minor bug report (Markdown template)"` (`P: minor`, matching `[sec:low]` as on `QubesOS/qubes-issues#11413`), state explicitly in line 1 that this affects only unreleased `QubesOS/linux-next` `qubes-dev` (`625da9654a88`, zero shipped releases), and include `Related to #8552` under Additional information (without posting noise on `#8552` itself) so maintainers can assign `C: GPU acceleration` / ping `@valpackett` in seconds with zero R4.3 urgency.
   - **No PR:** Do not open a PR against `QubesOS/linux-next` `qubes-dev` (it is a force-pushed/rebased `linux-next` tree, and `EXP-U70`'s prototype diff still leaves `vma->vm_pgoff = pfns[0]` unfixed). State the fix direction briefly in Additional information (map at an unpopulated page via `xen_alloc_unpopulated_pages()`, unmap in `ioreq_free()`, read VMA fields before `mmap_write_unlock()`, and remove `vma->vm_pgoff = pfns[0]` by resolving the MFN via `follow_pte()` under `mmap_read_lock` or storing it in `vm_private_data`).
   - **No scope creep:** Keep non-security `EXP-U70-F02` (`vring_transport_features` / `vdpa.c:556`) and `EXP-U70-ver-NEW-01` (`1abce737b99d` `[XXX]` gntdev `int << PAGE_SHIFT` overflow) strictly **tracker-only** under the 14 Dec non-security stop and `qubes-description-quality` D3.8 (one actionable problem per issue).

### Remaining Pre-Submission Gates Before `post_apply.py`

(`EXP-U70-VER-README` already cleared the missing verifier README hold on 2026-12-17 15:18Z.) Before posting:
1. Run a Claude writer lane (`claude-fable-5-1` or `claude-opus-5-5`, never Gemini) to update `EXP-U70/finding-01/bug-report.md` so it: (a) folds in the live-verified `mapping->i_mmap` RB-tree corruption at `drivers/xen/privcmd.c:836` (`vma->vm_pgoff = pfns[0]`) and notes the clean fix direction; (b) avoids the two overclaims `EXP-U70-VER-README` caught (do not claim `0xdeadc0de` was logged inside the aliased dom0 page in `EXP-U70-ver` or that all verifier arms received 3/3 kicks); (c) updates the disclosure sentence to cover both finder (`Claude Opus 5.5`) and verifier (`Gemini 4 Neon` / `Gemini 4 Carbon`) plus writer/critic models; and (d) links the published proof README(s).
2. Publish the proof folder(s) via `publish_and_push.py` and replace `PROOF_URL`.
3. Pass `council.py` (clean round) and `style-check --kind issue --repo QubesOS/qubes-issues` (0 FAIL).

---

## Models Used and Hosts

| Step | Model |
|---|---|
| Evidence review (code inspection of `625da9654a88` in `drivers/xen/privcmd.c` & `arch/x86/xen/mmu_pv.c`, `EXP-U70`, `EXP-U70-ver`, `EXP-U70-VER-README`, `EXP-U35-ver`, `N3v`, `TABLE.md`, `OPEN.md`, `AGENTS.md`, `qubes-description-quality`, GitHub repo metadata) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, non-Claude family, no refusal fallback) |
| Priority, kind, and routing verdict (`SUMMARY.md`, `STATUS`) | Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`, reasoning `xhigh`, non-Claude family, no refusal fallback) |

| Host | Role | `boot_id` |
|---|---|---|
| `aws2` (`qubes-lab-aws2`) | lane host | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` |
| `aws` (`ip-10-77-1-179`) | read-only evidence & git inspection; canonical output dir `/srv/qubes-lab/runs/completion-20261212/PRIORITY-EXP-U70-F01-20261217/` | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` |
