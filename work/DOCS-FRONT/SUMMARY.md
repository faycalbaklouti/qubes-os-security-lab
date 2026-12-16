# DOCS-FRONT: rewrite of the tracker front pages

This lane rewrote the three front pages of the public tracker `faycalbaklouti/qubes-os-security-lab` for clearer prose and a clearer rendered page: `README.md`, `SECURITY.md` and `advisories/README.md`. The publisher applies `docs.patch` through the tracker gate. Nothing was pushed, posted or mailed from this lane, and no VM or lab was started.

The item is held for the orchestrator. Council round 9, the last round that ran, had 13 blocking points from three critics. All of them are fixed in `docs.patch` and answered in `round-9/RESPONSES.md`, but no critic has checked the fixes yet. Since 15 Dec 23:23 UTC `council.py` runs one critic per round and stops after round 3, so it refused round 10 (`COUNCIL-ROUND-CAP`). Its comment quotes the user: "tone down the multi model verification abit". The section "Council" says what one more round needs.

## Files in this folder

| File | What it is |
|---|---|
| `docs.patch` | `git diff` of the three pages against the base commit (`3 files changed, 1241 insertions(+), 184 deletions(-)`) |
| `BASE.txt` | Tracker `main` at `32b422b233e5f617b298b99175dc80ff524f0dfe` (15 Dec, 23:30 UTC). The three pages are byte-identical there, in the previous base `6ba87e62` and in the lane's first base `32f9e19e`. `git apply --check` passed on the lab host's tracker at `ce988213` (16 Dec, after 00:02 UTC). |
| `FILES.txt` | The three changed files |
| `renders/` | For each page the desktop light screenshot before (base) and after, and one phone screenshot after, from `render_md.py`. The README screenshots stop at 16000 px. The full renders, the dark variants and the open folds are on aws2 in `/srv/lanes/DOCS-FRONT/render/final-20261216/`. |
| `NOTES.md` | Lane notes: every `skills loaded:` line, the round results, and the reflection-fork incident of 14 Dec |
| `PLAN.md` | The plan of round 1 with its options and the choice |

The council record is in `/srv/qubes-lab/runs/completion-20261212/COUNCIL/DOCS-FRONT/round-1` to `round-9`, each round with `PROMPT.md`, one file per critic and `RESPONSES.md`. Every round except round 2 also has `SUMMARY.md`.

## What changed, per file

### README.md

- The first screen now says what the tracker is (an independent, AI-assisted audit of Qubes OS 4.3.2, not an official bulletin), how many security effects it reproduced live and which of them Qubes fixed, and where to go next: official updates, self-checks and workarounds, the advisory index and the submissions page. The confidentiality note follows.
- Section 1 keeps the ranked table of the eleven live effects. Each row now opens with a bold title and the fix status in italics, then the effect with its attacker, setup and limits, then how it was proven with its evidence tier and lab assistance. The right column holds the advisory, the upstream issue and PR with their states, and the patches.
- New section 1a explains the four official bulletins (QSB-126 to QSB-129) in a table, with numbered steps to check, install, restart and verify, and the credit lines of QSB-127 and QSB-128.
- Sections 1b and 1c keep the 12 and 14 December findings as two-column tables (impact and proof, then upstream links).
- A "Recent changes" section carries the dated news of 14 and 15 December, with a table of the nine reports added on 15 December, and a pointer to the full history in the advisory index.
- Section 2 keeps one row per advisory, ranked, with its limits in the row. Where a later end-to-end proof covers part of a row, the row now names that run, its environment (bare metal, nested under KVM, or a KVM or QEMU guest) and what it did not cover, and links the proof. The 11 December audits, the 12 December wave, the QSB-precedent mapping and the instruction-pointer question follow, with long detail in folds that say what they hold.
- Section 3 is a table of the indexes and record pages, then "The audit in numbers", the package record behind the live tests (folded) and the review record (folded).
- All link targets moved to reference definitions at the end of the page. Every base link target, trace and permalink is kept.

### SECURITY.md

- The page now opens with what is published and that it is not official, then a "Where to start" table, and short sections: why everything is published, evidence levels, withdrawn patches, refuted and downgraded claims (a ledger table), reports sent upstream, contacting the Qubes security team, the official bulletins (a table) and credentials.
- The hand-kept pull-request table of earlier drafts is gone in favor of the generated submissions page.

### advisories/README.md

- The page now opens with what the reports are and what to do first, then a table of the five folders with their counts, one short section per folder, the instruction-pointer question with its pre-fix paths, the withdrawn claims with the source bugs that remain, the matching bulletins, and the dated status changes, each day in its own fold with a summary that says what changed.

## Facts corrected, with sources

Rounds 2 to 5 (earlier sessions of this lane; each round's `RESPONSES.md` lists its sources):

- QSB-130 (15 Dec) covers XSA-537 and XSA-538, which no report here describes, so "no bulletin after QSB-129" is gone (`QubesOS/qubes-secpack` `main` `030c4f22`).
- The XSA mapping: Xen `4.19.6-7` carries only the `11327-01` fix; XSA-542, XSA-548, XSA-550 and XSA-551 describe `11327-06`, `-04`, `-03` and part of `-05`; XSA-549 is Advisory 45 (`verification/xen-recheck-2026-12-12/xsa-542-551-mapping.md`).
- Issue and PR states (closed `#11317`, `#11323`, `#11324`, `#11326`, `#11327`, `#11329`; merged `qubes-core-qubesdb#86`, `qubes-linux-kernel#1426`, `qubes-core-admin#1009`; `#11391` reopened on 15 Dec) from `docs/submissions.md` and the GitHub snapshot.
- The maintainer-tracker counts of 14 Dec and the inventory of 11 Dec (`verification/maintainer-triage/README.md`), the 405 patch files of 10 Dec (`patches/verified/README.md`), and the 73 advisories of the instruction-pointer runs (66 older reports plus 7 retracted pages).
- Per-row limits restored where the drafts had dropped them: lab assistance for ranks 1, 4, 9 and 11, the Trace 39 baseline, the Arch template RPM builds, "no run-time workaround for PCI or Windows qubes", the Advisory 37 and `0013` evidence limits, and the folder-01 rule that applies to folder 01 only.

Round 6 (sources in `round-6/RESPONSES.md`):

- The Devuan row: only `/rw` lacks `nodev` in a running AppVM, and the 5-of-5 and 0-of-5 numbers describe a restart of `qubes-network` while `qubes-firewall` is down, not a clean stop (the audit page and its same-build retest, corrected on 12 Dec). The index no longer says Trace 64 closed that caveat.
- Advisory 07's trust change was shown live on bare metal on 12 Dec and filed as `qubes-issues#11398` (Advisory 07 and its proof README).
- Patch counts `s6` 23 and `p5` 15 (the folders and `patches/verified/README.md`).
- All 18 historical bundles in `patches/WITHDRAWN.md` are withdrawn in full.
- Trace 65: none of the 5 packets to the blocked name reached OpenBSD, and all 3 to the allowed name passed.
- The Whonix installer on Windows: a live Windows 11 run showed the recursive `where /r C:\` search never runs a planted file, and the upstream issue is now `[bug:low]` (coverage page and `proofs/Whonix__Whonix-Installer__5/README.md`).
- New upstream states: `qubes-app-yubikey#25` (open), `tasket/wyng-backup#311` opened by the Wyng maintainer, and `qubes-core-admin-linux#254` merged into `main` on 15 Dec at 18:59 UTC (GitHub API, PR record).

Round 7 (sources in `round-7/RESPONSES.md`):

- Eight reports were added to tracker `main` on 15 Dec between 17:05 and 17:29 UTC: five in folder `02` (two numbered 67, then 69, 75 and 76) and three in the new folder `04-community-projects`. The counts became 9, 69, 3, 3 and 7 retracted, with 18 active reports after the instruction-pointer runs (4 and 19 since round 9, below).
- Rank 1: the paired HVM qube keeps the read and write mapping, not the stubdomain (Advisory 00a, line 7).
- Rank 5: the live test injected audio into PipeWire in dom0 and used no physical microphone (Advisory 05-HIGH, line 107).
- `qubes-core-wg`: the gateway sent 1 ARP request and 11 WireGuard frames in Trace 63 (the audit page).
- Trace 61 used a Linux HVM as gateway, Trace 65 a real OpenBSD HVM with a name that resolves and only the patched firewall, and the `pf` rules were checked under QEMU/KVM (ledger and Mirage audit).
- Advisory 45: both review models passed `0001` to `0018`, and `0019` passed a separate review after a commit-message fix (post-saturation ledger §5, the `0019` review, the published patch file).
- The openQA and mirror bugs that have no security impact are named instead of whole projects, and `openqa-tests-qubesos#70` is added to the 14 December `[sec:low]` list (patch-folder claims table, Advisory 75).
- Repository state on 15 Dec at 21:52 UTC: Xen 4.19.6-7 in R4.3 `current`, while the fixed kernels and `qubes-gui-daemon` 4.3.20 were in `current-testing` and `security-testing` only (yum.qubes-os.org listings).
- Smaller facts: the USB keyboard setting fails only when a USB keyboard was detected, the 1c test arms per row, `qubes-os-helper#2`, 15 ledger items, 45 `.cast` recordings, and the evidence-tier labels (only 1 of 84 reports uses them).

Round 8 (sources in `round-8/RESPONSES.md`):

- Rows that still said "not tested live" now name the later end-to-end runs and link their proofs. These are Advisories 64 (the `qubes-os-helper`, QWT-NG testbed and `qubes-dispvm-fetch` fixes on bare metal), 40 (four Windows pull requests in a live Windows 11 qube on bare metal), 33 (the `split-ssh` filter and `qubes-video-companion#49`), 51, 54 (`mirage-qubes#84`), 56, 65, 53 (the `#11350` package test and `#712`), 61 (four fixes in Trace 66), 62 (the qusal `Endpoint` fix), 41 and 63. Each comes from its proof README and the proof index `proofs/README.md`.
- The 15 December table: the 67-MEDIUM-OPTIN driver comes from the upstream Xen PV drivers that Qubes Windows Tools installs, and the disk must come from a qube other than dom0 (lines 5 and 17). 76-MEDIUM-OPTIN used halted qubes on Qubes OS 4.3.2 as shipped, with a second run in a KVM virtual machine, and is not reported upstream (line 66 and its proof README). 69-LOW-OPTIN has no fix sent upstream (line 11), and 75-LOW links the open `openqa-tests-qubesos#70`.
- The Mirage firewall pull request #241 was merged on 13 December (`docs/submissions.md`).

Round 9 (sources in `round-9/RESPONSES.md`):

- Advisory 65: the Multiboot ELF fix booted only in QEMU/KVM, for GNU GRUB under BIOS and OVMF and for both TrenchBoot branches under BIOS. Only the second GNU GRUB fix, for the Xen command line, booted as PVH and PV qubes on bare metal, with an injected allocation failure (proofs `gnu-grub__grub__multiboot-xen-cmdline`, lines 15, 16 and 135, and `TrenchBoot__grub__issue-49-qemu`).
- Advisory 51: the `open-link-confirmation#6` proof covers item 15 of Advisory 62, so it moved to that row. Row 51 keeps `tor-control-panel#7`, run in a Whonix-Gateway 18 template clone.
- 67-LOW needs a free matching virtual function, a fix or workaround for `qubes-issues#9963` and a disposable the user creates from the restored disposable template, and was shown with an emulated card (its "Who is affected" section and line 9). 75-LOW needs an `openQArun` comment without `PR_LABEL`, which by default any GitHub user may post (lines 9 to 12).
- Advisory 61: the live tests showed stalled `qubes.GetDate` calls, not the exhaustion of the grant pool (Trace 66, and line 55 of the proof of `qubes-core-admin#1016`).
- Advisory 41: four YubiKey cases, and neither LightDM nor the screen locker was tested (the proof's result table).
- Later runs now named in their rows: `securedrop-workstation#2071` in a bare-metal dom0 (Advisory 55), `qubes-screenshooter#4` and `qubes-keepass#14` in a bare-metal dom0 (56), the usbip use-after-free with KASAN in two KVM guests with emulated USB, and the netback, blkback and blkfront bugs on bare metal (39, 48 and the precedent fold), `kloak#60` in a Debian KVM guest (52), `heads#2280` in QEMU (59), `usb-proxy#65` and `core-admin#1017` on bare metal and `antievilmaid#49` in a Fedora 41 virtual machine with a software TPM (61), and `rust-vmm#1` and `qubes-gentoo#41` on bare metal (62).
- Upstream states: quBSD fixed most of its #13 and #14 itself on 12 Dec (`ac75170` to `ff1a077`), and our #14 now holds only the paste-gate fix (proof `BawdyAnarchist__quBSD__14-rebase-ff1a077`). `qubes-shared-folders#29`, `ansible-qubes#23` and `qubes-pass#16` were merged (`docs/submissions.md`).
- Smaller facts: the pipe fix of Advisory 40 needs both `qubes-windows-utils#11` and `qubes-core-agent-windows#19` (proof of #19, line 3). The ansible-qubes controller reads `stderr` without a size limit, and the proof shows no out-of-memory kill. The `split-ssh` filter allows only key listing, signing and session binding.

Tracker commit `32b422b2` (15 Dec 23:30 UTC), which appeared during round 9:

- A fourth report in folder `04`, `01-MEDIUM-qubes-bsd-guests-openbsd-drop1-base-errata.md`, about the community OpenBSD 8.0 template. The README's 15 December counts and table, its index row, and the index's folder table, folder-04 section and instruction-pointer count (now 19 reports added after those runs) are updated, and the report has its own row.
- `0013` of Advisory 45 crashed the shipped Xen of Qubes OS 4.3.2 in 3 of 3 runs from the default `sys-net` and `sys-usb`, nested under KVM with emulated VT-d (proof `xenproject__xen__msix-desc-free-race`). The README said in two places that it was never triggered on a running hypervisor, and gave "The nested test system has no IOMMU" as the reason. Both places now describe the run, say that only a crash was seen and that bare metal was not tested, and link the proof.

State check at delivery: all 81 linked items that `docs/submissions.md` (15 Dec 20:54 UTC) lists as open are open in the GitHub snapshot of 22:47 UTC, none of the 29 merged or closed ones is in it, and the 22 inline state labels on the pages match the submissions list. The commits after `32b422b2` up to `ce988213` (16 Dec 00:05 UTC) add proofs for `qubes-issues#11399`, `#11401`, `#11402` and `#11405`, which the pages don't cite, and mirror lab data and ops files. None of them touches the advisories, the three pages or the submissions list.

## Not verified, kept as the base had it

- The Wyng row's `securedrop-client` counts `21+110+6+30`: Advisory 55 has "`257` passed" for the `securedrop-workstation` suite, but I found no place that writes out the client counts, so their unit is unknown.

## Follow-ups outside this lane

- Advisory 45 still says `0013` "has not been triggered on a running hypervisor" (line 53), and keeps it out of folder `01` only for that reason. The proof of 15 Dec triggered it nested under KVM, so the page and its placement need a fresh look by the advisory's owner.
- Advisory 62 still says nothing in it ran in a live Qubes qube and that no Gentoo, Whonix or Kicksecure qube was booted (lines 13 and 93). The proofs of `rust-vmm#1`, `qubes-gentoo#41`, `qubes-issues#11387`, `tor-control-panel#7` and `open-link-confirmation#6` record later runs.
- `advisories/02-outside-threat-model-worth-fixing/65-MEDIUM-...md` still describes the recursive `C:\` search of the Whonix installer as a cross-user escalation. The Windows 11 proof of `Whonix-Installer#5` supersedes it.
- The folder-04 index, `advisories/04-community-projects/README.md`, still lists only the three qubes-mcp pages.
- The bulletin table of `advisories/02-outside-threat-model-worth-fixing/README.md` (line 73) still says the Split-GPG trust change was "not shown live". Advisory 07 records the live run of 12 December.
- `qubes-issues#11391` carries the maintainer labels `security` and `P: major`, while the tracker files it as `[bug:mid]` in folder `02`. This lane didn't reclassify it.
- The README links the `docs/` folder instead of `docs/aws-qubes-lab.md`, because `style-check` fails on the provider name in that file name. Renaming the page with a stub, or exempting that path in the checker, would allow the direct link again.

## Checks on the final pages

`style-check --kind issue`: 0 FAIL on all three pages. SECURITY.md has no warning. The README has 5 WARN and the index 6, all W11 (three or more code identifiers in one sentence), and each keeps its identifiers for a reason:

- README lines 280, 283 and 285 are the package and version record behind the live tests, in its fold. The exact package names and versions are what a reader checks there.
- README lines 287 and 291 are the inventory of patch folders and patch files, which readers look up by those names.
- Index line 59 lists the seven retracted pages by number, and the numbers are their file names.
- Index line 96 (two sentences) names the Xen and QEMU patch folder and the three `libxl` patches that readers look up.
- Index line 98 maps XSA numbers to the `11327` sub-items, which is the content of the sentence.
- Index line 104 names the repositories and functions of the fixed source defects.
- Index line 108 gives the three review-only issue numbers next to their link.

`render_md.py --check`: 0 errors on all three pages. Its warnings are 7 long table rows in the README and 7 "unbreakable run" findings (README 4, SECURITY.md 2, index 1). The long rows are the per-row format settled in rounds 2 to 5, where each row keeps its limits and evidence. The unbreakable runs are measured on the Markdown source of reference links, whose rendered link texts are short. In the rendered pages no table scrolls sideways at 390 px (0 of 11, 3 and 8).

`verification/maintainer-triage/check_index.py` passes (89 linked issues, 4401 local review links), and its 10 unit tests pass. A pattern scan found no lab host names, IP addresses, instance IDs or internal lane names on the pages (its one hit was the word "draws"). I looked at the final screenshots of each page's first screen on desktop and phone, light and dark, with folds closed, and at the rows changed in round 9.

Process note: after a context compaction in this session, I edited the round-9 rows before reloading the four writing skills, which the lane rule asks for first. I reloaded them before writing this summary and re-read every sentence added in this session against the D0 checks. Two failed, and I fixed both. The first sentence of the new folder-04 row had 37 words and a heavy subject (S6 and S2). The Advisory 65 row had a 19-word subject (S2).

## Council

| Round | Kind | Valid critiques | Result |
|---|---|---|---|
| 1 | plan | GPT 6.3 Astra, Claude Opus 5.5 | blocking, 4 points |
| 2 | prose | GPT 6.3 Astra (8), Gemini 4 Neon (6) | cut off before `SUMMARY.md` when the fifth session ended; the Fable 5.2 and Carbon answers were not valid |
| 3 | prose | GPT 6.3 Astra | incomplete, 8 points; both Gemini critics timed out |
| 4 | prose | GPT 6.3 Astra | incomplete, 4 points; both Gemini critics timed out |
| 5 | prose (arbiter round) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 13 points |
| 6 | prose | Gemini 4 Neon | incomplete, 6 points; Astra failed, Carbon timed out |
| 7 | prose | GPT 6.3 Astra, Gemini 4 Neon | blocking, 13 points; Carbon timed out |
| 8 | prose | GPT 6.3 Astra (APPROVE), Gemini 4 Carbon (ready), Gemini 4 Neon | blocking, 4 points, all from Neon |
| 9 | prose | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | blocking, 13 points |
| 10 | prose | none | not run: `COUNCIL-ROUND-CAP` (stop after round 3) |

Every point of every round is answered in that round's `RESPONSES.md`. No round ended clean, so the item is held.

To allow one more round, the orchestrator writes `/srv/lanes/council/DOCS-FRONT/GRANT-ROUND-10` on aws2. The inputs are ready in `/srv/lanes/DOCS-FRONT/scratch/council10/`: the question, the three final pages, the round-9 responses and two screenshots. The question points the critic at a tracker checkout, so re-create it first, because this lane deleted its clone at the end:

```sh
cd /srv/lanes/DOCS-FRONT
GIT_LFS_SKIP_SMUDGE=1 git clone ssh://aws/srv/qubes-lab/tracker tracker
git -C tracker checkout -q 32b422b233e5f617b298b99175dc80ff524f0dfe
git -C tracker apply /srv/lanes/DOCS-FRONT/scratch/deliver/docs.patch
python3 /srv/lanes/council.py --item DOCS-FRONT --round 10 --kind prose --repo faycalbaklouti/qubes-os-security-lab --author anthropic/claude-opus-5-5 --question "$(cat scratch/council10/question.txt)" --context scratch/council10/round9-RESPONSES.md --context scratch/council10/readme-after-dec15-table.png --context scratch/council10/readme-after-adv65-row.png scratch/council10/README.md scratch/council10/SECURITY.md scratch/council10/advisories-README.md
```

I recommend granting that round. Rounds 8 and 9 each found real scope errors in rows, and the fixes for round 9 have not been read by anyone but their author. With one critic per round, one more round is cheap.

## Models

| Step | Model |
|---|---|
| Drafts of the three pages (14 Dec 19:28 UTC to 15 Dec 07:59 UTC, attempts 1 to 3) | Claude Fable 5.2 |
| Edits, attempt 4 (15 Dec 09:46 to 10:00 UTC) | Claude Fable 5.1, chosen by the writer gate |
| Edits of rounds 2 to 9, the round responses, this summary and the notes (from 15 Dec 10:33 UTC, attempts 5 to 9) | Claude Opus 5.5, chosen by the writer gate while Fable 5.2 access is constrained |
| Plan critique (round 1) | GPT 6.3 Astra, Claude Opus 5.5 |
| Prose critiques (rounds 2 to 9) | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon, as the table above shows per round |
| Mechanical checks | `style-check`, `render_md.py`, `check_index.py` (tools, no model) |

This ninth session ran only on Claude Opus 5.5: every model entry in its transcript names `claude-opus-5-5`, and no refusal-fallback model answered. Gemini models only critiqued and wrote none of the text. The footer of each page names the same writers and the same critics.
