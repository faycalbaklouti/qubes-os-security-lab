# Plan: reporting the xenvbd live sector-size bug (two texts, two proof pages)

## Problem

A block backend can change `sector-size` of a connected disk in XenStore. xenvbd then sizes requests with the new value while Windows still issues I/O in the old block size, walks past the SRB's scatter-gather list and sends the backend pages of unrelated guest memory (shown live: a 4 KiB write arrived as 32 KiB).
The driver's maintainers (win-pv-devel) have to learn of it in a form they can act on, and Qubes OS users of Windows qubes need the workaround. Xen's SUPPORT.md says the Windows frontends trust the backend, so this is not a security issue for Xen; for Qubes OS it is one, because the backend can be a less trusted qube.

## Texts and who reads them

1. Mail to win-pv-devel (To the list, Cc Owen Smith and Tu Dinh, the two names in xenvbd's MAINTAINERS; Tu Dinh wrote the April 2026 sector-size series and the latest xenvbd commits, of November; Owen Smith reviewed and committed them).
2. Issue on QubesOS/qubes-issues, filed after the mail is in the list archive.
3. Two proof pages in our tracker that the texts link.

## Decision 1: form of the upstream mail

- A. `[RFC PATCH]` with the diff and no Signed-off-by (our usual form for Xen).
- B. A plain bug report: what breaks, who is affected, reproduction, cause, the shape of a fix in words, what was tested. No diff in the mail.
- C. A private report to security@xenproject.org.

Trade-offs: A repeats what the maintainer already declined. Tu Dinh on 11 Dec, about our xencrsh patches: "Lacking S-o-b means the patches cannot be accepted. I can rewrite Fix 2 using only your description." (win-pv-devel 2026-12/msg00075). C contradicts SUPPORT.md lines 559-563 ("bugs in the frontend which allow backend to cause mischief will not be considered security vulnerabilities") and our public-research rule.
Maintainers' preference: B, by msg00075.

## Decision 2: how the mail speaks about security

- A. Call it a vulnerability and ask for security handling.
- B. Say in two sentences that Xen doesn't count it as one, that I report it as a normal bug, and why Qubes OS users care. No argument with the policy.

Maintainers' preference: B. msg00075 opens with exactly this caveat, so the mail answers it before it is raised.

## Decision 3: order and size of the mail

Plain text, no headings, in this order: what breaks (first paragraph, no function names) / who is affected and the SUPPORT.md note / minimal reproduction as six numbered steps with the three decisive output lines / cause in four short points that name the functions / fix shape in three numbered points / what was built and run, and what wasn't / proof link / why there is no patch / AI disclosure with the model of each step. One example only; all logs stay on the proof page.
Alternative: a short pointer mail with everything behind the link. Rejected: the maintainer offered to work from the description, so the description has to stand without the link.

## Decision 4: the reference change I tested (Claude Fable 5.2 wrote it; built from the Qubes pin db1af4dede92 as 9.1.0.301)

- A. Keep the diff internal; the mail only describes the fix shape and says a change of that shape was built and run.
- B. Publish the diff in the proof folder as `reference-change.diff`, labelled as the change behind the test logs (no Signed-off-by, not a submission), and say so in one sentence of the mail, so the maintainer can choose not to open it.

Trade-offs: A keeps the maintainer away from unsigned code, but the "tested" claim then rests on a change nobody can see, and our tracker rule is that tested patches are public. B makes the test checkable; the cost is one sentence and a file he may skip.
My choice: B. Evidence of preference is indirect: msg00075 shows he will read a report and rewrite from the description, and he had the full unsigned diffs in front of him then.

## Decision 5: the Qubes issue

Short, Bug report template (priority mid, so not the Minor template), title without a component prefix and ending `[sec:mid]`. Brief summary opens with the four grounds (attacker and what they control, boundary, precondition, what was shown). Then six steps, one expected and one actual sentence with three verbatim lines, and under Additional information: workaround, affected versions, why Qubes counts it (device handling security page, QSB-082 for the same class in Linux frontends), the upstream report (`UPSTREAM_ARCHIVE_URL`, filled by the judge), proof link, `Models used:` and `Written with AI assistance.`
Alternative: a long issue that repeats cause and fix shape. Rejected: by ben's steer of 12 Dec the detailed explanation belongs with the fix and the issue stays short and points to it; here the fix is upstream's, because Qubes takes PV driver changes from upstream (QubesOS/qubes-issues#11361 was closed with that answer), so there is no downstream PR either.
One channel only: the public issue, not the Qubes security team as well.

## Decision 6: proof pages

- Main page `xenproject__xenvbd__live-sector-size-memory-leak` (both texts link it): this lane's run set on one host state (control, shipped driver, unmodified rebuild, reference change with 4096- and 512-byte disks, shipped driver again, two partial variants), the scripts, the build log, the reference diff (Decision 4), and the earlier independent run in a subfolder.
- Second page `xenproject__xenvbd__sector-size-and-sg-bounds`: the first run, with Driver Verifier on, which ended in a bugcheck. Its old patch file is not published: a Gemini model wrote it and one hunk breaks retry of transient shortages.
- Published logs name qubes by role (`win11`, `storage`) and carry no host or lane names.

## Decision 7: numbers the texts cite

Only numbers that are on the main proof page, from this lane's run with the shipped driver: one 4 KiB write reached the backend as a 32 KiB request at 8 times the offset, with 20,495 bytes of other guest memory, 4 KiB of them from another process's buffer; 0 bytes with the reference change. The earlier run (22,594 bytes, 16 KiB from the other process) is a table row on the proof page.

## Not claimed

Master df4cd2c55715 was read, not built or run (the same four code places). The read path would grant stale pages writable; no run showed guest memory being overwritten. The backend can't choose which pages it gets.

## Choice (recorded after council round 1; every point is answered in round-1/RESPONSES.md)

- Decision 1: B, a plain bug report with no diff in the mail (all three critics; msg00075).
- Decision 2: B, worded as the trust model: SUPPORT.md lists the Windows frontend as supported with the caveat that it trusts the backend.
- Decision 3: order changed to: what breaks, observed result with the tested tree and master, SUPPORT.md note with one clause on Qubes OS, cause as prose, fix shape as three numbered points with the measured effect of each, reproduction for any toolstack with the decisive lines, what was tested and what wasn't, proof link and the one sentence on the diff, why there is no patch, disclosure. Subject: "xenvbd: sector-size change on a connected disk sends unrelated guest pages to the backend".
- Decision 4: B. The diff is one separate file with its base in the header, never inlined; the mail says once that it is there for reference only.
- Decision 5: as planned, plus one fold with the observed trace, the limits under Additional information, and no citation of QSB-082 or the device handling page (ISSUES.md rule 9).
- Decision 6: two pages. The second one says that its middle arm ran an earlier prototype which is not published.
- Decision 7: as planned; the texts say that the request carried seven further pages, of which 20,495 bytes were non-zero.
- Added after the critics asked: an online resize and a Driver Verifier run with the reference build, so that the mail states results instead of leaving them untested.

## Update, 2026-12-16 (Claude Opus 5.5)

Newer evidence of the maintainers' preference: on 16 Dec, Tu Dinh answered our xenvif mail of 14 Dec on win-pv-devel (2026-12 msg00082). They "cannot accept patches without S-o-b, nor to adopt them in any way", and they "welcome bug reports without a patch, ideally with a short description and a reproducer".

- Decision 1 stands: a plain bug report with no diff in the mail.
- Decision 4 changes: the mail no longer mentions the diff and has no sentence on the missing Signed-off-by. `reference-change.diff` stays in the proof folder only as the definition of the test build, and the proof README says it isn't a patch submission.
- Decision 3: the mail now ends with what was tested and what wasn't, the proof link and the disclosure. Its subject since round 3 is "xenvbd: raising sector-size on a live disk can leak guest pages to the backend".
- Decision 5: the issue ends with the one-sentence disclosure (qubes-description-quality D2.1), and the proof page lists the model for each step.


## Hold fix of 2026-12-16T21:01Z: cut the issue's trace fold (orchestrator decision 2026-12-16 20:56Z)

The pre-judge held EXP-U33-F01-issue because its Additional information fold quoted the whole write-phase log (146 lines, 13,038 bytes). Plan: replace that fold with the decisive lines of the published `logs/02-shipped-driver.log` at commit c37a852, quoted unchanged, each omitted range marked with its line numbers, and a link to the complete log. Kept: the run header (Xen, dom0 and kernel versions, KSM off), the initial sector-size 512 and Windows' 512-byte view, the four lines of the change made from inside the storage qube, the 4 KiB write that Windows reports as successful, and the scan lines showing the 32 KiB at 8 MiB with a page of the other process's buffer. Dropped: base64 PowerShell command lines, console banners, the victim-pass lines, the other writes, the `secret_at` list and the read phase. The driver version lines move into a marker, because `ver=<public-ip>` trips style-check's IP rule. The paragraph that explained the old fold's omitted lines goes with them. Nothing else in the body or the title changes; the two placeholders keep the values the judge filled in (proof commit c37a852, archive msg00083). One cut-only round (round 7) on the new body, as the decision orders; no plan round, because the decision allows exactly one round.
