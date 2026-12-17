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

## Session reload after a declined turn (refusal fallback: this turn runs on anthropic/claude-opus-5-5), 2026-12-14T21:00Z

skills loaded: qubes-description-quality (SKILL, security-writing, templates), qubes-submission-council, clear-human-communication, qubes-code-quality (C7 mailing-list section) 2026-12-14T21:00Z
state found: issue council round 1 still running (pid 2080056, started 20:32); mail council round 2 finished blocking (10 points); round-2 RESPONSES.md partly written.

## Session resume after the blocked stop, 2026-12-15T03:02:09Z

skills loaded: qubes-description-quality (SKILL, security-writing, templates), qubes-submission-council, clear-human-communication, qubes-code-quality (repo guide qubes-vmm-xen-windows-pvdrivers) 2026-12-15T03:02:09Z
model of this session: anthropic/claude-fable-5-2 (lane.conf); checked against out.jsonl at the end
state found: four driver variants built; bare-metal run done (stock, rebuild, reference build, two partial variants, regression disks, revert); guest back on the signed stock driver with Driver Verifier off; qube e2e-u33f-blk still running on the test host; mail blocked in council round 2 (10 points), issue round 1 incomplete (1 valid review of 4).

## Session resume (long-lived RPC session after four print-mode runs ended in provider errors), 2026-12-15T09:35:50Z

skills loaded: qubes-description-quality (SKILL, security-writing, templates), qubes-submission-council, clear-human-communication, qubes-code-quality (C6-C7 mailing-list section) 2026-12-15T09:35:50Z
rules read again: /srv/lanes/rules/PROOF-RULES.md, CLARITY-RULES.md; JUDGE-QUEUE/README.md 2026-12-15T09:35:50Z
model of this session: anthropic/claude-fable-5-2 (lane.conf); checked against out.jsonl at the end
state found: no STATUS in the lane dir; mail blocked in council round 2 (10 points), issue round 1 incomplete (1 valid review of 4); the four throwaway qubes on the bare-metal test host are halted (the blk qube was stopped by another lane's reboot at 03:37 UTC); the Windows build VM is not running, its 26 GB disk is still in buildvm/ on the lab host; no council or lab job of this lane is running.

## Duplicate re-check (2026-12-15T09:55:07Z): none found

- win-pv-devel, December 2026 index: 82 messages (msg00000 to msg00081), the newest are our own of 11-12 Dec; no subject on xenvbd, sector-size or the SG list. Read with a fresh fetch of the index page.
- Upstream xenvbd master: still df4cd2c55715 (git ls-remote on xenbits).
- GitHub search, anonymous: QubesOS/qubes-issues "xenvbd" (7, none on this), "sector-size windows" (8, none), "windows block device memory backend" (38, none on this); QubesOS/qubes-vmm-xen-windows-pvdrivers "sector" (0), "xenvbd" (1: our closed PR #9); author:faycalbaklouti "xenvbd" (2: qubes-issues#11361 closed, pvdrivers#9 closed), "sector-size" (4, unrelated).
- JUDGE-QUEUE: only the two held EXP-U33 items this lane replaces (items/ plus held/ notes); nothing claimed or done for this bug.

## The Windows bugcheck 0x139 in the Driver Verifier logs (2026-12-15T09:55:07Z): not xenvbd

- Timeline from the logs: 20:11 UTC Driver Verifier (standard flags) on five driver names (xenbus, xeniface, xenvbd, xenvif, xennet) with the reference build of xenvbd; the qube stopped answering qrexec within a minute and was killed at 20:21 (no dump from that boot). The next boot answered for three minutes and stopped answering at 20:25:11; Windows logged bugcheck 0x139 (parameter 1 = 3, a corrupted LIST_ENTRY) for it at the following boot (21:54).
- Minidump 121426-14640-01.dmp copied out of the throwaway Windows qube at 09:42 UTC today (sha256 652f8116..., same hash inside Windows and on the test host; fetch-dump.log). Parsed with lab2/minidump_stack.py: the fast-fail exception is at xenbus.sys+0x1d05d, called from xenbus.sys+0x11d4f, called from xeniface.sys (+0xbc91, +0xbcb9, +0xab2d) on a system worker thread. No address inside xenvbd.sys is on the saved stack.
- So that bugcheck is in the shipped xenbus/xeniface <public-ip> under Driver Verifier and does not come from the reference change. With Driver Verifier on xenvbd.sys only (21:54 onwards), the reference build ran the test twice without a bugcheck (21:56 and 22:46; the 21:56 run carries the tag "stock" in its header because the driver exchange before it had failed, and its DRIVER line shows 9.1.0.301).
- Follow-up outside this lane: a tracker note on the xenbus/xeniface list corruption under Driver Verifier (not a security issue: inside one qube; no report to the list under the 15 Dec rule for Xen bugs that are not security issues).

## Models, from the transcripts (2026-12-15T09:55:07Z)

- EXP-U33 (finder): Claude Fable 5.2 33 messages (orientation only, per the cross-family review), Gemini 4 Neon 222, Gemini 4 Carbon 53.
- EXP-U33-ver (verifier): Claude Opus 5.5 76, Gemini 4 Neon 80. EXP-U33-XFAM: Claude Opus 5.5 52.
- This lane, attempts 1-2: every write and edit of the reference change, the build and run scripts, PLAN.md, the mail, the issue, both READMEs and the council answers came from Claude Fable 5.2 (direct or gateway). Claude Opus 5.5 set up and checked the Windows test qube, ran one early stock run (not published) and edited two harness copies. GPT 6.3 Astra only checked job state and wrote the internal handoff. Attempts 3-4 (Fable 5.2) ended in provider errors before any edit.
- This session: Claude Fable 5.2 for every message so far (checked in out.jsonl at 2026-12-15T09:55:07Z).

## Session resume (long-lived RPC session, writer gate on Claude Opus 5.5), 2026-12-15T10:52:04Z

skills loaded: qubes-submission-council, qubes-description-quality (SKILL, security-writing), clear-human-communication, qubes-code-quality (C6-C7, repo guide xen) 2026-12-15T10:52:04Z
model of this session: anthropic/claude-opus-5-5 (PI_MODEL); the writer gate moved this lane from Fable 5.2 to Opus 5.5 at 10:16 UTC
state found: no lab VM, build or council job of this lane running; the four throwaway qubes on the bare-metal test host are halted (another lane cloned the clean Windows snapshot at 09:56 UTC); the lock file there has no holder of ours; the Windows build VM is off, its disk is still in buildvm/ on the lab host; mail.src.txt (Fable 5.2, 10:01 UTC) answers the GPT and Neon points of mail round 2, the Carbon answers were still a placeholder; issue round 1 had one valid critique.
checks this session: published reference-change.diff applied to db1af4dede92 reproduces the five source hashes of build 9.1.0.301 in build.log; 9.1.0.302 = without frontend.c, 9.1.0.303 = without frontend.c and target.c (hashes). Every number in mail.src.txt matches logs 02-12. ff333379afaa (Tu Dinh) caches the 0x80/0x83 pages once for the lifetime of the frontend and warns on change. Upstream master still df4cd2c55715.
duplicate re-check 2026-12-15T10:52:04Z: win-pv-devel 2026-12 still 82 messages, no xenvbd sector-size thread; GitHub searches unchanged (qubes-issues xenvbd 7, sector-size windows 8, pvdrivers sector 0, ours xenvbd 2 closed).
council critics: Fable 5.2 critic calls are answered by Opus 5.5 at the moment (other items' round summaries, 10:29-10:47 UTC), and Opus 5.5 wrote this revision, so rounds on texts revised here run council.py with the pool narrowed to GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (work/council_nonself.py). The issue round-1 re-run reviews the unchanged Fable 5.2 text, so it runs the unmodified tool.


## Session resume (long-lived RPC session, writer Claude Opus 5.5 by the writer gate), 2026-12-15T22:04:16Z

skills loaded: qubes-submission-council, qubes-description-quality (SKILL), clear-human-communication, qubes-code-quality (C7 mailing-list section) 2026-12-15T22:04:16Z
model of this session: anthropic/claude-opus-5-5 (PI_MODEL)
state found: no STATUS; mail round 4 incomplete (1 valid critique of 3, 1 blocking point), issue round 2 blocking (3 valid critiques, 8 blocking points), issue-r3 draft unreviewed; no lab VM, build or council job of this lane expected (checked below).


### Checks this session (Claude Opus 5.5), 2026-12-15T22:05Z to 23:00Z

- Running jobs at the start: none of this lane (no council, build or lab job). The test host has the four halted throwaway qubes e2e-u33f-{win,win-snap,blk,mgmt}; no qube uses them as template, net qube or default disposable; the dom0 package-swap lock there belongs to another lane. The Windows build VM on the lab host is off; its disk buildvm/build-c.qcow2 (24.2 GiB, no backing file) is still there.
- Duplicate re-check 22:05Z: win-pv-devel 2026-12 index still 82 messages, none about xenvbd or sector-size; xenvbd master still df4cd2c55715 (git ls-remote); GitHub: qubes-issues "xenvbd" 7 (none on this), "sector-size windows" 8 (none), pvdrivers "sector" 0, "xenvbd" 1 (our closed #9), ours "sector-size" 4 (unrelated). None found.
- Code facts checked at master df4cd2c55715 (local checkout src/xenvbd): FrontendReadDiskInfo() reads "sector-size", "physical-sector-size" and "sectors" (frontend.c:867-873); TargetD0ToD3() sets XENVBD_CLOSED (target.c:1460) and TargetD3ToD0() sets XENVBD_ENABLED (target.c:1416) through FrontendPrepare() and XENVBD_PREPARED (frontend.c:1447-1452); grant path ASSERT3U at ring.c:752, bounce path ring.c:762-797 with the copy at 813-815; ff333379afaa caches the 0x80/0x83 overrides "exactly once through the entire lifetime of the frontend" and warns "backend inquiry data has changed, using cached value".
- Log facts used in the texts: 02 line 8 attacker_regions=20MiB+1MiB,24MiB+1MiB; line 9 BACKEND_LOOP=loop0; line 63 XS_WRITE_OK tool=xenstore-write; Get-Disk shows Number 3, XENSRC PVDISK, RAW; OPENED disk=3 for the write phase (line 76) and again for the read phase (line 163); the read at lba512=6144 returned the data from 24 MiB. 04: seven requests ok=True err=0. 07: all seven err=1. 08: three writes err=1117 about 25 s apart, 16 KiB write and 4 KiB read ok, 512-byte read err=87. 01-control (mutate=no) also prints IMAGE_READY and BACKEND_LOOP.
- run_attack.sh checked only by narrow greps of its setup and tool calls (not read in full): losetup -D and rm -f of the image before make_image.py; qvm-block detach; xl info, xl domid, xenstore-list, xenstore-read without sudo.
- Qubes pin: QubesOS/qubes-vmm-xen-windows-pvdrivers default branch b3a10ee8 ("version 4.2.1", 8 Dec) still pins xenvbd db1af4dede92 (GitHub contents API).
- style-check false positive (follow-up for the tool's owners): the log lines "DRIVER xenvbd.sys ver=<public-ip> sha256=..." fail as "public IP address '<public-ip>'", so the issue fold leaves those two lines out and gives their content in a note.
- Model mix of this lane's transcripts: attempts 6-9 wrote every text edit with claude-opus-5-5; claude-fable-5-1 appears only as failed calls (stopReason error, no content); attempt 9 also has gpt-6.3-astra (internal handoff only).
- Council: mail rounds 5 (blocking 4, GPT), 6 (incomplete, GPT stopped after its routing line), 7 (clean), 8 (running on the round-7 text with its non-blocking changes); issue rounds 3 (blocking 2), 4 (blocking 5), 5 (running).

## Same session after a context compaction, 2026-12-15T23:14Z

skills loaded: qubes-submission-council (SKILL.md changed 2026-12-15 23:01 UTC), qubes-description-quality (SKILL), clear-human-communication, qubes-code-quality (C7-C8) 2026-12-15T23:14Z
model of this session: Claude Opus 5.5 (PI_MODEL claude-opus-5-5; the retry engine moved the route from anthropic/ to ai-gateway-anthropic/ after a provider failure)
state found: mail round 8 (mail-r8.txt) has one valid critique, GPT 6.3 Astra with 0 blocking points ("ready after the non-blocking changes"); Gemini 4 Neon returned only its routing line and Gemini 4 Carbon an empty file, so its SUMMARY says incomplete. Issue round 5 (issue-r5.md) has one valid critique, GPT 6.3 Astra with 3 blocking points; both Gemini critics failed the same way. No council process of this lane is running; only old tail monitors on the round outputs.
rule change found: the council skill (23:01 UTC) and /srv/lanes/council.py (23:00 UTC) now run one critic per round (user, 15 Dec: "tone down the multi model verification abit, right now it's using too many models and back and forths"). council_result() returns clean when one valid critique from another family has no blocking points. council.py refuses rounds above 4 ("Hold the item for the orchestrator with the open points of the last round in SUMMARY.md and STATUS").
decision: no further council round for either item, and no new item ID or reused round number to get around the cap. Mail: queue mail-r8.txt unchanged, since its only valid critique has no blocking points (clean under the current council_result()), and any edit now would send bytes no critic saw. Issue: answer the three round-5 blocking points in RESPONSES-issue-round-5.md, prepare issue-r6 for the orchestrator, and hold the issue item.
check behind the trigger_bytes point (issue round 5, GPT): 02-shipped-driver.log line 82 is a 512-byte write (W3SECT_000, bufoff 0x0, ok) whose range at 8 times its offset has trigger_bytes=4096 (line 129). So the field counts bytes that carry the test's own data, which can be more than a request asked to write. other_nonzero (the leak count) doesn't depend on it. For the two lines the mail quotes, trigger_bytes equals the bytes the test wrote (4096 and 0).
code and log checks for the proof page: master df4cd2c55715 ring.c:752 (grant path) and ring.c:797 (bounce path) check that the entries fill the segment only with ASSERT3U; in 04-reference-build.log the four writes after the change finish within 2 ms (19:22:21.6005734Z to .6026340Z), all ok.

## Session resume, 2026-12-16T18:57Z (long-lived RPC session)

skills loaded: qubes-submission-council (SKILL.md 2026-12-16 18:20 UTC), qubes-description-quality (SKILL.md 16:19, style_check.py 16:21), clear-human-communication (16:19), qubes-code-quality (C7-C8, 2026-12-15 23:51) 2026-12-16T19:20Z
model of this session: anthropic/claude-opus-5-5 for all 49 working messages; anthropic/claude-fable-5-1 and ai-gateway-anthropic/claude-fable-5-1 one message each, both 404 errors with no content and no tool call.
state found: no STATUS (the previous one, the user's pause of 15 Dec, is STATUS.prev-20261216T185732Z); nothing of this lane running (no council, build or lab job); the aws lane dir was restored at 16:54 UTC without *.log, *.ps1 and the build disk, so proof-for-publish had lost logs 01-12, earlier-run/, the Driver Verifier page's two logs and the .ps1 programs.
rule state: council.py (2026-12-16 04:37) has MAX_ROUND = 3; a later round runs only after the orchestrator writes GRANT-ROUND-<n> in /srv/lanes/council/<item>/. Prose kinds (mail, issue, prose, reply) now run cut-only with a reader test; council_result() gives clean for one valid critique from another family with no blocking points.
new maintainer message: win-pv-devel 2026-12 msg00082, Tu Dinh, 16 Dec 13:28 UTC, answering our xenvif mail of 14 Dec: they "cannot accept patches without S-o-b, nor to adopt them in any way" and "welcome bug reports without a patch, ideally with a short description and a reproducer" (Cc Owen Smith, Cesaire Mounah).
duplicate re-check 2026-12-16T19:15Z: win-pv-devel 2026-12 index 83 messages and 2026-11 56, none about xenvbd or the sector size; xenvbd master still df4cd2c55715 (git ls-remote); GitHub: qubes-issues "xenvbd" 7 and "sector-size windows" 8 (none on this), pvdrivers "sector" 0, ours "xenvbd" 2 (qubes-issues#11361 and pvdrivers#9, both closed), ours "sector-size" 3 (unrelated). No duplicate.

### Done this session (Claude Opus 5.5)

- Proof folder restored on aws from the aws2 copy: 40 files, identical in work/proof here and in proof-for-publish and work/proof on aws (sorted md5 lists). Scan: no IPs, host, qube or lane names; only /home/user, test-host boot IDs and driver versions.
- Main proof README: `trigger_bytes` defined as the bytes of the test's own marked data, with the 512-byte example (02, lines 82 and 129); the sentence that Windows goes on sending 512-byte requests until it reads the capacity replaced with what the logs show; the 9.1.0.301 row says that every write and read completes at once (04: writes 19:22:21.6005734Z to .6026340Z, reads within 2 ms); Claude Opus 5.5 added to the review step of the model line. RESPONSES-round-8 and RESPONSES-issue-round-5 had announced these changes on 15 Dec, but that run stopped before making them.
- mail-r9.txt (sha256 2d6639c3ed5549d1f055f475b3063d2dcc9f163ec2f993f946263e6af33a2399): no pointer to the diff and no Signed-off-by sentence (msg00082), GPT 6.3 Astra's W4/T7 wording for the read side, `trigger_bytes` as in the issue, the Linux comparison and footnote cut. style-check --kind mail: 0 failures, 1 warning.
- issue-r6.md (sha256 8031c35869bea99a2f5342c9f56e8f9a22c8bb1c516324da8a8b3cb9366205c9): the closing disclosure in the one-sentence form, worded like qubes-issues#11416. style-check --kind issue with the title: 0 failures, 0 warnings.
- Dated addenda in RESPONSES-round-8.md and RESPONSES-issue-round-5.md, copied into both round folders on both hosts (the issue's round-5 folder had no RESPONSES.md before); PLAN.md update for msg00082.
- run_mail_r9.sh and run_issue_r6.sh were refused at 19:31Z: COUNCIL-ROUND-CAP, exit 4, no round folder created.
- Judge item drafts in work/queue-after-grant/ (made by make_queue_drafts.py), not in JUDGE-QUEUE.
- Test host: the four halted qubes e2e-u33f-{win,win-snap,blk,mgmt} removed under /root/e2e/LOCK, logged in SWAP.log from 19:34:24Z to 19:34:48Z (qvm-remove exit 0, none left; boot_id 7824a2b8-eb42-41a8-83e8-a7c58072aefd, KSM 0). The build VM disk on aws was already gone after the restore, and no process of it runs.
- WARN answers: mail S6 on the one-line `Models used:` disclosure (kept on one line as in rounds 7 and 8, because the checker fails each model name on a wrapped line); both proof READMEs S6 on their one-line per-step model lists (same reason); the issue has no warning.

