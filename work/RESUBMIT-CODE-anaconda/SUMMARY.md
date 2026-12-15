# RESUBMIT-CODE-anaconda: summary

Lane: bring QubesOS/qubes-anaconda#42 and #43 in line with the rules of 14 Dec 2026, as their code author. State of this file: final, 15 Dec 2026, written by Claude Opus 5.5 (lane attempt 8). Both PRs have a decision, a clean shape round on the tree that ships and a judge queue item. Nothing of this lane runs on any host.

| PR | Keep or rewrite | `git diff --shortstat` against `main` 388f85b, before and after | Tests | Proof | Queue item |
|---|---|---|---|---|---|
| [#42](https://github.com/QubesOS/qubes-anaconda/pull/42) | Rewrite. The post-script that imports every key file goes; the key list of the Qubes OS profile, which Anaconda already imports, becomes the only importer | before `1 file changed, 8 insertions(+), 1 deletion(-)`, after `3 files changed, 3 insertions(+), 8 deletions(-)` | CI's builder job on the tree: pass. Container test of Anaconda's key import: fail on `main`, pass with the change, fail with it reverted. Three unattended installs of the R4.3.2 ISO: 5, 5 and 3 keys (released, `main` build, change). First boot of a fourth install with the change: 3 keys, 4 templates, the four system qubes running, initial setup finished | `proof-for-publish/QubesOS__qubes-anaconda__42/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-anaconda-42.json` (`pr-revision`, queued 15 Dec 14:13 UTC) |
| [#43](https://github.com/QubesOS/qubes-anaconda/pull/43) | Rewrite with the same code. The two deletions were written again from the stock scripts and came out byte-identical; the patch description, its `From:` line, the file name and the commit message are new | before `2 files changed, 71 insertions(+)`, after `2 files changed, 78 insertions(+)` (7 more description lines inside the patch file) | CI's builder job on the tree: pass. 15 installer boots: the kickstart and the driver update from an `OEMDRV` drive run as root with the released and the `main` initrd and don't run with the change; a requested kickstart, a requested driver disk, the driver disk menu and the `QUBES_OEM` entry keep working | `proof-for-publish/QubesOS__qubes-anaconda__43/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-anaconda-43.json` (`pr-revision`, queued 14 Dec 19:53 UTC, updated 15 Dec 14:14 UTC) |

Both PRs had no review, no review comment and no comment by anyone when read without credentials on 14 Dec (13:50 and 19:12 UTC) and on 15 Dec (11:33 and 14:09 UTC). Heads a068a9a (#42) and f5dbb1b (#43), `main` 388f85b each time. QubesOS/qubes-issues#11404 last changed on 13 Dec 15:12 UTC, #11406 on 13 Dec 15:21 UTC. So `not_before` is empty in both items, as the queue README of 15 Dec asks.

## PR 42

- Decision: `PR-42/DECISION.md`. The PR adds a second key list and a loop to the post-script, next to the importer Anaconda already has. The revision lists three keys in `qubesos.conf` (Fedora 41, `RPM-GPG-KEY-qubes-$releasever-primary`, `RPM-GPG-KEY-qubes-$releasever-unstable`) and deletes `50-qubes.ks` with its two lines in `anaconda.spec.in`. Places that import RPM keys during an install: 2 on `main`, 2 on the PR head, 1 on the revision.
- Final commit f779c62d15d153ba98283b482c27aa765aae0755, tree `28bbc58b49364b4fd348c574f41aa2049194369d`, one commit on `main`. Bundle `PR-42/qubes-anaconda-42-rev.bundle` (sha256 `60610f09...`), the same bytes on aws2 and on the lab host.
- Council `COUNCIL/RESUBMIT-CODE-anaconda-pr42/`: round 1 plan (blocking, answered), rounds 2 and 3 patch (blocking, answered), round 4 patch (clean), round 5 shape (clean), round 6 shape on the shortened commit message with the same tree (clean, three `ship`: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). Every round has its `RESPONSES.md`; round 6 has `TREE.txt` and `shape-check.txt`.
- Checker, run again on 15 Dec on the exact tree: commit message 0 failures and 0 warnings; `--kind shape` 0 failures, 0 warnings and the same tree hash; proof README 0 failures and 1 warning (the `Models used:` line is one sentence by its required form).
- New since the interim summary of 14 Dec: the first boot. One more install with the changed build, then the installed system booted and initial setup run with every default. dom0 kept the three keys, initial setup installed all four templates and finished, and sys-net, sys-firewall, sys-usb and sys-whonix ran. One error in that run: whonix-workstation-18, started for its post-install step, didn't connect to qrexec within 60 seconds; the template is installed and listed. An earlier run in a VM without an invariant TSC is kept as `first-boot/earlier-run/`.

## PR 43

- Decision: `PR-43/DECISION.md`. Our attribution record says Gemini 4 Carbon wrote the PR's patch, so Claude Fable 5.2 wrote the two deletions again from the stock scripts on 14 Dec. They are byte-identical to the PR's. Each rule is removed in the script that registers it. Places that act on the `OEMDRV` label: 2 on `main`, 0 on the revision.
- Final commit 6f2df2239040e6250bb6576ba08f758e73c4dbf4, tree `0b28108a4026929e8a37962504ad5c2707c42f8b`, one commit on `main`. Bundle `PR-43/qubes-anaconda-43-rev.bundle` (sha256 `f6e2f4de...`), the same bytes on aws2 and on the lab host. The patch applies to the stock scripts (`patch -p1 --dry-run`, exit 0, checked again on 15 Dec).
- Council `COUNCIL/RESUBMIT-CODE-anaconda-pr43/`: round 1 plan (blocking, answered), round 2 patch (clean), round 3 patch (one blocking point, fixed in the description), round 4 patch (clean), round 5 shape (clean, two valid answers: Claude Opus 5.5 and Gemini 4 Carbon), round 6 shape on the same tree (clean, three `ship`: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5). Round 6 exists because the valid answers of round 5 came from the two families that each wrote one version of the hunks.
- Checker, run again on 15 Dec: outer and inner commit messages 0 failures and 0 warnings; `--kind shape` 0 failures, 0 warnings and the same tree hash; proof README 0 failures and 1 warning (the `Models used:` line).
- The old item `items/EXP-U9-ver-oemdrv-autoload.json`, from which this PR was opened on 12 Dec, is still in `items/`. Its `done/` record exists, so judges skip it; the PR 43 item says so.

## Gemini span and rewritten files

- Gemini span: 2026-12-14T18:20:04Z to 18:21:28Z, in attempt 1. After ten timeouts of the Anthropic route the fallback ran one turn on ai-gateway/gemini/gemini-4-neon. Its one tool call read the round 4 critiques of PR 42, ran the style checker on the PR 43 proof README and on the PR 42 branch, read a held note of another lane, and ran `git checkout rca/pr42` in the scratch checkout. It wrote no file, commit, message, bundle or queue item. The writer guard ended the attempt at 18:21:32Z.
- Files rewritten because of that span: none, because the span wrote none. Claude Fable 5.2 checked this at 18:46 UTC on 14 Dec (no lane file changed in the span, both branch heads committed before it, nothing in the queue), and I checked it again on 15 Dec: the transcripts of attempts 2 to 8 have no Gemini message. The two checker outputs of that turn were never used; every check was run again.
- One other turn that no rule lets write: in attempt 2, openai/gpt-6.3-astra ran one read-only status turn (14 Dec 22:27 to 22:28 UTC) after Claude Opus 5.5 refused twice. It read files, ran read-only commands and changed nothing.

## Which model wrote what

Finished assistant messages per lane transcript on aws2 (`/srv/lanes/RESUBMIT-CODE-anaconda/`), counted from `message_end` events without errors:

| Transcript | Model | Messages | From, to (UTC) |
|---|---|---|---|
| `attempt-1/out.jsonl` | anthropic/claude-fable-5-2 | 305 | 14 Dec 13:47 to 18:07 |
| `attempt-1/out.jsonl` | ai-gateway/gemini/gemini-4-neon | 1 | 14 Dec 18:20 |
| `attempt-2/out.jsonl` | claude-fable-5-2 (86 through anthropic, 177 through ai-gateway-anthropic) | 263 | 14 Dec 18:22 to 22:19 |
| `attempt-2/out.jsonl` | openai/gpt-6.3-astra | 8 | 14 Dec 22:27 to 22:28 |
| `attempt-2/out.jsonl` | anthropic/claude-opus-5-5 | 16 | 14 Dec 22:59 to 23:08 |
| `attempt-3/out.jsonl` | anthropic/claude-fable-5-2 | 1 | 15 Dec 03:06 |
| `attempt-4/out.jsonl` | none (21 provider errors) | 0 | |
| `attempt-5/out.jsonl` | anthropic/claude-fable-5-1 | 16 | 15 Dec 09:52 to 10:00 |
| `attempt-6/out.jsonl` | anthropic/claude-opus-5-5 | 13 | 15 Dec 10:36 to 10:40 |
| `attempt-7/out.jsonl` | anthropic/claude-opus-5-5 | 58 | 15 Dec 11:31 to 12:07 |
| `out.jsonl` (attempt 8) | anthropic/claude-opus-5-5 | all | 15 Dec from 13:24 |

- Claude Fable 5.2 (14 Dec) wrote the code of both revisions, both commit messages, the patch description inside #43, the plans, decisions and facts lists, the harnesses, the three installs and the 15 boots, both proof READMEs and the PR 43 queue item.
- First boot of #42: Claude Fable 5.2 did the install, the start and its scripts. Claude Opus 5.5 typed the disk passphrase and clicked through initial setup (14 Dec 23:00 to 23:02). Claude Fable 5.1 logged in and collected the state (15 Dec 09:55 to 10:01). Claude Opus 5.5 copied the results off the data disk (15 Dec 10:39), wrote the first-boot part of the proof folder, updated FACTS.md and push.md and drafted the PR 42 item (15 Dec, attempt 7).
- This session (attempt 8, Claude Opus 5.5): the re-checks above; one sentence of the PR 42 proof README made exact (the first boot used a fourth install, not the disk of the third row); one stale sentence in section 10 of `PR-43/FACTS.md` corrected; the re-read lines in both `DECISION.md`; the final PR 42 item and the update of the PR 43 item; the new lines of `NOTES.md`; this file; STATUS.
- Council critics: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon and anthropic/claude-opus-5-5 in every round, and ai-gateway/gemini/gemini-4-carbon in round 5 of #43. Each critic session ran on its own model (checked in the critics' transcripts, `NOTES.md`).
- No Gemini model wrote code, a commit message, a fact list, a proof README or a queue item of this lane.

## Tracker notes (not submissions)

- `tracker-notes/qubes-release-devel-unstable-key.md`: the devel qubes-release names a key file for its unstable repository that it does not ship. Bug, low, devel only.
- `tracker-notes/oemdrv-records-to-correct.md`: one wrong sentence in our issue text on QubesOS/qubes-issues#11406, one in the PR body, one stale upstream comment left alone.

## Lab use and cleanup

- The installs and boots ran on two of the shared KVM hosts under the capacity check (KSM on; no timing or memory claim rests on them).
- The first-boot VM was stopped on 15 Dec at 11:37:55 UTC, and this lane's lab folder on that host (34 GB) was removed at 12:07 UTC. Checked again at 14:19 UTC: no VM, container or lab folder of this lane on any of the three KVM hosts. The one VM running on them, started at 13:57 UTC from another lane's folder, is not this lane's and was left alone.
- No standing lab, no bare-metal host and no dom0 package was touched.
- Left on the lab host: `iso-parts/` in this lane folder (1.4 GB, files extracted from the R4.3.2 ISO for the stage-2 images). No queue item needs it. It can be removed once both PRs are merged or closed.

## Limits that the facts files state

- PR 42: no devel ISO install (the devel case is a container run of the built package), no complete `qubes-dom0-update` run on the new installs, no real hardware, no UEFI boot through GRUB.
- PR 43: no real hardware, no UEFI boot through GRUB, no install to the end.
