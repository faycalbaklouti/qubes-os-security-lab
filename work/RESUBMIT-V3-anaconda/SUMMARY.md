# RESUBMIT-V3-anaconda: summary

Lane: bring QubesOS/qubes-anaconda#42 and #43 to the standards of 15 Dec 2026, as their code author. Writer of this lane: Claude Opus 5.5 (`anthropic/claude-opus-5-5`); the writer gate found Fable 5.2 unavailable at both starts (`err.log`). State of this file: final, 16 Dec 2026, 03:40 UTC. Both PRs have a decision, a clean shape round on the tree that ships, a description written by `prose_writer.py` with two clean cut-only rounds, and a judge queue item. This lane started no VM, lab or job on any host.

| PR | Keep or rewrite | Commits | `git diff --shortstat` against `main` 388f85b, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|---|
| [#42](https://github.com/QubesOS/qubes-anaconda/pull/42) | Rewrite, with the 14 Dec revision unchanged. The post-script that imports every key file goes; the profile's key list, which Anaconda already imports, becomes the only importer and names the three keys of the dom0 repositories | One commit f779c62 on 388f85b, tree `28bbc58b49364b4fd348c574f41aa2049194369d`. No test commit: the repository has no test suite, and CI only builds the RPM | before `1 file changed, 8 insertions(+), 1 deletion(-)`, after `3 files changed, 3 insertions(+), 8 deletions(-)` | CI's builder job on this tree: exit 0, 15 RPMs. Three unattended installs of the R4.3.2 ISO: 5, 5 and 3 keys, and `rpmcanon` accepted, accepted and refused a devel-signed package (released, `main` build, change). Container test of the key import for the devel case. First boot of a fourth install with the change. Not redone: the tree is unchanged | `proof-for-publish/QubesOS__qubes-anaconda__42/` (only README.md differs from tracker 8c83b9b5) | `JUDGE-QUEUE/items/RESUBMIT-V3-anaconda-PR-42.json`, `pr-revision` |
| [#43](https://github.com/QubesOS/qubes-anaconda/pull/43) | Rewrite with the same code. The two deletions inside the new queue patch are byte-identical to the PR's; new are the patch's `From:` identity, its description, its file name and the outer commit message | One commit 6f2df22 on 388f85b, tree `0b28108a4026929e8a37962504ad5c2707c42f8b`. No test commit: no unit test runs the two dracut scripts, and the repository has no test suite | before `2 files changed, 71 insertions(+)`, after `2 files changed, 78 insertions(+)` (the 7 lines are patch description; the code is the same) | CI's builder job on this tree: exit 0, 15 RPMs. 15 installer boots: the kickstart and the driver update from an `OEMDRV` drive run as root with the released and the `main` initrd and don't run with the change; a requested kickstart, a requested driver disk, the driver disk menu and the `QUBES_OEM` entry keep working. Not redone | `proof-for-publish/QubesOS__qubes-anaconda__43/` (only README.md differs from tracker 928310e1) | `JUDGE-QUEUE/items/RESUBMIT-V3-anaconda-PR-43.json`, `pr-revision` |

## State read

- Live, 03:36 UTC: `main` 388f85b, PR heads a068a9a (#42) and f5dbb1b (#43), the fork branches at the same heads (`git ls-remote`). These heads are the `pr_head_seen` of the items.
- GitHub snapshot of 03:03 UTC: both PRs open, last updated on 12 Dec, no comment, no review. QubesOS/qubes-issues#11404 and #11406 last updated on 13 Dec. Nobody asked for a change, so no reply goes with either revision.
- Duplicate check: the only open PRs in the repository are these two (#40 and #41 are merged into `main`). The items supersede the held items `RESUBMIT-CODE-anaconda-42` and `-43`, which were never posted; both items say so. The queued issue edits `RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11404` and `-11406` of another lane rewrite the issue bodies, not the PRs, and carry the same tags.

## What this attempt did

The first attempt ended at 02:30 UTC after 21 provider errors in a row (`attempt-1/end.reason`), after the shape rounds and before any description was final. It had no VM, lab lock or perf host job; nothing needed cleaning up.

- QubesOS/qubes-core-admin-linux#254, ours, was merged into `main` on 15 Dec at 18:51 UTC. On the devel line, dom0 now checks a received update only against the keys of the enabled repositories, while `release4.3` (4.3.26) doesn't have it, and the R4.3 builder config builds both components from `release4.3`. `PR-42/FACTS.md`, `DECISION.md` and `push.md` now say that #42 is hardening on `main` and covers the shown case on R4.3. The code decision stays: the post-script is still a second importer next to Anaconda's own.
- Release branch: #42's commit cherry-picks onto `release4.3` unchanged (same shortstat), and `qubesos.conf` and `50-qubes.ks` are identical on both branches. On `release4.3`, #43's commit conflicts only in the spec line, because that branch ends at `Patch0045`; the patch file applies unchanged.
- Proof READMEs: the model line now names the model of each step, this lane's steps included (finding, verification, patch, reviews, tests, first boot, final shape review, description). Nothing else in either proof folder changed.
- Descriptions: the first pair of writer runs hit `prose_writer.py`'s 1800 s timeout with no text; the tool was fixed meanwhile to end at the agent's idle event, and the second pair wrote both bodies. Prose rounds 1 and 2 were clean for both (GPT 6.3 Astra); round 2 cut the testing folds to five sentences, as the 15 Dec rule asks. Every restoration and deletion after a round, with its reason, is in that round's `RESPONSES.md`.

## Checker results and answers to every WARN

| Text | Result |
|---|---|
| `PR-42/body.md` (`--kind pr-body`) | 0 failures, 0 warnings |
| `PR-43/body.md` (`--kind pr-body`) | 0 failures, 2 warnings |
| Commit messages: #42, #43 outer, #43 patch description | 0 failures, 0 warnings each |
| `--kind shape` on both trees | 0 failures, 0 warnings, trees 28bbc58b and 0b28108a |
| Proof READMEs (`--kind issue`) | 0 failures, 1 warning each |

- #43 body, T6 on "The patch removes two udev rules from Anaconda's dracut module.": kept. In this repository the change is a new patch in the queue, and the sentence says what that patch removes, which is the behaviour change itself; the maintainers' own descriptions here point at the patch the same way (guide section 6, "See patch description for details", #28).
- #43 body, W11 on "One loads `/ks.cfg` from `LABEL=OEMDRV` when no `inst.ks` is given.": kept. The three names are the file, the label and the boot option that the rule keys on, and they are what a maintainer looks up in `kickstart-genrules.sh`; in words the sentence would be vaguer.
- Proof READMEs, S6 long sentence on the `Models used:` line: kept. The checker requires the model line as one line of the form `Models used: <step> by <model>, ...` ending with a period, and it has to name every model of every step, so it can't be split.
- INFO prompts (low) were re-read; none needed a change.

## Councils

- #42: plan and patch rounds of the same code on 14 Dec (`COUNCIL/RESUBMIT-CODE-anaconda-pr42/`, rounds 1 to 6, last clean; plan `RESUBMIT-CODE-anaconda/PR-42/PLAN.md`), shape round on the final tree on 16 Dec (`COUNCIL/RESUBMIT-V3-anaconda-PR-42/round-1/`: GPT 6.3 Astra, ship, 0 blocking points, tree 28bbc58b), prose rounds 1 and 2 (`COUNCIL/RESUBMIT-V3-anaconda-PR-42-body/`, both clean).
- #43: the same layout (`COUNCIL/RESUBMIT-CODE-anaconda-pr43/` rounds 1 to 6, last clean; plan `RESUBMIT-CODE-anaconda/PR-43/PLAN.md`; shape round `COUNCIL/RESUBMIT-V3-anaconda-PR-43/round-1/`: GPT 6.3 Astra, ship, 0 blocking points, tree 0b28108a; prose rounds `COUNCIL/RESUBMIT-V3-anaconda-PR-43-body/` 1 and 2, both clean).
- The shape critic's family (OpenAI) wrote neither version of either patch: Claude Fable 5.2 wrote both revisions, and Gemini 4 Carbon wrote #43's first version.

## Which model did what

This lane's transcripts on aws2, finished assistant messages counted from `message_end` events:

| Transcript | Model | Messages | UTC, 16 Dec |
|---|---|---|---|
| `attempt-1/out.jsonl` | anthropic/claude-opus-5-5 | 79 | 01:46 to 02:25 |
| `attempt-1/out.jsonl` | provider errors, no content (11 anthropic, 10 ai-gateway-anthropic, both claude-opus-5-5) | 0 | 02:25 to 02:30 |
| `out.jsonl` (attempt 2) | anthropic/claude-opus-5-5 | all | from 02:36 |

| Step | Model |
|---|---|
| Finding | Claude Fable 5.2 (12 Dec) |
| First verification | Gemini 4 Carbon (12 Dec) |
| Patch of #42, and #43 as written again from the stock scripts, with the patch description and both commit messages | Claude Fable 5.2 (14 Dec) |
| First version of #43's patch | Gemini 4 Carbon (12 Dec); its hunks were written again, byte-identical |
| Installs, boots, container test, build jobs | Claude Fable 5.2 (14 Dec); #42's first boot also by Claude Opus 5.5 and Claude Fable 5.1 (14 and 15 Dec) |
| Reviews of 14 Dec | GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5, plus Gemini 4 Carbon in #43's round 5 |
| Shape rounds on the final trees, prose rounds and reader tests (16 Dec) | GPT 6.3 Astra |
| PR descriptions | Claude Opus 5.5 (`prose_writer.py`, clean context; its model record says `claude-opus-5-5` for both) |
| Decisions, fact sheets, push notes, proof README model lines, the disclosure sentences, the restorations after the prose rounds, queue items, this file, STATUS | Claude Opus 5.5 (this lane) |

No Gemini model wrote any code, text, fact sheet, proof README or queue item of this lane. In the earlier lane (RESUBMIT-CODE-anaconda), Gemini 4 Neon and GPT 6.3 Astra each ran one read-only turn on 14 Dec and wrote nothing.

## For the orchestrator

- Priority: both titles keep `[sec:mid]`, the tags of QubesOS/qubes-issues#11404 and #11406. With QubesOS/qubes-core-admin-linux#254 on `main`, the judge may lower #42's priority; the issue edit for #11404 would then change with it (item notes and `PR-42/push.md`).
- The queued issue edit for #11406 (another lane) says that `driver-updates-genrules.sh` "does the same for driver updates" right after describing the no-`inst.ks` case. That can read as if the driver-update rule also needed no `inst.ks`; it runs with `inst.ks` too. The #43 description states it exactly. This is the point of the earlier tracker note `RESUBMIT-CODE-anaconda/tracker-notes/oemdrv-records-to-correct.md`.
- Tracker notes from the earlier lane stay notes, not submissions: `qubes-release-devel-unstable-key.md` (the devel qubes-release names an unstable key file it doesn't ship; devel only, low) and the one above.
- Left on the lab host by the earlier lane: `RESUBMIT-CODE-anaconda/iso-parts/` (1.4 GB of files from the R4.3.2 ISO). No item needs it.

## Limits the descriptions state

- #42: no devel ISO install (the devel case is a container run), no complete `qubes-dom0-update` run, no real hardware, no UEFI boot through GRUB.
- #43: no real hardware, no UEFI boot through GRUB, no install to the end, no qube writing the label.
