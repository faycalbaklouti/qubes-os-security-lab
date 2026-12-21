# DOCS-ADV67-RECHECK-20261221 lane notes

skills loaded: qubes-description-quality clear-human-communication qubes-code-quality qubes-submission-council 2026-12-21T08:43:48.531Z
model: claude-opus-5-5 (PI_MODEL; family.note says Fable unavailable at start, writer=anthropic/claude-opus-5-5)
host: qubes-lab-aws2 boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636

## Base

- Clone of ssh://aws/srv/qubes-lab/tracker at 08:43Z: detached HEAD eed12416d5dfac647d2a810e0fc971ea29cd9f6a (2026-12-21T08:43:45Z). The lab checkout's HEAD moved to 5d6126390bf4 (08:48Z); the advisory is byte-identical between the two (git diff --quiet). Its last change is db6166707 (18 Dec).

## Sources read

- R/XEN-RECHECK-20261221/RECHECK.md item 55; R/XEN-RECHECK-20261221-rev/REVIEW.md item 55 (agree; it called 4.2.2-1 "affected", which FACTS-55 removed as unproven); R/XEN-QI-PRIO-20261221/FACTS-55.final.md and PRIORITY.md section 55; R/XEN-QI-W-55/NOTES.md, SUMMARY.md and planned/body.md (the issue edit cites this page for 4.2.2-1/054c2e534d01 and the R4.4 pin).
- Proof folder README, build.log, logs 02 and 03.

## Checks done by this lane (21 Dec)

- xenvbd cloned from https://xenbits.xen.org/git-http/pvdrivers/win/xenvbd.git; master = df4cd2c55715 (git ls-remote).
- 054c2e534d01: FrontendBackend() -> __ReadDiskInfo() while Active (frontend.c:1837); only a zero sector size logs an error (857), the value is kept; BlkifRingPrepareReadWrite() takes CDB block numbers unconverted and sizes segments with the live SectorSize (ring.c:757-763); TargetReadWrite() checks only the extent (target.c:241); AdapterGetNextSGEntry() bounds the index only with ASSERT3U (adapter.c:1622; blob identical to db1af4dede92).
- db1af4dede92: FrontendBackend() -> FrontendReadDiskInfo() while Active (frontend.c:1787), power of two >= 512 accepted (885-891); ring.c:751-753 shift by the live SectorShift; same adapter.c. df4cd2c55715: frontend.c:1863-1869, ring.c:847-849, adapter.c:1675 as the page says.
- 9.1.0.300 (unmodified rebuild): build.log source hashes equal db1af4dede92's five files (LF); run 3 shows 32 KiB at 8 MiB, other_nonzero=18482.
- qubes-vmm-xen-windows-pvdrivers (lab clone, fetched 08:34Z): xenvbd pin 054c2e534d01 from 1ad9328 (2025-03-07) to e8097df (2026-04-15, -> 1f711c926299), ccdda95 (2026-05-21, -> 312f9fa760bf), e84be89 (2026-08-18, -> db1af4dede92) through b3a10ee (v4.2.1, 2026-12-08). master = main = release4.3 = b3a10ee. Tag R4.3.0 = v4.2.0-1 = 388c821c173f294812302318cd55da9c07ca63b7 (version 4.2.0).
- qubes-installer-qubes-os-windows-tools: R4.3.0 = v4.2.2-1 = 14c189e44fea (version 4.2.2, 2025-11-20); v4.3.0-1 = 90dcb223b225 (2026-12-08).
- yum.qubes-os.org r4.3 (09:0xZ): current has qubes-windows-tools 4.2.0-1, 4.2.1-1, 4.2.2-1; current-testing adds 4.3.0-1; security-testing none; r4.4 404.
- Packages downloaded (4.2.2-1 rpm sha256 117c446c..., 4.3.0-1 rpm sha256 71d73d8a...), ISO -> WiX bundle -> installer.msi -> cabinet (cabextract 1.11 unpacked into lane scratch, not installed). xenvbd.sys: 4.3.0-1 FileVersion <public-ip>, 105592 bytes, sha256 ab8487bf... (= tested file); 4.2.2-1 FileVersion <public-ip>, 105992 bytes, sha256 2630fc97.... Strings: 4.2.2-1 has "Target[%d] : Invalid SectorSize!" and "xenvbd|__ReadDiskInfo:" (only 054c2e534d01 has both; 1f711c926299 has the first only); 4.3.0-1 has "Invalid SectorSize %lu, defaulting to %u!".
- win-pv-devel 2026-12 archive: msg00083 has no follow-up; later messages 00084-00090 are other threads.
- GitHub (anonymous, 4 calls): #11420 open, 0 comments, labels by faycalbaklouti (16 Dec, template) and andrewdavidwong (17 Dec: C: windows-tools, C: windows-vm, affects-4.3). #11361 closed as completed 11 Dec with marmarek's comment "Batch hypercall series is in process of upstreaming, we'll update once it's fully there." The page's sentence on #11361 stays correct.
- New links checked: three xenbits commit pages, the 054c2e534d01 frontend.c#l1837 blob, two GitHub tree links: all HTTP 200. The ring.c#l757 blob link uses the same URL form.

## Edit, checks and council

- PLAN.md option B (sentence fixes plus one "Affected shipped packages" section, following advisories 04, 05 and 06 in folder 02).
- Render (render_md.py): before 0 errors / 1 warning; after 0 errors / 2 warnings. Both warnings count raw link markdown in table cells ([win-pv-devel](...) pre-existing, [`db1af4dede92`](...) new); the rendered cells show short text and the phone shot has no sideways scroll. A three-column table overflowed on the phone and was cut to two columns; a <br> try made the desktop wrap worse and was undone.
- style-check --kind issue: final 0 failures, 1 warning (S6 on the old "Models used" sentence, unchanged from before). A FAIL on "<public-ip>" read as an IP address was fixed by writing "version <version>"; two W11 warnings in the pin paragraph were fixed.
- Council round 1 (prose, docs.patch, author anthropic/claude-opus-5-5): clean; cut critic and reader openai/gpt-6.3-astra; 15 cuts: 8 taken (one in part), 1 rewritten, 6 rejected (unchanged sentences or heavy subject); RESPONSES.md in round-1.
- Council round 2: clean (same models); 13 cuts: 5 taken, 1 in part, 7 rejected. Round 3: clean (same models); 9 cuts: 2 taken as given, 7 rejected. RESPONSES.md in each round folder, copied to the lab COUNCIL folder.
- Final: style-check 0 failures / 1 WARN (S6, pre-existing models sentence); render_md.py --check 0 errors; docs.patch applies to base eed12416 and to lab HEAD 5c9e04bb.
