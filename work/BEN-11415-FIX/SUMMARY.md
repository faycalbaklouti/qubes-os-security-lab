# BEN-11415-FIX: the PR that fixes QubesOS/qubes-issues#11415

## Result

A one-commit PR for QubesOS/qubes-antievilmaid is ready for the pre-judge and the executor:
`R/JUDGE-QUEUE/items/BEN-11415-FIX.json` (R = /srv/qubes-lab/runs/completion-20261212).

| | |
|---|---|
| Target, base | QubesOS/qubes-antievilmaid, main (c085d776c499618cffbb4de062a43c39dd85920d) |
| Title | Stop using deprecated GRUB version_find_latest [bug:low] (tag proposed; the pre-judge decides) |
| Branch | grub-version-sort |
| Head commit (unsigned) | 90971efde20045f5a13e1c4440f4f172e4b8d4b4 |
| Tree (shape round 4: ship) | 448417784ed0aec99668919ade69992e9e74c1d7 |
| Bundle | R/BEN-11415-FIX/qubes-antievilmaid-grub-version-sort.bundle, sha256 5719047260103a38afcb9466ca9068ebc12df4ebbe0e490bd515fa179351dafc |
| Body | R/BEN-11415-FIX/pr-body.md, sha256 e7265677810152fc65976d926ab7d798ceebcb549fb57019d0bdcab9f9dd3129, 60,042 bytes (PROOF_URL stands for the proof folder) |
| Proof folder | R/BEN-11415-FIX/proof-for-publish/QubesOS__qubes-antievilmaid__grub-version-sort/ (59 files, README by Claude Opus 5.5) |
| Council | R/COUNCIL/BEN-11415-FIX/round-1 to round-8; round 8 (prose) clean on the queued bytes |

The warnings come from the Anti Evil Maid script `etc/grub.d/19_linux_xen_tboot`, which picks each Xen file and
each kernel with `version_find_latest`; GRUB 2.12 deprecated it and the two helpers it calls, and GRUB 2.14
removed all three (04d2a50f, first tag grub-2.14-rc1). The fix sorts both lists once with `version_sort`, as
GRUB's `20_linux_xen` has done since 32d97497, with `.~2`/`.~1` markers (no space, so `sort -V` keeps ignoring
file suffixes) and `tac` (GRUB 2.06 ignores `-r`). 10 insertions, 8 deletions in one file. No GRUB bump, as ben
asked.

## Evidence (end to end, built as shipped)

Fix RPM built with the repository spec in a Fedora 41 container (sha256 3fa6cf19...; the same build of
unmodified main reproduces the shipped script byte for byte). Installed with dnf on private R4.4 and R4.3 labs
(KVM, nested, KSM on at the host, no timing or memory claims), through three states on one boot each: shipped
package, fix, shipped package again. Every command and its complete output are in the transcripts
(harness/verbatim.sh; R4.4 dom0 boot_id a4ff378c-1f24-43e9-bcb7-cf42c0908ca9, 13:30-13:37 UTC; R4.3 dom0
boot_id 13e28a56-7d43-4afa-8257-ef188a9624da, 13:29-13:34 UTC).

| Check | Shipped | Fix | Shipped again |
|---|---|---|---|
| R4.4 `grub2-mkconfig` deprecation warnings | 30 | 0 | 30 |
| R4.4 kernel reinstall (`qubes-dom0-update`) | 30 | 0 | not rerun |
| R4.4 dnf output of the package switch | n/a | 0 | 30 |
| R4.4 and R4.3 grub.cfg, installed /boot and six layouts | reference | identical | identical |
| No-Xen layout | rejected by grub2-script-check | same output | same output |
| R4.4, helpers deleted from a 2.12 library copy | exit 127 | exit 0, same grub.cfg | not rerun |
| R4.3 deprecation warnings | 0 | 0 | 0 |

Controls: stock R4.4 dom0 (no pvgrub2 package) 0 warnings; AEM installed with only this script disabled: 0
warnings and the stock config. Order checks: 0 differences in 511 + 255 + 127 + 127 lists of names Qubes
installs. Lint on the final tree: `sh -n` clean, `shellcheck -s sh` 70 -> 62 findings with no new kind, both
shellcheck commands of the CI check job clean (shellcheck 0.9.0). Not tested: an AEM boot on TPM and TXT
hardware (none available); the boot reads only the byte-identical grub.cfg. pvgrub2 isn't touched, so no qube
boot path changes.

## Duplicates

Checked 15 Dec 13:36 UTC (and 09:33, 10:26 UTC in earlier attempts): nothing of ours in docs/submissions.md,
the JUDGE-QUEUE dirs, RESUBMIT-20261214/ACTIONS.md or the GitHub snapshot; 49 PRs in qubes-antievilmaid, none
about the helpers; the issue's only cross-reference, QubesOS/qubes-linux-pvgrub2#18 (open, jayeshv18), changes
a patch inside the pvgrub2 build, not the library dom0 uses, so it doesn't stop these warnings. Not a
duplicate; nothing posted about that PR.

## Priority proposal

`[bug:low]`: warning noise in update output for AEM users on R4.4, still a development release; nothing
breaks today. The 2.14 failure is a future consequence, shown only with a modified 2.12 library, and ben asked
not to bump GRUB. The issue has P: default (template), needs diagnosis, affects-4.4, C: updates; both round-8
critics asked the pre-judge to weigh that P: default and the 2.14 consequence. The pre-judge decides and keeps
the issue and the PR on the same tag.

## Council record (R/COUNCIL/BEN-11415-FIX/round-N, each with SUMMARY.md and RESPONSES.md)

| Round | Kind | Result | Valid critics |
|---|---|---|---|
| 1 | plan | blocking, 8 points | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (Fable slot) |
| 2 | patch | blocking, 6 points | GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5 (Fable slot) |
| 3 | patch | blocking, 1 point | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon (Fable slot failed) |
| 4 | shape | clean, ship for tree 448417784ed0 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| 5 | prose | blocking, 10 points | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |
| 6 | prose | blocking, 2 points | GPT 6.3 Astra, Gemini 4 Neon (Carbon failed after 8 s) |
| 7 | prose | incomplete, 0 points | GPT 6.3 Astra (both Gemini timed out at 900 s, host load 29-97) |
| 8 | prose | clean, 0 points | GPT 6.3 Astra, Gemini 4 Neon (Carbon timed out) |

Every point of every round is answered in that round's RESPONSES.md. Round 8 was the fourth prose round and
clean, so the council stopped there, as the skill says; the queued body and commit message are round 8's exact
inputs (checked with cmp). Seven wording edits from round 8 that the lane agrees with are listed in the queue
notes as optional; any of them needs one more round. No critic was from the author's family in rounds 3 to 8;
in rounds 1 and 2 the Fable 5.2 slot answered as Claude Opus 5.5, the author's own model, and the other two
critics in those rounds were from other families.

## style-check

- Title and body (`--kind pr-body`): 0 failures, 1 WARN: S6 long_sentence on the `Models used:` line. Answer:
  D2.1 requires the model line as one line, so it stays one sentence.
- Commit message (`--kind commit-msg`): 0 failures, 0 warnings.
- Proof README (`--kind issue`, no title): 0 failures, 1 WARN: the same S6 on its `Models used:` line, same
  answer. (With an issue-style `--title` the tool asks for a `[kind:priority]` tag, which a README heading
  doesn't carry.)
- Branch (`--kind shape --base origin/main`, origin/main still c085d776): 0 failures, 0 warnings; tree
  448417784ed0aec99668919ade69992e9e74c1d7; 18 changed non-test code lines; no tests (the repository has none;
  its guide's test is hardware).

## Models (from the transcripts)

| Step | Model |
|---|---|
| Diagnosis (log analysis, root cause, upstream history; ben-grande reported the issue) | Claude Opus 5.5 (BEN-11415-INVESTIGATE, its own model record) |
| Verification: root-cause re-check, duplicate check, order checks (attempt 3, 46 messages) | Claude Fable 5.2 |
| Verification: builds, end-to-end runs, transcripts, controls (attempts 4 and 6) | Claude Opus 5.5 |
| Patch and commit message | Claude Opus 5.5 (writer gate: Fable 5.2 unavailable, 15 Dec rule "Fable 5.1, else Opus 5.5") |
| PR text, proof README, council answers, notes | Claude Opus 5.5 |
| Council critics | GPT 6.3 Astra (rounds 1-8), Gemini 4 Neon (rounds 1-6, 8), Gemini 4 Carbon (rounds 3-5), Claude Opus 5.5 (rounds 1-2, Fable 5.2 slot) |

Routes: attempt 4 ran on anthropic and then ai-gateway-anthropic routes of Claude Opus 5.5 and stopped at 12:43
UTC on "claude-opus-5-5 is suspended for this organization"; attempt 6 (this session) ran on
ai-gateway-anthropic/claude-opus-5-5 and, from about 14:28 UTC after a provider failure, on
anthropic/claude-opus-5-5 (the same model). Attempts 1, 2 and 5 ended on provider errors. No refusal-fallback
model answered in this lane's sessions. In council round 3 the Fable 5.2 slot tried Claude Fable 5.1 and Claude
Opus 5.5 and produced no answer; it isn't counted. No Gemini model wrote submitted code or text.

## Labs

Private R4.4 lab b11415f and R4.3 lab b11415g on this host (KVM, overlays on the shared base images): both
removed at 14:41 UTC with harness/lab-down.sh (mux master, its ssh and serial proxy, then QEMU; no process left;
/srv/e2e/b11415f and /srv/e2e/b11415g deleted). No qube was created on either lab. No job on perf2bm or perf3bm,
no container left running.

## Tracker follow-ups (non-security, not in this PR)

- AEM lists `/boot/xen-*.config` files as Xen images, so the AEM menu gets entries for the config file
  (`file_is_not_sym` only skips `xen-syms`); visible in any generated grub.cfg.
- With no Xen file in /boot, the AEM block is an empty `if` that `grub2-script-check` rejects (the no-Xen
  layout in the proof); a Qubes dom0 always has Xen.
- qubes-vmm-xen-unified `25_unified_xen_linux` line 186 still calls `version_find_latest` (investigation,
  section 7).
- AEM main CI has no R4.4 job.

## Files in the lane dir

PLAN.md, NOTES.md, SUMMARY.md, STATUS, commit-msg.txt, 0001-Stop-using-deprecated-GRUB-version_find_latest.patch,
19_linux_xen_tboot (the changed file), qubes-antievilmaid-grub-version-sort.bundle, pr-body.md (and
pr-body-visible.md, make-pr-body.sh, models-line.txt), queue-notes.txt, council-r*-context.md,
council/round-N-RESPONSES.md, proof-for-publish/QubesOS__qubes-antievilmaid__grub-version-sort/.
