# EXP-U39-XEN-FABLE: the EXP-U39 Xen MSI, MSI-X and IOMMU bugs under Xen's own policy

Three of the seven bugs are security issues under Xen's own rules, and each has a patchless bug report and a publish-ready proof folder. The reports for 08 and 02 are in the judge queue with a clean last council round. Since the orchestrator's decision of 17 Dec 01:45 UTC they go to security@xenproject.org alone, with no Cc, and say near the top that there is no embargo and that the tracker is public (section Route change of 17 Dec). The third, 09, was queued by lane EXP-U39-09-COUNCIL after its council finished.

- 08: an HVM guest can crash the host by racing reads of its MSI-X table with MSI-X disable. Queued: `JUDGE-QUEUE/items/EXP-U39-XEN-FABLE-mail-08.json`, council round 4 clean.
- 02: a guest that enables MSI while an MSI-X vector is mapped leaves the device without MSI-X for the next guest. Queued: `JUDGE-QUEUE/items/EXP-U39-XEN-FABLE-mail-02.json`, council round 6 clean, then the hold fix of 17 Dec (section below) with its own council, last round clean.
- 09: after a forced PCI detach, the old guest can read and set the MSI-X mask bits of the new owner. Lane EXP-U39-09-COUNCIL finished its council (round 10 clean, GPT 6.3 Astra) and queued it at 01:43 UTC as `JUDGE-QUEUE/items/EXP-U39-XEN-FABLE-mail-09.json`, with the planned text in that lane's folder. That item still names the route of 15 Dec (xen-devel, with security@xenproject.org in Cc); see item 3 of the decisions below.

The other four (01, 03, 04, 05) need the privileges of a device model over its own guest, which Xen's `AGENTS.md` 5.1 names as an ordinary bug. They stay in our tracker, and 04 didn't reproduce in this lab.

One thing is still open: the removal of this lane's lab VM on aws3, which hasn't answered since 15 Dec at 21:08 UTC (section Lab).

## Route change of 17 Dec (mail-02 and mail-08)

The orchestrator's decision of 17 Dec 01:45 UTC (last line of `ORCHESTRATOR-DECISIONS.md`, on the user's words "you can send to security but remind that there is no embargo and repo is public") sends every Xen security report to security@xenproject.org alone, as rule 1 of Xen's `AGENTS.md` asks. This session made exactly the change that decision allows after a mail's last prose round:

- Header: `To: xen-devel@lists.xenproject.org` and the Cc line (security@xenproject.org and the five `get_maintainer.pl` names) became `To: security@xenproject.org`, as in the XEN-KITS reports of 16 Dec.
- Body: one paragraph inserted right after the proof link, after the three paragraphs with the security grounds and before the reproduction steps: "There is no embargo. My whole tracker repository on GitHub is already public, including this finding and the proof page above." It is lines 28-29 of mail-02 and 23-24 of mail-08.
- Nothing else changed: From, Subject, the proof links and the `Models used:` line are as before. Claude Opus 5.5 wrote the two sentences, and that line already names it as the writer of the text.

| Mail | Last prose round | sha256 before | sha256 now | `style-check --kind mail` |
|---|---|---|---|---|
| mail-02 | hold-fix round 2 cut text (`5aff3dc5...`) | `5aff3dc5...` | `6ea7a6f0...` | 0 failures, 1 warning (S6, as before) |
| mail-08 | round 4 input (`570638f1...`), then the publisher's PROOF_URL replacement | `efe71261...` | `d9f4b6b4...` | 0 failures, 3 warnings (S11 twice, S6, as before) |

The diffs against the last prose round and against the files as queued, both style-check outputs, and the items as they were before are in `route-20261217/`; the mails as they were before are `mails/*.prev-20261217-route`. Both queue items were updated in place at 02:13 UTC: `target`, `mail_sha256`, the To/Cc and route sentences at the start of `notes` with one ROUTE CHANGE sentence, the byte-identical claim in `council`, a new `route_change` record and a `models` key for this step. Item 08 had no `models` record, so it now has one, taken from the section Models, by step below. There was no new council round: the decision allows exactly this change, and the mail judge checks the diff against the round's text.

## Hold fix of 17 Dec (mail-02)

The pre-judge (JQ-MAIL-XEN-U39-R, 16 Dec 03:20 UTC) held mail-02 only for the 15 Dec pause on new submissions. It asked for the XSA list and the security call to be checked against the mail text once the item was released. The orchestrator released it on 17 Dec at 01:09 UTC (`ORCHESTRATOR-DECISIONS.md`) with the route unchanged. This session answered the hold as follows. Each point, with its evidence, is in the `holdfix` field of the item.

- XSA list (01:23 UTC): XSA-552 is still the newest of the 550 advisories, and none covers an MSI enable during MSI-X use.
- Duplicates: none of the 120 xen-devel messages after msg01164 reports MSI or MSI-X trouble. tracker `docs/submissions.md` has no Xen MSI item, and the judge queue holds only our own items.
- Code: staging `bc0508cfb96d` has `msi.c` and `irq.c` byte-identical to `217b999d4264`, so every line number in the report still holds. The stable branches have no MSI commit since 14 Dec, and Xen's `AGENTS.md` and `SUPPORT.md` haven't changed. `get_maintainer.pl` at staging still names the same five people.
- Security call: sec:low stands, and the report's first three paragraphs carry the four grounds that match it.
- Claims: every log line the report quotes is in the published logs at tracker commit `61ee5d9cdb4b`.
- One wrong fact, fixed: the `Models used:` line left out GPT 6.3 Astra's review of the text. It now says "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon", as the 08 and 09 reports do.
- Council `EXP-U39-XEN-FABLE-mail-02-holdfix`: round 1 on `PLAN-holdfix-mail-02.md` (GPT 6.3 Astra, 2 blocking points, both taken into the plan). Round 2 on the mail and its title (cut-only with the reader test, GPT 6.3 Astra): clean, with 4 wording cuts taken. Both rounds are answered in their RESPONSES.md.
- After the hold fix the queued mail was byte-identical to the round-2 cut text (sha256 `5aff3dc5...`). The route change of 17 Dec then changed only its header and inserted one paragraph. The file as held is kept as `mails/mail-02-msi-enable-breaks-msix.txt.prev-20261217-holdfix`, and the item as held as `holdfix/item-mail-02-before-holdfix.json`.
- The item was updated in place, with a `models` record of one key per step. It is now newer than its hold verdict, so the pipeline judges it again.
- The style check of the final text gives 0 failures and 1 warning (S6 on the `Models used:` line, kept in one piece).

mail-08 has no hold-fix request for this lane: the pipeline set its verdict aside at 01:14 UTC for a new judgement. Its text already carries the full review line.

## Result

| Bug | Under Xen's policy | Shipped 4.19.6-7 | Only its change | Change reverted | Report | Queue |
|---|---|---|---|---|---|---|
| 08 descriptor freed while walked | security, sec:mid | crash in 3 of 3 runs | no crash in 1,200 s | crash | `mails/mail-08-msix-desc-free-race.txt` | queued |
| 02 MSI enable during MSI-X use | security, sec:low | next guest gets no MSI-X (control works) | next guest works | next guest gets no MSI-X | `mails/mail-02-msi-enable-breaks-msix.txt` | queued |
| 09 stale MSI-X table entry | security, sec:low | old guest masks dom0's interrupt, tablet not seen | the stale write doesn't reach dom0 | masking again | `mails/mail-09-msix-stale-entry.txt` | queued by EXP-U39-09-COUNCIL, old route |
| 01 VT-d multi-vector IRTE | ordinary bug (step 1) | dom0's AHCI entry overwritten | (all-seven build) kept | overwritten | none | none |
| 03 MULTI_MSI explicit pirq | ordinary bug (step 1) | crash | (all-seven build) `-EDOM` | crash | none | none |
| 04 MSI bind on a GSI pirq | ordinary bug (step 1) | not reproduced (`-EBUSY`) | - | not reproduced | none | none |
| 05 msixtbl on MSI-only device | ordinary bug (step 1) | crash | (all-seven build) `-EINVAL` | crash | none | none |

CLASSIFY.md has the policy quotes with line numbers at staging `217b999d4264`, both questions per bug, the code and versions, and the duplicate search. PLAN.md has the route, form, questions, subjects and recipients, and the decision after each council round.

## Decisions for the orchestrator and the mail judge

1. Route, settled on 17 Dec at 01:45 UTC: security@xenproject.org alone, with no Cc, as rule 1 of Xen's `AGENTS.md` asks and as the XEN-KITS reports went. The 02 and 08 mails carry it (section Route change of 17 Dec). This also settles the point GPT 6.3 Astra held as blocking in the plan rounds and in mail-09 round 3.
2. Sender. Rule 2 of Xen's `AGENTS.md` wants a human sender; the owner's rule is that all work stays AI-done and disclosed. Each report says so in one sentence.
3. 09 was queued at 01:43 UTC by lane EXP-U39-09-COUNCIL after its round 10 came back clean. Its planned text and proof folder are in that lane's folder. Its item and mail still say xen-devel with Cc security@xenproject.org, because they were written two minutes before the route decision, so 09 needs the same header change and no-embargo paragraph before it goes out. That is for that lane or the orchestrator: this lane's brief named only 02 and 08, and this lane doesn't edit another lane's files.
4. The 02 model line was fixed in the hold fix of 17 Dec. It now says "review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon", as the 08 and 09 reports do.
5. Subjects carry the `[kind:priority]` tag. That changed in this session: the user's rule puts the tag on every issue in every project, and the style checker fails a mail title without it.
6. Stub domain bugs. This lane reads `AGENTS.md` 313-317 as naming 01, 03, 04 and 05 ordinary bugs. XEN-KITS-PUBLIC reads the same texts as "security, step 1 disputed" for its ioreq kit. If Xen answers the ioreq report that a compromised stub domain is in scope, 01, 03 and 05 become reports (04 needs a reproduction first).
7. Hold on non-security Xen reports. Xen's `AGENTS.md` 5.5 asks for ordinary bugs to be reported in public on xen-devel, and Stefano Stabellini called patchless bug reports "very welcome" (msg01088). Our hold is the owner's decision of 14 Dec. If it is lifted for patchless reports, 01, 03 and 05 are ready as ordinary reports from this lane's logs.
8. EXP-U55-ver's two items (`EXP-U55-ver-xen-msix-desc-free-race`, `EXP-U55-ver-xen-msix-stale-entry`, in `items/` with held notes in `held/`) are replaced by this lane's 08 and 09 items and must not be sent. Their runs are folded into the proof folders under `earlier-runs/`.
9. The first record of 08 is tracker commit `d43756b8684e` (5 Dec, lane H3-xen-boundary). Neither that commit nor the H3 lane folder names a model, so the finding step of the model line names only the EXP-U39 and EXP-U55 finders.

## Corrections found while checking claims in this session

- The `-ENODATA` path of 02 came with `beb54596cfda` (2020, first in 4.15, "part of XSA-337"), not with `4245d331e0e7`; counting pciback's reference dates from `4245d331e0e7` (2013).
- The hardware domain sets the MSI-X table up again only while it owns the device, so by reading a device model in dom0 gets `-ENODATA` for the next guest too.
- For 02 the logic, not the text, is the same on `stable-4.19` to `stable-4.22`; for 08 and 09 the functions are byte-identical.
- For a guest with a stub domain, upstream libxl also sends no unplug request on a forced detach (the PCI backend entry belongs to the stub domain), which matches what the 09 runs showed.
- The 08 crash times are the harness's elapsed times (`wall_sec`), not fault times, so the mail no longer gives them; the proof README labels them.
- The proof READMEs now name, for each fact, the log that shows it: the shipped hypervisor's hash, the package and `rpm -V` clean in the earlier runs, the stub domain package and the Qubes source line that builds QEMU 9.0.2.

## Duplicates

None. For 02, checked again on 17 Dec at 01:23 UTC (the `holdfix` field of its item): the XSA list still ends at XSA-552, none of the 120 xen-devel messages after msg01164 reports MSI or MSI-X trouble, and the cited code is unchanged on staging `bc0508cfb96d`. Before that, checked on 15 Dec at 21:15 UTC: xen.git `staging` and `master` at `63ff34b475b8` (no change to the cited files since `217b999d4264`), `stable-4.19` to `stable-4.22`, the XSA list up to XSA-552 (released 19:21 UTC, a vCPU time area race), the xen-devel November and December indexes up to msg01167, our 34 December xen-devel posts (none on MSI or MSI-X), `tracker/docs/submissions.md`, ACTIONS.md and every JUDGE-QUEUE dir. Jan Beulich's October locking series ("x86/MSI: drop redundant checking", merged, and two patches on `physdev_unmap_pirq()` and `free_domain_pirqs()` under review) fixes none of the three. lore.kernel.org answers scripted searches with a bot check, so the list archive index was used. The judge should repeat the XSA and xen-devel check right before sending.

## Council record

| Item | Round | Critics that answered (blocking points) | Critics without an answer | Result | RESPONSES.md |
|---|---|---|---|---|---|
| plan | 1 | GPT 6.3 Astra (4), Gemini 4 Neon (4) | Claude Fable 5.2, (0); Gemini 4 Carbon, (0) | blocking | yes |
| plan | 2 | GPT 6.3 Astra (4) | Gemini 4 Neon, (timeout); Gemini 4 Carbon, (timeout) | incomplete | yes |
| plan | 3 | GPT 6.3 Astra (4) | Gemini 4 Neon, (0); Gemini 4 Carbon, (timeout) | incomplete | yes |
| mail-08 | 1 | GPT 6.3 Astra (3), Gemini 4 Neon (6) | Gemini 4 Carbon, (timeout) | blocking | yes |
| mail-08 | 2 | GPT 6.3 Astra (3), Gemini 4 Neon (1), Gemini 4 Carbon (0) | none | blocking | yes |
| mail-08 | 3 | GPT 6.3 Astra (1), Gemini 4 Neon (0), Gemini 4 Carbon (0) | none | blocking | yes |
| mail-08 | 4 | GPT 6.3 Astra (0), Gemini 4 Neon (0), Gemini 4 Carbon (0) | none | clean | yes |
| mail-02 | 1 | Gemini 4 Neon (4) | GPT 6.3 Astra, (0); Gemini 4 Carbon, (timeout) | incomplete | yes |
| mail-02 | 2 | none | GPT 6.3 Astra, (0); Gemini 4 Neon, (timeout); Gemini 4 Carbon, (timeout) | incomplete | yes |
| mail-02 | 3 | Gemini 4 Neon (2), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-02 | 4 | Gemini 4 Neon (0), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-02 | 5 | Gemini 4 Neon (0), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-02 | 6 | GPT 6.3 Astra (0), Gemini 4 Neon (0), Gemini 4 Carbon (0) | none | clean | yes |
| mail-02-holdfix (plan) | 1 | GPT 6.3 Astra (2) | none | blocking | yes |
| mail-02-holdfix (mail, cut and reader) | 2 | GPT 6.3 Astra (0 open reader points) | none | clean | yes |
| mail-09 | 1 | Gemini 4 Neon (5) | GPT 6.3 Astra, (0); Gemini 4 Carbon, (timeout) | incomplete | yes |
| mail-09 | 2 | GPT 6.3 Astra (2), Gemini 4 Neon (0) | Gemini 4 Carbon, (timeout) | blocking | yes |
| mail-09 | 3 | GPT 6.3 Astra (1), Gemini 4 Neon (0), Gemini 4 Carbon (1) | none | blocking | yes |
| mail-09 | 4 | Gemini 4 Neon (1), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-09 | 5 | Gemini 4 Neon (0), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-09 | 6 | Gemini 4 Neon (0), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-09 | 7 | Gemini 4 Neon (0), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |
| mail-09 | 8 | Gemini 4 Neon (0), Gemini 4 Carbon (0) | GPT 6.3 Astra, (0) | incomplete | yes |

A round is complete only with valid critiques from two model families other than the author's (Anthropic), which here means GPT 6.3 Astra and at least one Gemini critic. Every round's SUMMARY.md and RESPONSES.md are under `R/COUNCIL/<item>/round-N/`.

## Models, by step

From the transcripts (completed assistant turns per model; turns that ended in an error did no work):

- Finding: the finder lane EXP-U39 ran on Gemini 4 Neon (498 turns), Gemini 4 Carbon (112), Claude Opus 5.5 (66) and Claude Fable 5.2 (15). EXP-U55 (08 and 09 again) ran on Gemini 4 Neon (885 of 885). The cross-domain effect of 02 was found in this lane by Claude Opus 5.5, after Gemini 4 Neon pointed at the `used_entries` path in plan round 1.
- Verification: EXP-U39-ver (Claude Opus 5.5, and Claude Fable 5.2 before it declined; GPT 6.3 Astra ran 20 turns with no verdict), EXP-U55-ver (Claude Opus 5.5, 295 of 295), and this lane: Claude Opus 5.5 with 521 completed turns over all attempts (173 in this session up to 22:47 UTC), Claude Fable 5.2 with 24 in attempts 1 to 3. Claude Fable 5.1 (58 turns) and GPT 6.3 Astra (5 turns, attempt 1) appear only as turns that ended in an error.
- Tests, lab work and the internal test changes: Claude Opus 5.5.
- Texts (the three reports, the proof READMEs, CLASSIFY.md, PLAN.md, the RESPONSES files and this summary): Claude Opus 5.5, the writer while Claude Fable 5.2 access is constrained.
- Review: the council critics GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon (table above).

The 08 and 09 reports carry "Models used: finding by Gemini 4 Neon, Gemini 4 Carbon, Claude Opus 5.5 and Claude Fable 5.2, verification and tests by Claude Opus 5.5 and Claude Fable 5.2, review by GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon, text by Claude Opus 5.5." Since the hold fix of 17 Dec, the 02 report carries the same line.

- Route change of 17 Dec (this lane's session 14, from 01:56 UTC): Claude Opus 5.5 did every step (the header change, the inserted paragraph, the diffs, the style checks, the item updates and this summary). The session transcript has no message from any other model.
- Hold fix of 17 Dec (this lane's session 13, from 01:12 UTC): Claude Opus 5.5 did every completed step (the checks, the plan, the edit, the council answers, the item, this summary). GPT 6.3 Astra critiqued the plan and cut and read the mail and its title, and its 4 wording cuts are in the text. One Opus 5.5 message was flagged by the provider's safeguards and the turn was retried. The retries on Claude Fable 5.1 (anthropic and ai-gateway routes) ended in errors and did no work.

## Style check answers

- Each report: `style-check --kind mail --repo xen-project/xen --title "<Subject>"` gives 0 failures (for 02 and 08 checked again on their route-changed text of 17 Dec 02:08 UTC, outputs in `route-20261217/`). The S6 warning on the `Models used:` line stays in all three, because the disclosure rule wants that line in one piece. The 08 report also has two S11 warnings on verbatim Xen console lines, which can't be reworded.
- Each proof README: `style-check --kind issue` gives 0 failures. The warnings left are W11 on the code-history lines (README-02 also on the line naming the stub domain package), which name branches, commits, packages and files so a reader can check the claims, and S6 on README-09's model line.

## Proof folders for publication

Under `R/EXP-U39-XEN-FABLE/proof-for-publish/`, each with a README written by Claude Opus 5.5, logs, the reproducer source and scripts, scrubbed of lab host names, lab paths, lane IDs and addresses (`work/build_proofs.py`, 0 hits):

- `xenproject__xen__msix-desc-free-race/` (08; replaces EXP-U55-ver's folder of the same name)
- `xenproject__xen__msi-enable-breaks-msix-for-next-owner/` (02; its README links one log in the 08 folder by relative path, so both are published side by side)
- `xenproject__xen__msix-stale-entry-after-forced-detach/` (09; replaces EXP-U55-ver's folder of the same name)

The 08 and 02 folders are published (tracker commits `499ab267f850` and `61ee5d9cdb4b`), and both mails carry the README permalinks. The queued 09 item points to the 09 folder that lane EXP-U39-09-COUNCIL keeps.

## Lab

- Started by this lane: one private nested Qubes OS 4.3.2 VM, `u39xf`, on aws3 (KVM, emulated Intel VT-d with interrupt remapping, KSM on at L0). It used an overlay on `/srv/e2e/base/base-20261212.qcow2` under `/srv/e2e/u39xf/` and a user unit `dom0-mux@u39xf`. Builds of Xen 4.19.6 were made on aws2 (`work/builds`, `work/src`).
- State: aws3 and aws4 have answered neither SSH nor ping, from aws2, the lab host or e2e1, since 15 Dec at 21:08 UTC. SSH from aws2 still timed out on 17 Dec at 01:18, 01:45 and 02:06 UTC. So the VM and its files couldn't be checked or removed. The last logged state (17:07 UTC) is a reboot of the lab dom0 after the shipped hypervisor was put back. The stub domain images in the lab dom0 were restored at 15:35 UTC, and that dom0 lives only inside the VM.
- Still to do when aws3 is back: stop the QEMU process of `u39xf`, `systemctl --user stop dom0-mux@u39xf`, remove `/srv/e2e/u39xf`, and check `sh /srv/e2e/scripts/lab-capacity.sh`. No job of this lane runs on perf2bm, perf3bm, e2e1 or the shared labs.
