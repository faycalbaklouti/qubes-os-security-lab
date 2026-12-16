# RESUBMIT-V3-anaconda: lane notes

Lane: bring QubesOS/qubes-anaconda#42 and #43 to the standards of 15 Dec 2026. Writer of this lane: Claude Opus 5.5 (`anthropic/claude-opus-5-5`; the writer gate found Fable 5.2 unavailable at the start, `err.log` 01:46:51Z, and `.fable.state` names Opus 5.5).

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-maintainer-review 2026-12-16T01:50Z
guide read: qubes-anaconda 2026-12-16T01:50Z (`qubes-code-quality/references/repos/qubes-anaconda.md`)

## State read at the start (2026-12-16, 01:55 to 02:00 UTC)

- `git ls-remote https://github.com/QubesOS/qubes-anaconda`: `main` 388f85b243a922c3f3efd08f9a3c0d64f351eedd, `refs/pull/42/head` a068a9af146b22dd6815ceebff8e99fdad32eab4, `refs/pull/43/head` f5dbb1bfacf5b547d4efb128df2cd86b8d4a982b. Fork branches `fix/50-qubes-ks-import-keys` and `fix/no-auto-oemdrv` at the same heads.
- GitHub snapshot of 2026-12-16T00:55:17Z: both PRs open, not draft, mergeable, no label, no review, no review comment, no comment. Titles still the 12 Dec ones.
- QubesOS/qubes-issues#11404: open, labels `C: installer`, `security`, `P: default`, `needs diagnosis`, `affects-4.3`, no comment. QubesOS/qubes-issues#11406: open, labels `C: installer`, `security`, `P: default`, `diagnosed`, `pr submitted`, `affects-4.3`; last comment by another person 2026-12-13T12:01:54Z. marmarek, 2026-12-12T19:03:42Z: "Ok, we can disable OEMDRV as an extra hardening".
- No maintainer asked for a change on either PR, so no reply goes with the revisions.

## Earlier records reused

- Held items `RESUBMIT-CODE-anaconda-42` and `-43` (held by the orchestrator on 16 Dec 00:01 UTC only because they predate the 15 Dec standards). Their revisions were never pushed.
- Bundles copied from `RESUBMIT-CODE-anaconda/PR-4x/`: sha256 `60610f09...` (#42) and `f6e2f4de...` (#43), both `git bundle verify` okay. Commits f779c62d15d153ba98283b482c27aa765aae0755 (tree 28bbc58b49364b4fd348c574f41aa2049194369d) and 6f2df2239040e6250bb6576ba08f758e73c4dbf4 (tree 0b28108a4026929e8a37962504ad5c2707c42f8b), each one unsigned commit on 388f85b, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, no trailer.
- Published proofs: tracker `proofs/QubesOS__qubes-anaconda__42/` (8c83b9b5) and `__43/` (928310e1). Their READMEs are byte-identical to the earlier lane's copies (sha256 `d85e10c1...` and `c71c292c...`) and name the same trees. The trees are unchanged, so no run is redone.
- The earlier prose lane `RESUBMIT-PROSE-anaconda` (15 Dec 16:08 to 16:55 UTC) left 62 KB and 25 KB bodies with full traces, no SUMMARY and no STATUS, and queued nothing. Its bodies follow the old full-trace rule and are not used; its two maintainer-comment context files were read.

## Code read for the decision (my own reading, 02:00 UTC)

- Unpacked `anaconda-41.35.tar.bz2` (sha512 matches the repository's `.sha512`) and applied `main`'s 47 patches with `patch -p1 --fuzz=0`: all applied.
- #42: `ImportRPMKeysTask.run()` (`pyanaconda/modules/payloads/payload/dnf/installation.py`) replaces `$releasever` with `VERSION_ID` of the installed system and imports each key of `conf.payload.default_rpm_gpg_keys`; `DNFModule.post_install_with_tasks()` schedules it after `WriteRepositoriesTask`, before the post-scripts. In this repository the only other key import is `50-qubes.ks` (`rpm --import /etc/pki/rpm-gpg/*`). `%files` takes `%{_datadir}/anaconda` as a whole, so removing the post-script needs no `%files` change.
- #43: `dracut/kickstart-genrules.sh` (case `""`) and `dracut/driver-updates-genrules.sh` (`DD_OEMDRV`) are the only places in the dracut stage that act on `LABEL=OEMDRV`. Stage 2 only hides such disks (`ignore_oemdrv_disks()`) and reads `/run/install/ks.cfg`, which dracut writes only after fetching a kickstart.

- #43, checked at 02:08 UTC: the revision's `0048-Do-not-auto-load-kickstart-or-driver-updates-from-OE.patch` applies to that 47-patch tree (`patch -p1 --dry-run --fuzz=0`, exit 0, both scripts). Precedents cited in the decisions exist: 98e5609 (adds patch 0042 to the queue with a one-line body), 9dc9cf4 and 7960cc5 (marmarek), `0034-Do-not-add-resume-to-the-kernel-cmdline.patch`.

## Duplication counts (C3.7)

- #42: places that import RPM keys into the new dom0 during an install: 2 on `main`, 2 on the PR head, 1 on the revision.
- #43: places in the dracut stage that act on `LABEL=OEMDRV`: 2 on `main`, 0 on the PR head and on the revision. No expression added.

## Second attempt (16 Dec, from 02:36 UTC)

The first attempt ended at 02:30 UTC after 21 provider errors in a row (`attempt-1/end.reason`), after the shape rounds and the first writer drafts. No VM, lab lock or perf host job of this lane existed; its only background jobs were the two shape rounds, both finished.

skills loaded: qubes-code-quality, qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-maintainer-review 2026-12-16T02:41Z
guide read: qubes-anaconda 2026-12-16T02:41Z

- State read at 02:40 UTC: `main` 388f85b, PR heads a068a9a and f5dbb1b, fork branches at the same heads (`git ls-remote`). Snapshot of 01:58:57Z: both PRs last updated on 12 Dec, no review, no comment.
- New since the first attempt's reading: QubesOS/qubes-core-admin-linux#254 (ours) was merged into `main` on 15 Dec 18:51 UTC (merge 3cddca7). core-admin-linux `main` is 4.4.1, `release4.3` is 4.3.26 without it. The R4.3 builder config (`qubes-os-r4.3.yml`) builds anaconda and core-admin-linux from `release4.3`. `PR-42/FACTS.md` now separates R4.3 (shown case) from the devel line (hardening), and `PR-42/DECISION.md` records why the code stays.
- Release branch checks: #42's commit cherry-picks onto qubes-anaconda `release4.3` e2a5faf unchanged (exit 0, same shortstat). #43's commit conflicts there in `anaconda.spec.in` only (that branch ends at `Patch0045`); its patch file applies unchanged, because patches 0001 to 0045 are identical on both branches and 0046 and 0047 touch other files. Both facts are one clause in the fact sheets.
- Bundles checked again: trees 28bbc58b and 0b28108a, one unsigned commit each on 388f85b, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, messages byte-equal to `commit-message.as-committed.txt`, no trailers.
- The first attempt's writer drafts were written from the old fact sheets; they are kept as `body.writer.pre-254.md` and `body.draft.pre-254.md`, and both descriptions are written again by `prose_writer.py`.
- Writer runs: the first pair (02:49 UTC) ended with `TimeoutExpired` after 1800 s and no text (`writer.timeout-1.out`). `prose_writer.py` was changed meanwhile to end a run at the agent's idle event (its comment cites the same failure in another lane); the second pair (03:20 UTC) wrote both bodies, model record `claude-opus-5-5` (`writer.out`).
- Disclosure sentence added by this lane from its records before the prose rounds (`body-round1.md`).
- Prose rounds, critic GPT 6.3 Astra each time: round 1 clean for both (14 and 11 cuts); round 2 clean for both (5 and 4 cuts), run with the fact sheet and `prose-round2-note.md` as context because the testing folds still had nine and eight sentences against the 15 Dec limit of five. What was restored or deleted after each round, and why, is in each round's `RESPONSES.md` (`COUNCIL/RESUBMIT-V3-anaconda-PR-4x-body/round-{1,2}/`).
- Final checks: `style-check --kind pr-body` on `PR-42/body.md` 0 failures and 0 warnings; on `PR-43/body.md` 0 failures and 2 warnings (T6, W11), answered in SUMMARY.md. Proof READMEs (`--kind issue`): 0 failures and 1 warning each (S6 on the `Models used:` line), answered in SUMMARY.md.
- `qubesos.conf` and `50-qubes.ks` are identical on qubes-anaconda `main` and `release4.3` (`git diff origin/main origin/release4.3 -- qubesos.conf 50-qubes.ks` empty).

## Mechanical checks (02:02 UTC)

- `style-check --kind commit-msg`: #42 0 failures, 0 warnings; #43 outer message 0 and 0; #43 patch description (`inner-commit-message.txt`) 0 and 0.
- INFO prompts answered: #42 line 5 (`S2 heavy_subject`, "The 50-qubes.ks post-script imports every file in /etc/pki/rpm-gpg"): the subject is five words and names the file a maintainer has to find, so it stays. #43 patch description lines 4 and 6 (`S3 agentless_passive`, "is given", "is requested"): the actor is the person booting the installer, and the sentence is about the rule, so the passive keeps the rule as the topic.
- `style-check --kind shape --git <worktree> --base origin/main`: #42 tree 28bbc58b, #43 tree 0b28108a, each 0 failures and 0 warnings. The checker counts 0 changed code lines because it doesn't count `.conf`, `.ks`, `.spec.in` and `.patch` files; counted by hand: #42 changes 11 lines (3 added, 8 deleted), #43 adds one patch file whose code part is 2 insertions and 13 deletions, plus one spec line.
