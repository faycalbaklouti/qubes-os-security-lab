# PLAN: public xen-devel bug report for EXP-U56-F01 (FRED, ERETU #PF event data)

## Problem

With FRED, when ERETU back to a 64-bit PV guest faults with #PF, `handle_eretu_event()` (xen/arch/x86/traps.c) copies the event data the wrong way, so the guest gets the per-CPU event data of whichever PV vCPU last entered Xen from ring 3 on that CPU instead of its own fault address. An unprivileged PV domU can thus receive other domains' page-fault addresses, including PV dom0's kernel and user-space ones (shown on emulated FRED, not on FRED silicon).

## Facts the texts may use (all checked this session or in the two lane records)

| Fact | Source |
|---|---|
| Line at staging 217b999d4264:2552, stable-4.22 0de4c39a865c:2578, RELEASE-4.22.0/4.22.1:2578, stable-4.21 ae2d74419311:2576; still present at today's heads | xen.git clone, `NOTES.md` |
| Introduced by 99edc6c2a0f5 ("x86/pv: ERETU error handling", Andrew Cooper); in 4.22.0, 4.22.1; backport 6ad825078ee9 in 4.21.1-4.21.3; not 4.21.0, 4.20, 4.19 | `git tag --contains` |
| FRED default true on AMD (286059a3bbc7); "fully supported on AMD hardware", Intel "tech preview ... not security supported"; SUPPORT.md has no FRED entry | xen-command-line.pandoc at stable-4.22 and staging |
| Finder runs (Bochs 1a795b1c94c3, wildcat_lake, 1 CPU): 1 vCPU FAILURE cr2 0 vs SUCCESS; 2 vCPUs 375/20,000; two domUs 272/50,000; swapped line and fred=0: 0 faults; shipped R4.4 hypervisor 79/50,000 | EXP-U56 proof-held logs |
| Verifier (other model family, own builds): same results; staging 3ddf525d3708 fails; PV dom0 to unprivileged domU: 12 dom0 addresses in 250,000 returns on stock (1 ASLR user, 1 fixed user, 10 kernel direct-map), 64 on the R4.4 hypervisor, 0 with swapped line or fred=0; PV64 regressions pass | EXP-U56-ver logs |
| Nothing found on xen-devel (Jun 2025 to msg01160 Dec 2026, marc.info, mail-archive), no XSA to XSA-551, nothing in tracker or queue | `NOTES.md` |
| Recipients by `get_maintainer.pl -f xen/arch/x86/traps.c` at staging: Jan Beulich <email>, Andrew Cooper <email>, Roger Pau Monné <email>, Teddy Astie <email>, xen-devel | worktree run |

## Decisions, options, and the maintainers' preference

1. Channel. (a) To xen-devel, Cc security@xenproject.org and the four above; (b) security@ only, private. The user decided (a): our research is public from the start and we never promise private-first reporting. Evidence it still fits Xen: Stefano Stabellini (xen-devel, 15 Dec) asks for bug reports with a short description and reproducer; Xen's security policy negotiates an embargo only for issues not already public, and the Cc lets the team decide on an advisory (XSA-549 was handled after a public report). This contradicts rule 1 of Xen's AGENTS.md (private first); the mail states the public status plainly, once, without arguing. Optional Cc: Marek Marczykowski-Górecki (Qubes OS lead, xen-devel regular) because the mail names Qubes R4.4; recommend yes.
2. Subject. (a) `x86/fred: #PF on ERETU gives PV guests other domains' page-fault addresses`; (b) the finder's `x86/fred: #PF on ERETU to a PV guest carries stale event data`; (c) either plus `[sec:low]`. Xen subjects are `component: summary` (docs/process/sending-patches.pandoc), our 44 earlier xen-devel threads carry no tag, and nothing on the list labels by tag. Choose (a), no tag; the tag goes into the queue item.
3. Shape and order. (a) Xen AGENTS.md 5.4 order, tight: summary with the four grounds, public sentence with PROOF_URL, where the bug is, limits, affected versions, how to reproduce and how to check a fix (one setup block, one 3-row table, one verbatim excerpt), the fix in words, workaround, model line; (b) a 150-word note pointing to the proof page. Xen's own 5.4 list names the facts a security report must carry, and an archived mail should stand without the link, so (a).
4. No patch. The mail quotes the one faulty line so readers find it, describes the fix in words (copy from the fault frame into the guest frame, like the four lines after it) and has no diff or corrected line. The proof folder also has no .diff: the swapped test arm is described in words. Evidence: Stefano's 15 Dec answer and our rule "no attached, inline or [RFC PATCH] diff".
5. Visible results. Rows: stock FRED, line swapped FRED, stock fred=0. Columns: one vCPU, two vCPUs of one guest, PV dom0 to an unprivileged domU. The two-domU run, staging and the shipped R4.4 hypervisor get one sentence each; every log is in the proof folder.
6. Qubes framing, one sentence in the grounds: Qubes OS R4.4 (in development) runs Xen 4.22 with a PV dom0 and PV stub domains, so a compromised stub domain or an opt-in PV qube is the attacker there; R4.3 (Xen 4.19.6) has no such code.
7. qubes-issues ticket: (a) none now; after the xen-devel archive link exists and the Xen team has answered, a separate item decides whether R4.4 needs a short pointer issue (as EXP-U33-F01 kept its issue draft apart from its mail); (b) file now. Qubes takes Xen fixes from Xen (qubes-code-quality C0.6) and R4.4 is unreleased, so (a).
8. Kind and priority for the queue item: `[sec:low]` suggested (needs FRED hardware with FRED on, PV attacker and victim on one CPU, timing; leaks addresses and status bits, never memory; R4.4 unreleased, R4.3 unaffected). Council to judge low against mid.

## Proof folder `xen__x86-fred-eretu-event-leak/`

README.md written now from the facts above (grounds first, am I affected, workaround, cause, results with folded traces, reproduce and check-a-fix steps, model line). Copied with lab names, lane IDs, lab paths and boot IDs replaced: the finder's tests, scripts, hashes and run logs; the verifier's run logs (finder-built runs and dom0 runs), its probe, dom0 program, dom0 init and probe config (recovered from its transcript, last versions before the dom0 runs) and run scripts. No binaries, no .diff, no Gemini-written prose.

## Model line (from transcripts on aws2)

`Models used: finding, tests and emulator runs by Claude Opus 5.5, log recheck by Gemini 4 Neon, verification and the dom0 test by Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5, review by <critics that completed a round>.` then `Written with AI assistance.` The review list is checked against the "actual" column of the final rounds' SUMMARY.md.

## Choice after council round 1 (answers in round-1/RESPONSES.md)

- Channel 1(a), the owner's decision: To xen-devel; Cc security@xenproject.org, Jan Beulich <email>, Andrew Cooper <email>, Roger Pau Monné <email>, Teddy Astie <email>, Marek Marczykowski-Górecki <marmarek@invisiblethingslab.com>; From faycalbaklouti <uugzozefng@proton.me>. One plain sentence says the research is public and goes to the list and the security team together; Stefano's msg01088 is cited for the format only.
- Subject: `x86/fred: #PF on ERETU gives PV guests fault addresses of other domains`, no tag.
- Shape 3(a), Xen AGENTS.md 5.4 order, plain text under 75 columns: grounds in Xen's terms first (observed vs code reading, emulated Intel model with fred=1, x86-64 only), then a short Qubes R4.4 note marked untested on Qubes with FRED hardware (R4.3 unaffected), public sentence with PROOF_URL, where (file, function, lines at RELEASE-4.22.0 and staging, introducing commit, entry-to-fault path), limits, affected versions incl. 4.21 status, reproduce and check a fix (table: one vCPU, two domUs, dom0 to domU), fix in words, why no patch, workaround, model line.
- No patch, no corrected line anywhere; the proof folder has no .diff and leaves out the verifier's build script.
- qubes-issues: none now (7a).
- Queue tag `[sec:low]`.
- Added after round 1: a published-steps run of the dom0 test from a fresh copy of the proof folder (9 dom0 addresses on stock with FRED, none with the swapped build or fred=0), so the recovered dom0 files are checked.

## Continuation by EXP-U56-F01-WRITER-A2 (15 Dec, 22:15Z)

The plan round (COUNCIL/EXP-U56-F01-WRITER/round-1) and its answers stand, and the choices above are unchanged, so they don't go to a new plan round.

1. Mail: the arbiter round (COUNCIL/EXP-U56-F01-WRITER/round-5) was clean with only non-blocking points. All were applied and answered in its RESPONSES.md, and the branch heads were refreshed. marmarek's 15 Dec steer (a concise what-and-why for the package maintainer, with testing information after it and kept apart) fits shape 3(a): the report part ends at the workaround and the test part follows it. The first-set narration, the repeated "I expect" sentence and the list of untested event-data kinds are gone. The short pointer mail (3b) stays rejected: Stefano asked for a description and a reproducer, and an archived security report has to stand without the link.
2. README: the arbiter round (COUNCIL/EXP-U56-F01-WRITER-README/round-5) blocked on 4 points. As the council skill asks, the author follows the arbiter on each; all were fixed and answered.
3. One confirmation round on each final text under this lane's names: EXP-U56-F01-WRITER-A2 (mail) and EXP-U56-F01-WRITER-A2-README (README), round 1, author anthropic/claude-opus-5-5, context CONTEXT-a2-round1.md plus both round-5 RESPONSES.md. Another round only if one blocks.
4. Queue JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json (kind mail, target xen-devel, planned and proof paths in this lane dir) with the tag [sec:low]. The qubes-issues pointer still waits for the archive link and the Xen team's answer (7a).


## Answer to the pre-judge hold (JQ-MAIL-XEN-U56-R, 15 Dec 23:15Z), 17 Dec

The judge held the mail only because it still carried the PROOF_URL placeholder and found no published proof page. The page is already published: tracker commit 30df593d4b5621e0f37277967c9616f3d70324d6 ("findings: write up exp-u56", 16 Dec 00:48Z) added proofs/xen__x86-fred-eretu-event-leak/ and is an ancestor of origin/main eb0c1134 (17 Dec 01:03Z). The judge checked on 15 December at 23:15 UTC (origin/main 499ab267). The page was published on 16 December at 00:48 UTC, after the hold.

Checked on 17 Dec:
- Its README.md is byte-identical to the council-approved one (sha256 9116687215bc4e6df319361d8e40453974c3c4e2c666e52ddf280eda96ceefd0, the proof_readme_sha256 field of JUDGE-QUEUE/items/EXP-U56-F01-WRITER-A2.json), and every file shared with this lane's folder is identical. The published page has more: the full serial logs and a build/ folder with hashes and the Xen config. README line 306 says each run folder holds the full serial log, so the published page is the one that matches the README.
- public_scan.py --path proofs/xen__x86-fred-eretu-event-leak at origin/main: 298 text files, 0 hits.
- Every log the README links exists at 30df593d4b5621e0f37277967c9616f3d70324d6. The raw README at that commit loads without login (HTTP 200, same sha256).
- docs/submissions.md has no entry yet. That is expected: it lists what was sent, and this mail hasn't gone out.

Planned change, nothing else:
- Mail: replace the single literal token PROOF_URL (alone on line 57; the hold says line 56) with https://github.com/faycalbaklouti/qubes-os-security-lab/blob/30df593d4b5621e0f37277967c9616f3d70324d6/proofs/xen__x86-fred-eretu-event-leak/README.md
  (the blob permalink of README.md at the publishing commit, as the judge asks). Options: (a) this blob permalink, (b) the tree permalink of the folder, (c) a short-sha form to stay under 75 columns. (a) is what the judge asked for. The URL is a single token on its own line, and splitting it would break it, so the over-long line is accepted.
- No republish: publish_proof.py would copy this lane's smaller folder over the published one and drop the serial logs the README promises.
- Check: diff against the queued text shows exactly that one line. Run style-check --kind mail again, record the new sha256 in the item, add a note for the judge that it should re-read xen-devel from msg01173 and the XSA list from XSA-553 (this lane has no list access beyond the public archive), and touch the item so it gets judged again.

## Route change to security@xenproject.org (17 Dec, 02:09Z)

Orchestrator decision of 01:45Z (user: "you can send to security but remind that there is no embargo and repo is public") and the mail judge's route hold of 01:55Z. Allowed after the last prose round: the To/Cc headers and one or two sentences near the top that say there is no embargo and that the finding, its proof and the tracker are public, with the proof page link.
- Headers: To security@xenproject.org, no Cc. The decision says alone, rule 1 of Xen's AGENTS.md says "nowhere else", and the four XEN-KITS reports went without Cc; the security team decides whom to involve, so the five individual Cc's go.
- Placement: (a) replace the old sentence in place, after the fourth paragraph; (b) a second paragraph, as in the XEN-KITS reports the team already has. Chosen: (b), because the judge found the old place not near the top. The proof-page sentence and the link move with it unchanged.
- Wording: "There is no embargo. I've already published the finding, its proof and the rest of my audit in a public GitHub repository." "I" as subject keeps the subject short (D0 S2).
- No council round: the decision has the mail judge check the diff against round 4 instead.
