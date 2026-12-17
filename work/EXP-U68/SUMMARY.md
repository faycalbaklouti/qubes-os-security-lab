# EXP-U68 summary: p2m changes against IOMMU flushes, and guest-supplied GFN bounds (siblings of XSA-537 and XSA-538)

No new sibling of XSA-537 or XSA-538 is reachable from a qube in Xen 4.19.6-9 (R4.3), 4.22.0-1 (R4.4 development), stable-4.22 or staging. In the shipped R4.3 package, every p2m writer that can drop an IOMMU-visible page flushes the IOTLB before the page can be freed, and every guest-supplied GFN is bounded before a table walk can truncate it. Nothing was queued and nothing needs the user.

One known gap got live evidence. On an emulated AMD CPU, the R4.4 development package `xen-hypervisor-4.22.0-1.18` and the older R4.3 package 4.19.6-7 let an ordinary PVH guest corrupt its own p2m through out-of-range GFNs (the p2m half of XSA-538); the shipped 4.19.6-9 rejects it, and a 4.19.6-9 rebuild with only `0512-xsa538.patch` reversed fails again. This fills the "AMD untested" line of the tracker's R4.4 record; a proof folder is ready for the judge.

R below is `/srv/qubes-lab/runs/completion-20261212/EXP-U68` on aws.

## Results

| ID | What | Kind | Boundary | Default or opt-in | Evidence tier | Result | Where it should go |
|---|---|---|---|---|---|---|---|
| EXP-U68-S1 | XSA-538 GFN truncation on AMD nested paging: shipped 4.19.6-7 and R4.4 4.22.0-1.18 accept bit-59 GFNs, 4.19.6-9 rejects them | status update of a known gap (EXP-U60-02, EXP-U16-01) | guest to Xen, own p2m shown; the IOMMU half that reaches other domains needs an assigned device and was not attempted | default qube types on AMD and Hygon hosts; R4.3 fixed since 4.19.6-8 (QSB-130) | emulator (Bochs `ryzen`, SVM with nested paging) running the shipped RPM binaries with the Qubes dom0 kernel and tools; QEMU/KVM nested on Intel for EPT | three arms and a control hold (table below) | tracker only: proof folder `proof-for-publish/QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/`, best placed next to `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/` |
| EXP-U68-H1 | PV grant unmap releases the grant before the PV IOMMU unmap result is known (`grant_table.c` 1530 before 1577) | hardening | none shown | PV grantee with an IOMMU: dom0, or an opt-in PV driver domain | source reading | needs an IOMMU page-table allocation failure, which a guest can't cause | tracker note at most; handed to EXP-U67, which owns grant lifetime |
| EXP-U68-N1 | Foreign p2m entry's reference dropped before the p2m and IOMMU flush when the entry is overwritten; upstream `4565af2182` (stable-4.22 only) | not reachable in Qubes | none in Qubes | needs an HVM or PVH domain privileged over another; Qubes stub domains are PV (`libxl_dm.c` 2314, and live on perf3bm) | source reading plus a read-only live check | absent from both Qubes trees, harmless there | nothing to do; already in the tracker's XSA-542..551 mapping |

## Live runs

All arms run the same XTF test (`R/xtf/gfn-bounds/`, test binaries `a51d737e...` for hvm64 and `a4685d55...` for hvm32) as an unprivileged PVH guest with no devices. Only the test domain's own p2m is touched.

| Arm | Xen | Host | 64-bit test | 32-bit test |
|---|---|---|---|---|
| `ept-4.19.6-7` | shipped 4.19.6-7 (build ID `0a1946dd...`) | QEMU 8.2.2 KVM on aws (Intel 6975P-C), KSM off | all 5 ops rejected | no aliasing |
| `ept-4.19.6-9` | shipped 4.19.6-9 (`89368653...`) | same | all 5 ops rejected | no aliasing |
| `ept-4.22.0-1.18` | R4.4 4.22.0-1.18 (`0996e8ad...`) | same | all 5 ops rejected | no aliasing |
| `npt-4.19.6-7` | shipped 4.19.6-7 | Bochs `7b1baa792be0`, model `ryzen`, on aws2, KSM on | 5 of 5 aliased, `max_gpfn` 0x800000000000120 | no aliasing |
| `npt-4.19.6-9` | shipped 4.19.6-9 | same | all 5 ops rejected | no aliasing |
| `npt-qbuild-4.19.6-9` | 4.19.6-9 rebuilt here (control, `8e167b9a...`) | same | all 5 ops rejected | no aliasing |
| `npt-qbuild-4.19.6-9-rev538` | 4.19.6-9 rebuilt with only patch 0512 reversed (`50c0fad5...`) | same | 5 of 5 aliased | no aliasing |
| `npt-4.22.0-1.18` | R4.4 4.22.0-1.18 | same | 5 of 5 aliased | no aliasing |
| `npt-qbuild-4.19.6-9-debug` | 4.19.6-9 rebuilt with `CONFIG_DEBUG=y` (`6e0649be...`) | Bochs | all 5 ops rejected, no assertion | no aliasing |
| `npt-qbuild-4.19.6-9-rev538-debug` | the same debug build with patch 0512 reversed (`b39047ef...`) | Bochs | 5 of 5 aliased, no assertion fired | no aliasing |
| `ept-qbuild-4.19.6-9-debug` | 4.19.6-9 debug build | QEMU/KVM on aws | all 5 ops rejected | no aliasing |

Logs: `R/logs/qemu/ept-*.serial.log` and `R/logs/bochs/npt-*/serial.log` (each starts with the SHA-256 of its Xen image, dom0 kernel and initramfs). The QEMU logs in `R/logs/qemu/` are reruns from 03:32Z onwards. My final sync deleted the first copies, and the reruns used byte-identical inputs and gave identical results. The proof folder keeps scrubbed copies of the first EPT runs. Details are in `notes.md`. The rebuilt arms used the 4.19.6-9 tree and the Qubes `config` with Fedora 41 GCC 14.3.1, the compiler of the shipped package; build logs in `R/logs/build/`. RPM signatures: the R4.3 packages and the dom0 kernel verify against the Qubes R4.3 release key (`R/logs/source/rpm-signatures.txt`); the rdevel 4.22.0-1.18 signing key `c7abbe591cbe626c` was not on keys.qubes-os.org or under qubes-secpack's release keys, so that signature was not checked, but its build ID matches the one EXP-U60 took from the R4.4 image.

QEMU 8.2 TCG with `-cpu EPYC-Milan` was tried first for the AMD path and could not run it (`R/logs/qemu/tcg-attempt*`): with SMAP on, the PV dom0 crashed on its first instruction; with `smap=0 smep=0`, the nested PVH guest never executed (Xen looping at VMRUN, guest state CS=0, and QEMU warns that TCG lacks `nrip-save`). Bochs ran each arm in about 65 seconds.

## What was covered

`covered-clean.md` has the verdicts with file and line in all three trees: 23 flush-class writers (F1-F23) and 14 bounds-class entry points (B1-B14), an upstream-fix table for these files since the 29 July tags, and four hardening observations (H1-H4). In short:

- The only deferred-flush site is `xenmem_add_to_physmap()` (also behind `XEN_DMOP_relocate_memory`). 4.19.6-9 has the XSA-537 flush-all there; 4.22.0-1 doesn't (known).
- `guest_remove_page()` lifts the deferral for its own removal and frees only after success and after `put_gfn()`; `memory_exchange()` frees on a failed removal, but that error path is dead for HVM, PVH and PV alike.
- Freed p2m and IOMMU tables always follow the flush; lazy type changes never narrow IOMMU access; PoD and passthrough exclude each other; teardown releases devices before memory.
- The `u32` truncation behind XSA-538 is still in `p2m_find_entry()`, but every caller is bounded in 4.19.6-9. EPT rejects GFNs at or above 2^36 in every version; the compat ABI can't express them.

## Not done, and why

- IOMMU dumps and IOTLB arms in a nested VT-d lab: no flush candidate survived the source review, so there was no stale state to show.
- Real AMD hardware: none available. aws3, aws4 and e2e1 timed out on ssh at lane start; perf2bm, perf3bm and aws are Intel.
- The bare-metal hosts still run xen-hypervisor 4.19.6-7. No live Xen run was done on them, so the round-5 wait rule didn't apply; the shipped 4.19.6-9 binary ran in the VM and emulator arms instead.
- Bochs ran on aws2, niced to 19, one arm at a time, because aws was at load 33 on 32 vCPUs from other lanes' labs and aws3 and aws4 were down. Each arm took about 65 seconds of one core.

## Duplicates

Checked before writing anything up: `docs/submissions.md` (nothing on XSA-537/538 siblings or GFN bounds; the nearby items are qubes-issues#11325 and qubes-vmm-xen#227/#228, the known ioreq-page case), JUDGE-QUEUE `items`, `claimed`, `done` and `held` (no matching item), `GITHUB-SNAPSHOT/INDEX.json` taken 2026-12-17T02:43:28Z (only qubes-issues#11325 matches), the tracker's `proofs/`, `verification/xen-recheck-2026-12-12/` and `advisories/`, the XSA list to XSA-552 and Qubes' XSA tracker. The known items are cited, not re-reported: XSA-537, 538 and 535 in R4.4 (EXP-U60, EXP-U16-01, `proofs/QubesOS__qubes-vmm-xen__rdevel-4.22.0-xsa-gap/`), #11325 for the ioreq page, advisory 22 for the `guest_physmap_add_page` M2P race, XSA-550 as tracker item `11327-03`.

## Model record

Every step was done by Claude Opus 5.5 (`anthropic/claude-opus-5-5`): source review, upstream delta checks, the XTF test, all builds and runs, the duplicate checks, covered-clean.md, findings.json, this summary and the proof README. Measured from the transcripts: all assistant messages in the session file and in `out.jsonl` are `anthropic/claude-opus-5-5`, with no refusal fallback. Fable was unavailable at lane start (`family.note`), so Opus 5.5 is the writer for the proof README. The verifier, Gemini 4 Neon, is a different family and did none of this work.

## Hosts, KSM and cleanup

| Host | Use | boot_id | KSM |
|---|---|---|---|
| aws2 (`qubes-lab-aws2`) | source trees, builds, Bochs arms | e8ad5338-df7d-4ce8-b79d-67546ebeb636 | on |
| aws (`ip-10-77-1-179`) | QEMU/KVM arms | 01ef7bf1-d7c3-428f-b267-d98f2b13ad88 | off |
| perf3bm | read-only checks (domain types, VT-d state); no lock taken, nothing changed | 7824a2b8-eb42-41a8-83e8-a7c58072aefd | off |
| perf2bm | read-only version check | 2b9452b8-8c8e-474c-81a2-e988c10e27da | off |

Removed before stopping (twice, the second time after the log reruns): `/srv/e2e/EXP-U68` on aws (boot images and run logs, after copying the logs into R), and on aws2 the source trees and worktrees (942 MB), the RPMs, extracts, Bochs and XTF builds (1.4 GB) and the copies of earlier lanes' files. No VM, qube or emulator of this lane is left running. The rebuilt Xen images, the initramfs images and the XTF binaries stay in `R/images/` and `R/xtf/` with SHA-256 sums, so the verifier can rerun any arm. The scripts in `R/scripts/` rebuild everything else (`mktrees.sh` for the trees, `extract.sh`, `f41-deps.sh` and `mk-initramfs.sh` for the dom0 images, `f41-build.sh` for the rebuilt arms, `bochs-build.sh`, `bochs-arm.sh` and `run-arm.sh` for the runs). Their paths point at the removed scratch directories under `/srv/lanes/EXP-U68/`; adjust the first lines.

## Style checks

- Proof README: `style-check --kind issue --repo QubesOS/qubes-vmm-xen`: 0 failures, 0 warnings (`R/logs/style-check-proof-readme.txt`).
- `covered-clean.md` and this summary are internal lane files. style-check flags their lane IDs, lab host names and the missing public disclosure line as failures, by design; neither file is meant for publication.
- No issue, PR, comment or mail was prepared, so no council run and no judge-queue item.

## Files in R

- `SUMMARY.md`, `findings.json`, `covered-clean.md`, `notes.md`, `STATUS` (written last).
- `proof-for-publish/QubesOS__qubes-vmm-xen__xsa-538-gfn-bounds-live/`: README, the test source, the scrubbed logs of all eight arms, the Bochs and GRUB configs, SHA256SUMS. File names checked with `git check-ignore` against the tracker (only the `!proofs/**/*.log` re-include rule matches).
- `logs/qemu/`, `logs/bochs/`, `logs/build/`, `logs/source/` (trees, patch-presence checks, function diffs, guard line numbers, XSA files, input hashes, build IDs, RPM signatures).
- `images/` (the rebuilt release and debug Xen images and the initramfs images, with SHA256SUMS), `xtf/gfn-bounds/`, `scripts/` (including `f41-build-debug.sh` and `run-debug-ept.sh` for the debug arms).
