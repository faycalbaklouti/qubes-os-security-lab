# EXP-U70 summary: R4.4 VirtIO-GPU stack, second pass (qubes-dev kernel patches, frontend xenbus delta)

The new kernel branch has one memory-safety bug that matters before R4.4 ships. On a PV backend such as dom0, commit `625da9654a88` maps the guest's ioreq page over one of dom0's own RAM pages and never removes the mapping. In a nested Xen 4.19.6-9 lab, dom0's kernel then wrote into the guest-owned page, a dom0 process received a page that had never been cleared, dom0 saw the guest's MMIO request bytes in its own page, and every destroyed guest stayed as a dying domain. A prototype fix removed all of it, and reverting it brought it back. The payload-pool feature added on 14 Dec can never be negotiated with the published code. The two grant-table tail-run fixes are correct: a harness built from the real mainline code reproduces the bug they fix, but no shipped Qubes kernel reaches it, and the privcmd ioeventfd race is not built into any shipped Qubes kernel either. The evtchn eventfd ioctl and the gntdev dma-buf changes held up under stress, apart from a DEBUG_VM warning in the new mmap. The published frontend and device server still cannot run together.

Nothing was posted, pushed, mailed or queued. No judge item was created: both findings are in unreleased code, and the brief routes those to a tracker note plus a prepared report for the developer.

## Findings

| # | Finding | Kind (suggested) | Component | Boundary | Default or opt-in | Evidence tier | Result | Route |
|---|---|---|---|---|---|---|---|---|
| 01 | privcmd ioeventfd on a PV backend maps the guest's ioreq page over a dom0 RAM page; the mapping is never removed; `vma` is read after `mmap_write_unlock()` | `sec:low` (page-level isolation break between a qube and dom0, demonstrated; no takeover shown; unreleased code). If the priority judge treats unreleased code as EXP-U35 F01 was treated, `bug` | linux-next `qubes-dev` `625da9654a88`, `drivers/xen/privcmd.c` | qube to dom0 kernel memory | unreleased R4.4 stack with the frontend in PV dom0; collision needs the ioreq page's machine frame number to be a dom0 RAM page number | nested lab, three arms for the alias and three for its consequence | stock and reverted: alias, uncleared page in dom0, guest page zeroed by dom0, dying domain; fixed: none of it, kicks delivered in all arms | tracker note + `finding-01/bug-report.md` for the developer, when the orchestrator decides |
| 02 | `VIRTIO_F_QUBES_PAYLOAD_POOL` is cleared by `vring_transport_features()`, so the pool is never used; moving `VIRTIO_TRANSPORT_F_END` to 63 clears bits 42-61 for every virtio device | bug (functional) | `79610e6d5ed5`, `4172ef3beff1`; frontend `828e430` | none | unreleased | source reading | not run | tracker note; fold into the report to the developer |

Details: `finding-01/report.md` (with `poc/` and `patch/`), `finding-02/report.md`, `findings.json`. Clean and noted items with their guards: `covered-clean.md`.

## Scope items

1. **The 26 qubes-dev commits** (25 by Val Packett, plus Edgar E. Iglesias's `9bfb9fa507de`) and Marek's two xenbus commits: verdict table below. Marek's commits are already in mainline v7.3 and are clean.
2. **Frontend `890f069..2df70bc`**: four commits, not three (`35df54d` is also in the range). The NOTIFY early bail leaves NOTIFY reads and unmatched writes unanswered, which hangs only the guest's own vCPU. The guest-written pool length is a new trigger of the MMIO-panic class N3 and N3v already reported (one guest can take down the shared process). The teardown path repeats the `xfm`/`xec` lock-order inversion N3 found. No new class, so no separate finding.
3. **Integration**: the heads still do not run together. The device server needs the vhost-user backend-request channel, the frontend never negotiates it and has no `SHMEM_MAP` handler, and no toolstack writes the xenbus entries. So the live runs drove the kernel interfaces the frontend uses directly, with real Xen domains.
4. **Mainline exposure**: neither the tail-run bugs nor the privcmd ioeventfd race reach a shipped Qubes kernel. Every Qubes dom0 and VM kernel config disables `CONFIG_XEN_VIRTIO`, which is the only thing that selects the grant DMA ops (the only caller of `gnttab_alloc_grant_reference_seq()`) and the only way to enable `CONFIG_XEN_PRIVCMD_EVENTFD`. Checked in `qubes-linux-kernel` main and stable-6.18 and in the shipped configs on perf3bm (dom0 6.18.66-2, VM 6.18.66-2, 7.3.9-1, 7.3.9-101). Both stay development notes.

## Per-commit verdicts (tip `3d13cb0c61f3`, base `next-20261214`)

| # | Commit | Subject | Runs in | Verdict | Evidence |
|---|---|---|---|---|---|
| 1 | `223e37fd1e65` | virtio-mmio: add platform module alias | guest | clean | read |
| 2 | `20884b4a1af3` | udmabuf: Fix list length overflow check | udmabuf users | correct fix | read |
| 3 | `f5f5472fc8ec` | drm/virtio: BLOB_CTX_ID_FIX | guest | clean | read |
| 4 | `625da9654a88` | xen/privcmd: fix ioeventfd crash under PV domain | backend (PV) | **finding-01** | live, three arms |
| 5 | `924f554aca99` | virtio-mmio: add xenbus probing | guest | clean; design notes (backend domid, no Closed state) | read |
| 6 | `4edbd3639ecd` | udmabuf: default list limit 131072 | udmabuf users | note: 3 MiB contiguous allocation | read |
| 7 | `1a6017320f96` | drm/virtio: BLOB_GUEST_SHAREABLE | guest | clean | read |
| 8 | `da588998f9ce` | drm/virtio: attach imported dma-bufs to the 3D context | guest | clean | read |
| 9 | `aea154bbb3e1` | drm/virtio: ctx_id during PRIME import | guest | clean (pointer never cleared, only read under the lock) | read |
| 10 | `d9ab586521eb` | drm/virtio: object cleanup as a work item | guest | clean | read |
| 11 | `ef1f8790e5e4` | drm/virtio: delay imported dma-buf release until UNREF ack | guest | clean (relies on the host unmapping before it acks) | read |
| 12 | `05ddac5a4ebc` | drm/virtio: remove virtgpu_dma_buf_free_obj | guest | clean | read |
| 13 | `5be859421b8f` | drm/virtio: enable THP | guest | clean | read |
| 14 | `e0733d3e9cde` | xen/grant-table: tail run pointer off-by-one | guest (grant DMA) | correct | harness |
| 15 | `7615620cd434` | dma: alloc_linear_pages | guest | clean | read |
| 16 | `7fbf96a46f3f` | xen/grant-table: fix tail run corruption | guest (grant DMA) | correct; mainline bug reproduced, unreachable in Qubes kernels | harness: base fails 5 of 5 seeds within 45 ops and crashes in `__gnttab_entry`; tip passes 5 x 300,000 ops |
| 17 | `9bfb9fa507de` | xen/gntdev: add mmap support | backend (PVH/HVM) | works; `VM_PFNMAP` with `vm_insert_page()` gives a DEBUG_VM warning on every mmap | live |
| 18 | `6130eb4d3156` | xen/virtio: linear pages API | guest | clean | read |
| 19 | `62e71d2dff60` | xen/privcmd: ioeventfd race with userspace | backend | correct; full exclusion relies on the frontend's early bail | read, live kicks |
| 20 | `9039f77e4f4d` | xen/gntdev: [XXX] no GNTMAP_device_map for dma-bufs | backend (PVH/HVM) | clean for translated backends | read, live CPU access |
| 21 | `6086b6c77d20` | xen/gntdev: dma-buf release eventfd | backend | clean | live (fd reuse, 400-round race) |
| 22 | `79610e6d5ed5` | virtio, virtio-mmio: PAYLOAD_POOL | guest | **finding-02** | read |
| 23 | `94e55c8b609f` | xen/evtchn: notify via eventfd | backend | clean; unbind without deassign keeps the port notifiable until the eventfd is closed | live (20,000 rounds, 7.2 million signals, no warnings, no port leak) |
| 24 | `1abce737b99d` | xen/gntdev: [XXX] increase default limit | backend | sizing note (about 270/470 MiB of arrays and 16 GiB of empty frames per request before validation) | read |
| 25 | `42bb5e783cd2` | xen/gntdev: delete WAIT_RELEASED | backend | clean | read |
| 26 | `4172ef3beff1` | drm/virtio: use PAYLOAD_POOL | guest | unreachable while finding-02 stands; pool design notes | read |

## Tests run

| What | Where | Result | Logs |
|---|---|---|---|
| Kernel builds (tip, tip + prototype fix) | lab host, Fedora 41 container, defconfig + xen.config + debug options | both build; only the pre-existing mainline format warning in privcmd irqfd | `notes/kbuild-tip.log`, `notes/kbuild-fix.log` |
| finding-01 alias, three arms | nested lab | as in the table above | `notes/pv-remap-arm{1-stock-tip,2-fixed,3-reverted}.log` |
| finding-01 consequence, three arms | nested lab | uncleared page and guest page overwritten on stock and reverted; clean on fixed | `notes/pv-harm-harm-arm{1-stock-tip,2-fixed,3-reverted}.log` |
| grant-table tail run | aws2, userspace harness built from the real functions, ASan and UBSan | base fails and crashes, tip passes | `notes/gnttab-harness/` |
| evtchn eventfd | nested lab dom0 | clean | `notes/evtfd-tip.log` |
| gntdev dma-buf export, mmap and release eventfd | nested lab, PVH exporter, dom0 granter | works; one DEBUG_VM warning in `vm_insert_page` | `notes/dmabuf-tip-run2.log` |

The nested lab is Xen `xen-hypervisor-4.19.6-9.fc41` (Qubes R4.3 security-testing) in a KVM virtual machine on the lab host, which has KSM off (`/sys/kernel/mm/ksm/run` 0). Dom0 boot_ids per run are in the logs (for example `335ff164-2797-43ab-b3a0-58b6f000bcad` stock, `475cc51a-1f3a-4beb-8be2-9f145d365306` fixed, `c4b79bd3-e368-4273-8f8d-a0b6f2720d90` reverted). Every dom0 boot printed three warnings from linux-next code the branch does not touch (lazy-MMU checks in `xen_start_context_switch`/`xen_end_context_switch` and a slub `warn_free_bad_obj` from `pgd_free()` in the `dma_resv_lockdep` initcall); they appear before any test and are not counted as results.

The bare-metal hosts were not used. They still run Xen 4.19.6-7, and this test needs a swapped dom0 kernel, which those hosts do not allow. The private lab ran 4.19.6-9.

## Duplicate checks

No match for either finding in: tracker `docs/submissions.md` (head `7cad05b7e`, 17 Dec 01:52 UTC), `advisories/`, `proofs/`, `docs/`, `verification/`; JUDGE-QUEUE `items`, `claimed`, `done` and `held` (the GX-privcmd items cover `privcmd_ioctl_mmap_resource()` VMA geometry and `mremap`, not ioeventfd); `GITHUB-SNAPSHOT/INDEX.json` (taken 01:39:45 UTC; our only related items are QubesOS/rust-vmm#1 and rust-vmm/rust-vmm#221 on vm-memory); EXP-U35, EXP-U35-ver, EXP-U35-XFAM, N3, N3v, LHF-SWEEP-SH-RUST-20261217 and KERNEL-GNTTAB-DEFERRED-20261217 (the deferred-free counter race in `gnttab_add_deferred()`, a different function). The tail-run bugs are already fixed by the developer's own commits, so they are not findings of ours. Not searched: lore.kernel.org (it answers with a proof-of-work page) and the developer's own trackers; no GitHub API calls were made.

## For the orchestrator and the judge

- **Report for the developer:** `finding-01/bug-report.md` (qubes-issues bug template, style-check 0 failures, 0 warnings). Suggested title: "Dom0 maps a qube's ioreq page over its own RAM page on the qubes-dev kernel [sec:low]". It covers finding-01. Finding-02 can be added as a second short report or a note, because it is functional. Send it to the developer when the orchestrator decides (EXP-U35 precedent). It is not a Xen security-team item: the bug is in Linux code on a Qubes development branch, and no released kernel contains it.
- **Tracker notes:** `finding-01/tracker-note.md` (points to the proof folder) and `finding-02/tracker-note.md` (functional, no proof folder needed).
- **Proof folder:** `proof-for-publish/QubesOS__linux-next__privcmd-pv-ioreq-alias/` (README written by Claude Opus 5.5; logs and harness with lane and host identifiers removed; every file name passes the tracker's `.gitignore`; `PROOF_URL` in the report goes to its README).
- **Verifier:** the alias and consequence runs can be repeated from the proof folder's scripts: build the two kernels, build the lab image, boot, and run `run-arm.sh` and `run-harm.sh`. The grant-table harness runs on any Linux machine from `notes/gnttab-harness/RUN.txt`. Please check finding-01's claim that the PV path in `alloc_ioreq()` uses a machine frame as a pseudo-physical frame number, and finding-02's claim about `vring_transport_features()`. GPT 6.3 Astra is named as the third-family check for memory-safety claims in the kernel patches. Finding-01 is one.

## Models used (measured from this lane's transcript)

All 535 assistant messages in `/srv/lanes/EXP-U70/out.jsonl` came from `anthropic/claude-opus-5-5`. No refusal-fallback model answered any turn.

| Step | Model |
|---|---|
| Reading of the 26 commits, the xenbus commits and the frontend delta; verdicts | Claude Opus 5.5 |
| Mainline exposure checks (configs, callers) | Claude Opus 5.5 |
| Kernel builds, lab image, harnesses (C programs, probe module, allocator harness) | Claude Opus 5.5 |
| Prototype fix used for arm 2 (`privcmd-pv-ioreq-mapping.diff`) | Claude Opus 5.5 |
| Test runs and their reading | Claude Opus 5.5 |
| `finding-01/report.md`, `finding-02/report.md`, `bug-report.md`, proof README, this summary | Claude Opus 5.5 |
| Verification | pending (EXP-U70-ver, another family) |

## Style checks and warnings

- `finding-01/bug-report.md`, `--kind issue --repo QubesOS/qubes-issues` with the suggested title: 0 failures, 0 warnings. The earlier "nested lab" failure was fixed by naming the environment, and the identifier-density, possessive and long-sentence warnings were fixed by rewriting.
- `finding-01/tracker-note.md` and `finding-02/tracker-note.md` (the texts meant for the tracker), `--kind issue`: 0 failures, 0 warnings each. A three-identifier sentence in the second note was split.
- Proof `README.md`, `--kind issue`: 0 failures, 1 warning (`models-line`). The line stays because this file is the proof page, where the per-step model list belongs.
- `finding-0N/report.md` are internal technical reports for the verifier and the judge. They name lanes, hosts and the orchestrator by design, and they are not meant for publishing. The checker outputs sit next to each checked file (`*.style-check.txt`).
- No commit message or branch was prepared, so `--kind commit-msg` and `--kind shape` do not apply. The prototype fix is a test diff, not a submission.

## Hosts and cleanup

| Host | Use | boot_id | KSM |
|---|---|---|---|
| aws2 (lane host) | reading, allocator harness | `e8ad5338-df7d-4ce8-b79d-67546ebeb636` | on |
| aws (lab host) | kernel builds, nested Xen lab | `01ef7bf1-d7c3-428f-b267-d98f2b13ad88` | off |
| perf3bm | read-only config checks (`/boot/config-*`, `modules.img` via `debugfs`) | `7824a2b8-eb42-41a8-83e8-a7c58072aefd` | off |

Cleanup is listed at the end of the lane notes. The nested VM is stopped, the two worktrees and build outputs are removed, and the two container images built for this lane are deleted. Sources, scripts, logs and hashes stay in the lane dir.
