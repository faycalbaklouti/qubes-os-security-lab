# Plan: publish audit U53 (Split Browser bookmarks) in the tracker

Problem. Audit U53 checked an earlier code-review claim that bookmarks planted by a compromised disposable are a medium security issue in Split Browser 0.17.5. Two live runs (Qubes OS 4.3.2 as a KVM guest with three browsers; bare metal with KSM off) and a script test confirmed the behaviour but showed no security impact, and the second run added three UTF-8 chooser facts and a gap in the prototype patch. All of it sits only in lane records; the tracker has to show it with raw logs.

Facts that bind the plan (checked, not assumed):
- The publisher runs `git apply --3way` on docs.patch, which implies `--index`, so a PNG inside the patch can land as a raw blob past the LFS filter (FINDINGS-EXP-U34 saw that in 2 of 4 runs). Image links aren't checked by the gate; links to missing files are.
- Neither finding meets the claim bar for a security issue (no code ran, nothing left the disposable, opt-in package, user action needed), so no advisory page and no `advisories/04-community-projects/` folder.
- No existing tracker proof folder or submission covers split-browser (submissions.md, GitHub snapshot of 15 Dec 14:13 UTC, judge queue all checked).

Decision 1: where things go
- A. One proof folder `proofs/rustybird__qubes-app-split-browser__planted-bookmarks/` with `kvm-guest/` and `bare-metal/` for the two runs, plus `harness/` and `patch/`; one audit notes page `docs/audits/exp-u53-2026-12-14.md`.
- B. Two proof folders, one per run.
- C. An advisory page in `advisories/02-...` as hardening.
Choice: A. One finding, one folder, as the brief asks; the two runs share the patch, harness and package hashes. `rustybird` as owner, like the existing `rustybird__qubes-split-dm-crypt__cleanup-and-detach`. C would put non-security hardening of a contrib package among advisories, which the brief reserves for security findings.

Decision 2: screenshots
- A. Leave them out. B. Text-only docs.patch; six curated PNGs (title bars with the lab qube name covered) in a media tree with an embed patch for one LFS-aware step. C. PNGs inside docs.patch.
Choice: B, as FINDINGS-EXP-U34 decided after its council. The README states the observations in words and says the screenshots follow in a separate commit; the embed patch replaces that sentence.

Decision 3: raw files
Publish every log and tab dump a claim rests on, scrubbed only of lab host names, lab qube names (to role names, the finder's own mapping) and run names; verify that each file the finder had already scrubbed equals the scrub of its raw source. Leave out the lab driver scripts (they reach dom0 through our hosts' own channels; every command they ran is echoed in the logs) and two sections of the second run's static log that only checked our own records. Add the setup and package-swap logs that back version and `rpm -V` claims, and a tested self-check script for readers.

Decision 4: verdicts where the runs differ
The second run wins and the audit page has a short table "What the second run changed". Own re-checks added: the swap ran in the shared template, not the persistent qube; only the first run injected ESC, U+2028, U+061C, U+200F; the login regression failed on timing in one run and passed in a later one; failed runs are named "stopped" because no log records their cause; the 40 KB round-trip claim was dropped (no published test backs it).

Decision 5: reading order
README: what was shown, limits, UTF-8 part, result tables with folded verbatim excerpts, what ran where, how to reproduce, a reader self-check, regression, the prototype patch, not tested, files. Audit page: result first, what was audited, how, findings table, earlier claims table, one section per finding, second-run corrections, clean list, not assessed. Model line last on both, from the lane transcripts; author is Claude Opus 5.5, the model this session runs on.

What the readers of this tracker would prefer: plain English, the outcome first, raw traces one click away, honest scope (tracker AGENTS.md section 4, the brief), and nothing that reads as a security claim without the evidence for one.
