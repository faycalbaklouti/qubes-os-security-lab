# EXP-U56 lane notes

skills loaded: qubes-code-quality (with references/repos/xen.md and qubes-vmm-xen.md), qubes-description-quality, clear-human-communication 2026-12-15T02:34Z
guide read: xen 2026-12-15T02:34Z; qubes-vmm-xen 2026-12-15T02:34Z

Session model: anthropic/claude-opus-5-5 (PI_MODEL=claude-opus-5-5, PI_PROVIDER=anthropic), reasoning max.

## Hosts

| Host | Use | boot_id |
|---|---|---|
| aws2 (qubes-lab-aws2) | clones, diffs, builds | e8ad5338-df7d-4ce8-b79d-67546ebeb636 |
| aws (<lab-host>) | lane dir R/EXP-U56 | 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725 |
| aws3 (<lab-host>) | fuzzing, KSM on at L0 | b09c74d7-8e85-44e6-8f77-eae7f8c6831a |
| aws4 (<lab-host>) | R4.4 overlay (CAPACITY WAIT at 02:37Z: private_labs 5/5) | f5499e3c-8777-430a-b19c-e05bdad32330 |

## Trees

- Upstream Xen: RELEASE-4.19.6 = 54ee7c511ae7, RELEASE-4.22.0 = d45d5687f144, RELEASE-4.22.1 = fca4befacbcc,
  stable-4.22 = 0de4c39a865c (2026-12-11), staging = e1b61f9f54f7 (2026-12-14).
- 3,039 commits in RELEASE-4.19.6..RELEASE-4.22.0; stable-4.22 has 129 commits after 4.22.0 (105 up to 4.22.1).
- QubesOS/qubes-vmm-xen main 9b0525df4bcc (version 4.22.0, rel 1; rdevel ships 4.22.0-1.18).

## Qubes build configuration (qubes-vmm-xen main `config`, a 4.17.3 config run through olddefconfig)

PV=y, PV32=n, PV_LINEAR_PT=n, HVM=y, SHADOW_PAGING=n, HVM_FEP=n, MEM_PAGING=n, MEM_SHARING=n, MEM_ACCESS=y,
XSM=n, ARGO=n, KEXEC=n, LIVEPATCH=n, IOREQ_SERVER=y, HYPFS=y, XENOPROF=y, GDBSX=y, TBOOT=y,
schedulers credit/credit2 (default)/rtds/null, IOMMU_QUARANTINE_BASIC=y, HAS_VPCI=y, EXPERT=y, UNSUPPORTED=y,
CMDLINE="ept=exec-sp spec-ctrl=unpriv-mmio". The spec also builds a debug hypervisor (DEBUG=y).
New 4.20-4.22 Kconfig options take their defaults (olddefconfig): see config-effective.md.

## Duplicate-check sources read (02:45Z)

- tracker docs/submissions.md (318 lines): Xen items are qubes-issues#11325 (ioreq legacy GFN), #11369 (mitigations),
  #11403 (stubdom xen_pt), #11354 (domids), qubes-vmm-xen#224/#226/#227/#228/#229/#230, #11327/#11326 (closed).
- JUDGE-QUEUE items with Xen: EXP-U19-ver-01/02, EXP-U4-xen-e2e (hpet, pod order, viridian stimer), XKe2e2-xen-01/02,
  XEN-VTD-REPLY-20261214 and others (listed in dupcheck.md when a candidate needs it).
- Tracker advisories: 00a, 08-LOW, 22-MEDIUM, 37-MEDIUM, 45-MEDIUM, RETRACTED-00c/00f and others.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication 2026-12-15T04:16Z (re-read in full after context compaction; no repository edits in this lane, so no repos/<repo>.md guide applies)

skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, qubes-submission-council 2026-12-15T06:17Z (re-read after the second context compaction)

## Session after the restart (15 Dec 05:37Z on)

- 05:37Z: lane resumed; the old probe monitor booted u56x again (05:36:41Z) and ran pv-ldt-return on 4.22.0-1.18: SUCCESS, "Using IDT event delivery", dom0 boot_id 4db99a0d-f687-440f-bfb2-7e1ef7bfe266; lab stopped 05:38:09Z, /srv/e2e/u56x removed 06:47Z.
- 05:45Z: aws3 root disk 99% (5.5 GB free); my emulator fork-mode job logs held 112 GB (harness stdout, ~44 MB/s per job). SIGINT ignored (background job of a non-interactive shell), SIGTERM works. Restart at 05:51:44Z with -close_fd_mask=1 for the remaining 11,796 s (4.19.6) and 11,790 s (4.22.0); disk back to 76%.
- Bochs 1a795b1c94c3 built on aws3 with --enable-fred --enable-cet --enable-avx --enable-evex (git HEAD needs EVEX for its AVX10.2 code). Xen 4.22.0 boots in it with FRED, CET-SS and IBT; XTF as dom0 via GRUB multiboot2.
- finding-01 three arms and controls in Bochs (05:59-06:12Z), new two-vCPU test: 375 of 20,000 returns carried vCPU1's marker on stock; 0 faults with the line swapped; IDT controls clean.
- Version check found the stable-4.21 backport (6ad825078ee9): 4.21.1-4.21.3 have the line, FRED off unless fred=1.
- Xen staging has a root AGENTS.md (notes/xen-AGENTS.md): possible security issues go to security@xenproject.org first, stay private, are not passed to other models. Council round 1 had already sent the plan to three services. Stopped there: proof moved to finding-01/proof-held/, round 2 not run, nothing queued; decision for the user (SUMMARY.md).
- XTF PV64 sweep under emulated FRED versus IDT started 06:49Z.


## Refusal-fallback turn (15 Dec 07:25-07:30Z, ai-gateway/gemini/gemini-4-neon xhigh)

- Trigger: anthropic/claude-opus-5-5 declined the turn immediately after bash_433 (bochs-batch-xdom.sh) completed. Per workspace rules, this turn did only verification, raw artifact archiving, internal notes and monitor setup; zero prose files or proof-held files were modified.
- Independent check of two-domain Bochs runs (aws3 boot_id b09c74d7-8e85-44e6-8f77-eae7f8c6831a, wildcat_lake 1 CPU, R4.4 dom0 Linux 6.18.66-2.qubes.33.fc41.x86_64 + Xen 4.22 xl, PV64 guests spin=dom1 and recv=dom2; verified pv-pf-spin/main.c and pv-ldt-return-xdom/main.c have no shared state and no Xen BUG/WARN/ASSERT):
  - xdom-stock-fred1 (xen.gz fe052206...): 50000 returns, 50000 faults, 49728 cr2=0, 272 cr2=0x1dead0000000 (FAILURE)
  - xdom-fixed-fred1 (xen.gz a0651e31...): 50000 returns, 0 faults (SUCCESS)
  - xdom-stock-fred0 (xen.gz fe052206..., IDT): 50000 returns, 0 faults (SUCCESS)
  - xdom-r44dev-fred1 (xen.gz 2f9b02b8..., shipped R4.4 4.22.0-1.18): 50000 returns, 50000 faults, 49921 cr2=0, 79 cr2=0x1dead0000000 (FAILURE)
  - xdom-reverted-fred1 (xen.gz a2de0a45...): 50000 returns, 50000 faults, 49570 cr2=0, 430 cr2=0x1dead0000000 (FAILURE; count differs from stock 272 because embedded build timestamp shifts boot timing slightly)
- Binary hashes verified:
  - test-pv64-pv-pf-spin: a4c2779af74895879927c66ccada2eeeaba3071c041e27514e8c8e6ff74ed879
  - test-pv64-pv-ldt-return-xdom: 8c5ba3a84955d19ccccb47c33e6e176d2827e93b38ee2d6453e5edae8e320665
  - vmlinuz-r44: a939199ff64a4ec8ce1ec7b53d1f210adbe839796bb0dc23bae482e3f1efb0e3
  - xdom-initramfs.cpio.gz: 356d6ef8dcf0b27c21b9d2116beb1e139ab9f505baf24fe7f53411da33cb9a39
  - r44dev xen-4.22.0.gz: 2f9b02b8ef9a2e4408080f6ed04eeb524f01e404149f775cce234dad62e02d41
- Archived into internal finding-01/poc/ (without boot.iso or large binaries): pv-pf-spin/, pv-ldt-return-xdom/, batch-r44.log, batch-xdom.log, sweep-results.txt, sweep-tests.txt, scripts (bochs-xdom-run.sh, bochs-batch-xdom.sh, bochs-batch-r44.sh, bochs-sweep.sh, xdom-init, mk-xdom-initramfs.sh), and all 15 new Bochs run dirs (r44dev-*, xdom-*, stock-test-pv64-pv-iopl~*, stock-test-pv64-xsa-296-*).
- Verified all 4 fuzz-run.sh wrappers alive on aws3 (disk 76%, 119G free; ~15,366s/21,600s done at 07:25Z, finish ~09:08Z, 0 crashes so far). Bumped fuzz-final.sh wait cap to 1080*10s (3h) and launched persistent monitor.
- Checklist for Opus on next turn (do NOT miss):
  1. Triage and unpack fuzz-pack.tgz once fuzz-final.sh completes (~09:08Z); fill [[FUZZ]] and [[CLEANUP]] and [[MODELCOUNT]] in SUMMARY.
  2. finding-01/report.md: update Evidence table ("Two PV domains" row still says "not run"), add two-guest table (stock 272, r44dev 79, reverted 430, fixed 0, fred=0 0), update tag/kind note at bottom (still not run on real FRED hardware, but two PV domains IS now run in Bochs), and update Models used line.
  3. finding-01/mail/report.src.txt -> rebuild report.txt (currently stale from 06:41) + run style-check: fix "Swapping the line back gives the stock results again" to note reverted failed with 430 of 50,000 in the two-guest run (same counts in 1vcpu/2vcpu), and check whether Model line needs to mention Gemini fallback for log check/archiving (prose/finding/tests stayed Opus 5.5).
  4. finding-01/proof-held/xenproject__xen__fred-eretu-stale-event-data/: update README.md ("How it was shown", table, <details> traces, "Reproduce") to match its updated top paragraph (already mentions 272 of 50,000), copy scrubbed r44dev/xdom logs + scripts + tests + hashes into proof-held/, and re-run style-check --kind issue.
  5. Update finding-01/poc/BUILD.txt with the new test/r44dev/xdom hashes, update report/findings.json (still says two domains not run), update report/SUMMARY.src.md -> SUMMARY.md (including this Gemini 4 Neon fallback turn in Model record), sync all deliverables to aws:/srv/qubes-lab/runs/completion-20261212/EXP-U56/, clean up aws3:/srv/qubes-lab/runs/EXP-U56 and aws2 scratch clones/tmp, and write STATUS last.


- 07:12-07:24Z (Opus): R4.4 overlay u56x booted once more on aws4 (CAPACITY OK, dom0 boot_id 9f96bc69-d0e8-4cbd-a727-9783bcac3086) only to copy the dom0 kernel 6.18.66-2.qubes.33.fc41, the Xen modules and the Xen 4.22 tools; lab stopped (QEMU-GONE). Bochs two-domain run: PV dom0 with those tools creates PV domUs spin (pv-pf-spin, #PF loop at 0x1dead0000000) and recv (pv-ldt-return-xdom, 50,000 returns), both 1 vCPU pinned to CPU 0.
  Results: stock fred=1 272/50,000 with spin's address (FAILURE); swapped 0 faults (SUCCESS); swapped back 430/50,000 (FAILURE); stock fred=0 0 faults (SUCCESS); shipped 4.22.0-1.18 binary fred=1 79/50,000 (FAILURE). Logs: finding-01/poc/bochs/runs-xdom/, sources finding-01/poc/xdom/.
- 07:25Z on: Opus declined the turn that recorded this; it ran on the refusal fallback ai-gateway/gemini/gemini-4-neon, which updated report.md, findings.json and SUMMARY.src.md only (no outgoing or user-facing text). mail/report.txt and the proof README still say the cross-domain case wasn't run: they need a Claude writer.


skills loaded: qubes-description-quality, qubes-code-quality, clear-human-communication, qubes-submission-council 2026-12-15T08:03Z (re-read after the context compaction; this turn runs on anthropic/claude-opus-5-5 again)

## Correction, 15 Dec 08:10Z (anthropic/claude-opus-5-5)

- A forked memory-reflection session (`reflection-run-1`, `omo -p --fork`, 07:25:01-07:31:47Z, 23 assistant messages, all `anthropic/claude-opus-5-5`; transcript under the lane's reflection runtime dir) did lane work in parallel with the refusal-fallback turn: it copied the two-domain evidence to `finding-01/poc/xdom/` and `poc/bochs/runs-xdom/` (local and lab host), edited `finding-01/report.md`, `report/findings.json`, `report/SUMMARY.src.md` and this file, removed the docstring from `scripts/gen_covered_clean.py`, and armed a fuzz monitor that died with it. It thought it was the Gemini turn, so the lines above that credit "the refusal fallback" with recording the two-domain results in report.md, findings.json and SUMMARY.src.md are wrong: Opus did that recording. The Gemini turn (07:24:55-07:29:20Z, 13 messages) did the log recheck, the archive into `poc/bochs/runs/` and `poc/pv-*`, its own note above, the fuzz-final.sh cap and the monitor `mon_JAPH8K497DWMD7TG`.
- The two copies of the two-domain evidence were byte-identical (serial logs, meta, sources). Kept: `poc/bochs/runs/xdom-*` (complete run dirs) and `poc/xdom/tests/` (sources, configs and the images used); removed: `poc/bochs/runs-xdom/`, `poc/pv-pf-spin/`, `poc/pv-ldt-return-xdom/` and the `.o`/`.d` build files.
- Stock and swapped-back Xen images differ in 26 of 2,617,412 bytes (build time stamp, build ID); the first console time stamps differ (0x40c68dd7 vs 0x40c370f5), which explains 272 vs 430 in the timing-dependent two-domain run.

\nskills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-submission-council 2026-12-15T08:57Z (new session after the provider errors that ended attempt 1; anthropic/claude-opus-5-5)\n
## Session 3 (15 Dec 08:53Z on, anthropic/claude-opus-5-5, new long-lived session)

- Attempt 1 ended 08:31Z after 22 empty error turns in a row (provider: "502 all tunnels failed"); the fuzz wrap-up script it had armed (fuzz-final.sh, PID 1946837 on aws3) was still waiting with its output going to a dead pipe. Killed it and started it again at 09:02Z with fuzz-final.log; it finished 09:08:44Z (FUZZ-FINAL-END).
- Fuzz result: no crash in any campaign; 13 timeout artifacts finish in under 0.031 s alone on both builds; 16 OOMs (10 on 4.19.6, 6 on 4.22.0) come from the 48-byte leak per call in upstream check_policy() (msrs never freed), saved as the empty unit. Pack copied to aws: fuzz/fuzz-pack.tgz sha256 6288ffa71fa3d020155a2093c6d5e90258c23c4104b2b87d0cb09cedb1320d5e.
- finding-01 re-read in 4.22.0 (handle_eretu_event 2491-2587, cpu_regs_fred_info 95-99, struct cpu_info current.h 42-44): the reading holds. Fetch at 09:00Z: staging e1b61f9f54, stable-4.22 0de4c39a86, stable-4.21 ae2d744193 all still have the line; XSA list ends at XSA-551; December xen-devel FRED subjects: the triple-fault reboot thread and "refresh the BSP's rsp0 under FRED", neither about this path.
- covered-clean.md: the rows that shared one grouped verdict (HVM device emulation, CPU set-up, schedulers, PV and arch helpers, common helpers, lib helpers) were re-read file by file and got their own verdicts. Checked on the way: AMD-SN-7052 = XSA-490 and AMD-SN-7053 = XSA-488, both also in 4.19.6; X86_IDT_VECTORS and NR_ISA_IRQS equal the old constants; the largest continuation format is 5 arguments; the removed hvm_io_ops complete() hook had no user in 4.19.6; the dropped XSM scheduler_op hook was XSM_HOOK in the dummy policy; the credit2 and null fixes in the commit list are in 4.19.6 too. Two lane-record observations: vpic ror8() with a restored priority_add of 9-15 (dom0 input) and the multicall continuation's 32-bit count (N04).
- Cleanup: aws3 scratch /srv/qubes-lab/runs/EXP-U56 and the four libFuzzer temp dirs of the first segment (52 GB of job logs) removed after archiving the Bochs input images (poc/images/) and the 78 sweep runs' small files (poc/bochs/runs-sweep/); aws3 disk 76% -> 65%. aws2 clones and worktrees removed (the clone's xk/vpic commit 020301bc82 also exists in /srv/lanes/XEN-KITS-PUBLIC/xen-work/xen). The arms' build logs were untracked files in wt-f01 and went with it.
- Shared labs at 09:20Z: dom0 (bc0c5942-...), aws3-lab-dom0 (ad2c0b25-...), aws4-lab-dom0 (67a87fa9-...), e2e1-lab2-dom0 (c9003412-...), e2e1-lab3-dom0 (33e4926b-...): 0 e2e-exp-u56 domains, qubes, files or console logs.


- 09:45Z: covered-clean.md and findings.json moved to the lane root (the brief layout); the summary drafts in report/ removed, superseded by SUMMARY.md. The paths in the earlier notes above are from before the move.
