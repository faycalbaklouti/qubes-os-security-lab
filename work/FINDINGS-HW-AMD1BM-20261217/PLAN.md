# PLAN: publish the AMD Zen 5 bare-metal results of 17 December 2026 in our tracker

Problem: the bare-metal checks on an AMD Ryzen 7 9700X (Qubes OS 4.3.2, Xen 4.19.6-9, KSM off) and their independent check exist only in lab lane dirs. The tracker needs the proof folders, one audit notes page and the update of advisory 77, with every claim matching the raw logs and no lab names.

## Options

1. One proof folder per check plus one audit notes page that ranks the results (chosen). Matches the tracker's existing layout: `proofs/<owner>__<repo>__<topic>/README.md` and `docs/audits/<topic>-<date>.md` with a findings table (`exp-u66-2026-12-15.md`, `entry-points-2026-12-17.md`).
2. Fold the bare-metal results into the existing proof folders (`11369-recheck`, `msix-desc-free-race`, `msix-stale-entry-after-forced-detach`). Rejected: those pages are already linked from posted comments and advisories at fixed permalinks, their claims are a different evidence tier (nested lab), and the brief forbids moving or renaming files.
3. A new advisory page. Rejected: there is no new security finding.

Trade-off: six folders with five identical copies of `host-changes.txt` (each folder stands alone, as the finder made them) against fewer, larger folders. Self-contained folders win: each README links its own host log.

## Decisions on the text

- Audit page first lines: no new security issue; the lazy FPU signal confirmed on real AMD and removed by `eager-fpu=1` with no load slower beyond the spread between boots. Then XTF and XSA-538, the two MSI-X duplicates of our 17 December report to the Xen Project security team (recipients not named), then the xHCI reliability bug and #8322.
- "No measured slowdown" is written as "no load slower beyond the spread between boots", because pooled over all runs one dom0 `EVTCHNOP_status` loop was 4 ns (0.33%) slower with eager switching, while the three stock boots alone differed by 13 ns on it (cost-table.md). The page says this.
- The verifier's verdict wins where it corrected the finder, and each changed README has a short "Independent check" section saying what was corrected. Model names stay in the models lines.
- Plan rows of the internal coverage plan are not cited by number; the page names the hardware in words.
- Advisory 77 gets one dated paragraph with inline links, nothing else, as the brief asks.

## Fact sheet (all from the published folders)

- Lazy: 2,739,147,436 of 15,431,609,147 reads with AVX in use, 34 runs on 3 stock boots (raw domains included); eager: 0 of 11,152,328,511 reads, 24 runs on 2 boots (results.md, logs/, raw-domains/). Covert 64/64 bits at 20 bit/s PVH, 63/64 HVM; passive 20/20 windows, no false positive; XCR0 0x2e7, raw PV 0xe7.
- Cost: ping-pong on one pCPU -2.75% (-4.79 to -1.85 us) ondemand, -2.59% performance; two AVX-512 loops on one pCPU +0.76% (+0.0835 to +0.321 M) ondemand, +0.73% performance; other table rows include zero. Exact Student t recomputation: 0 of 37 metrics flip, intervals up to 9% wider at df 1.09. wake512 run 5 under ondemand: 7,285 to 7,909 wakeups vs 1,039 to 1,273, on all 5 boots.
- XTF 453490df6f65: 132 runs, 76 SUCCESS, 27 SKIP, 1 ERROR (xsa-255, gnttab v2), 0 FAILURE, 28 NO_RESULT. XSA-538: 4.19.6-9 rejects 5/5 (max_gpfn 0xfefff); signed 4.19.6-7 (key 7f3fada4, Qubes R4.3) aliases 5/5 (max_gpfn 0x800000000000120).
- MSI-X stale entry: old owner read entry0-4 = 0,0,0,0,1 (dom0's mask bits), masked dom0 IRQ 116-119, dom0 igb NETDEV WATCHDOG and Reset adapter, unmask restored (queue 1 41 to 45). Race: 2 of 2 host restarts (17 to 27 s; within about 3 s), control 0 restarts in 303 s (4,941 toggles, 211,170,145 reads). No crash message captured on bare metal.
- xHCI 08:00.3: 2 host resets when dom0's xhci_hcd had driven it; with xhci_pci blacklisted the HVM USB qube started in 8 s, 92 MSI-X interrupts, both hubs, clean shutdown. #8322 is open, filed by a user (Ryzen 9 7950X, one USB controller in sys-usb resets the host).
- Boots: c7005865, 1eae1072, f8bc13c0, 7fec2931, 906edb3a, 3e58fed6, 269868f4, c30c87ab, 89cd1cc3, 91e190b2, 84cbc385 (host-changes.txt, stage log).
- README fixes: results.md marks the excluded run; decode.py command takes run names without `.meta`; the xHCI page's non-security reason is denial of service, and its SSH audit records are kept with placeholders; host-changes.txt gains the lane's last host-log line (23:41:00Z end and cleanup); the cost page notes the t-quantile approximation and the wake512 run 5; EXP-U68's page links the bare-metal arms (SHA256SUMS updated).

Writer: Claude Opus 5.5 (Fable unavailable at lane start).

## Decision

Option 1, as planned. Added after round 1: the brief's "Keep every other line byte for byte" means the finder's README lines change only where they were wrong, so each README is rebuilt from the finder's file with the fixes, an "Independent check" section and the models line. Council cuts to finder-written lines are rejected for that reason; cuts to my own text are taken where they keep the facts.
