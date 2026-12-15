# NOTES: EXP-U33-F01-FABLE

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-code-quality 2026-12-14T15:33:32Z
guide read: qubes-vmm-xen-windows-pvdrivers (and families/windows.md) 2026-12-14T15:33:32Z
rules read: /srv/lanes/rules/BRIEF.md, PROOF-RULES.md, CLARITY-RULES.md, EXP-RULES.md; JUDGE-QUEUE/README.md 2026-12-14T15:33:32Z
lane host: aws2 (hostname qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636)
lab host: aws (boot_id 4dbd51d9-8c1c-46a5-88a0-5e36cbfc7725)
model of this session: anthropic/claude-fable-5-2 (lane.conf); checked against out.jsonl at the end

## Duplicate search (2026-12-14T16:02:35Z): none found

Looked for an earlier report or fix of the live `sector-size` change in xenvbd (keywords: xenvbd, sector-size, sector size, SectorShift, AdapterGetNextSGEntry, SG list).

- win-pv-devel archive, every month from 2025-10 to 2026-12 (there is no 2026-01 month): subject lines of all threads read. The only sector-size work is Tu Dinh's series "[PATCH 0/6] Align blkif protocol values to 512B sectors" (2026-04/msg00058 to msg00064, reviewed by Owen Smith in msg00069). It introduced `SectorShift` and `DiskInfoIsValidExtent`; it does not bound the transfer length or stop live changes. Nothing after it touches the topic. December 2026 holds 82 messages: Tu Dinh's xenvif series, Césaire Mounah's xeniface series, Rafał Wojdyła's and Owen Smith's xenbus series, and our six mails (xencrsh RFC, xenvif GSO RFC).
- Upstream xenvbd (xenbits): master is df4cd2c55715 (11 Nov 2026), unchanged since the finding; 43 commits between the Qubes pin db1af4dede92 (9 Jun 2026) and master, none about sector-size after connect. The code is present in both.
- QubesOS/qubes-issues: searches for xenvbd (7 results), sector-size (54), "sector size" windows (8), windows block device memory backend (38): none about this. Ours: qubes-issues#11361 (closed, grant-revocation pins) only.
- QubesOS/qubes-vmm-xen-windows-pvdrivers: xenvbd (1 result: our closed PR #9), sector (0).
- author:faycalbaklouti xenvbd (2: #11361, pvdrivers#9), sector-size (3, unrelated).
- Our records: tracker docs/submissions.md (no xenvbd sector-size item), RESUBMIT-20261214/ACTIONS.md (win-pv-devel mails so far: xencrsh reply 12 Dec, xenvif GSO RFC 12 Dec), JUDGE-QUEUE items/claimed/done/held (only the two held EXP-U33 items this lane replaces), tracker grep for sector-size/SectorShift/AdapterGetNextSGEntry (no advisory on this bug).

## Owner note for the reference fix (2026-12-14T16:10:02Z); guide read: qubes-vmm-xen-windows-pvdrivers (above), upstream xenvbd MAINTAINERS read 2026-12-14T16:10:02Z

1. Owner: `Frontend->DiskInfo` (sector size and shift) is written only by `FrontendReadDiskInfo` in frontend.c, from `FrontendConnect` and from the backend watch thread `FrontendBackend`. The SG cursor (`SGIndex`, `SGOffset`) is owned by `AdapterGetNextSGEntry` in adapter.c, the only code that indexes the list. Read/write SRBs are validated before queueing in `TargetReadWrite` in target.c.
2. Existing pieces reused: `DiskInfoIsValidExtent` and its fail-label chain in `TargetReadWrite`; `BLKIF_SECTOR_SHIFT`; the existing fail labels of `BlkifRingPrepareSegment`; the ASSERT in `AdapterGetNextSGEntry` that already states the bound.
3. Sibling entry points: `TargetSyncCache` and `BlkifRingPrepareUnmap` use `DiskInfoIsValidExtent` and transfer no SG data, so they need no length check. Linux blkfront reads `sector-size` once in `blkfront_connect()` and re-reads only `sectors` on a connected device (drivers/block/xen-blkfront.c at torvalds/linux 0c2bc7e77f8a, lines 2328-2342 and 2360-2364).
4. Places this patch changes: frontend.c `FrontendReadDiskInfo` (sector sizes only read while connecting); target.c `TargetReadWrite` (transfer must fit the data buffer); adapter.c/adapter.h `AdapterGetNextSGEntry` (release-build bound, reports failure) and its two callers in ring.c `BlkifRingPrepareSegment`. No change to `__BlkifRingPrepareSrb`.

## Session reload (context and py kernel lost), 2026-12-14T16:26:52Z

skills loaded: qubes-description-quality (SKILL, security-writing, templates), qubes-submission-council, clear-human-communication, qubes-code-quality (repo guide qubes-vmm-xen-windows-pvdrivers, families/windows) 2026-12-14T16:26:52Z
rules read again: /srv/lanes/rules/PROOF-RULES.md, CLARITY-RULES.md, EXP-RULES.md 2026-12-14T16:26:52Z
state found: duplicate search done (none); reference fix committed on ref-master (972ee393) and ref-pin (d7999b4e); four source variants staged on the lab host (base, ref, ab, b); Windows build VM installing; perf3bm provisioning of the throwaway Windows qube running.

## Session resume (new long-lived session after the print-mode run ended), 2026-12-14T18:44:54Z

skills loaded: qubes-description-quality (SKILL, security-writing, templates), qubes-submission-council, clear-human-communication, qubes-code-quality (repo guide qubes-vmm-xen-windows-pvdrivers, families/windows) 2026-12-14T18:44:54Z
rules read again: /srv/lanes/rules/PROOF-RULES.md, CLARITY-RULES.md, EXP-RULES.md, REVIEW-RULES.md; JUDGE-QUEUE/README.md 2026-12-14T18:44:54Z
state found: duplicate search done (none); reference fix diffs in work/fix and on the lab host; throwaway qubes e2e-u33f-{win,win-snap,blk,mgmt} exist on perf3bm (stock QWT 4.3.0-1 ready, clean snapshot cloned); one stock run log (work/runs/f01-stock-attack.log); Windows build VM e2e-u33f-winbuild on the lab host still running, SSH not answering.

## Duplicate re-check (2026-12-14T19:18:33Z): none found

- win-pv-devel, December 2026 thread index: still 82 messages, the newest is our own msg00081 (11-12 Dec); nothing on xenvbd, sector-size or the SG list.
- Upstream xenvbd master is still df4cd2c55715 (git ls-remote on xenbits).
- GitHub search, anonymous: QubesOS/qubes-issues "xenvbd" (7, none on this), "sector-size windows" (8, none), QubesOS/qubes-vmm-xen-windows-pvdrivers "sector" (0) and "xenvbd" (1: our closed PR #9), author:faycalbaklouti "xenvbd" (2: qubes-issues#11361 closed, pvdrivers#9 closed) and "sector-size" (3, unrelated).
- Xen master for the SUPPORT.md quote: 8deb1ca947a01c1c2117a6a5736efb4e29046ac7 (lines 559-563 read from xenbits gitweb at that commit).

## Build (2026-12-14T19:18:33Z)

The Windows build VM answered SSH at 18:57 UTC (Windows had been installing a feature update, which is why it was silent before). Four variants of xenvbd built from the Qubes pin db1af4dede92 with the EWDK and the Qubes builder script, 0 warnings and 0 errors each (build/run_build.log): base 9.1.0.300 (unmodified source), ref 9.1.0.301 (the whole reference change), ab 9.1.0.302 (length check and SG bound, no connect-only read), b 9.1.0.303 (SG bound only).
