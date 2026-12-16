# RESUBMIT-V3-unman-shaker: SUMMARY

This lane brought our two open PRs in unman/shaker, #36 and #37, to the standards of 15 Dec 2026, as their code
author. Both keep their code and their single commit, so nothing is pushed and both are queued as `pr-keep` with a
new body. Each had a clean shape round on its exact tree, a body written by `prose_writer.py` and cut in three
prose rounds, and a proof page with the model for each step. The lane ran on Claude Opus 5.5, the writer gate's
model while Fable 5.2 access is constrained, in two sessions: the first ended at 02:30Z on provider connection
errors before it queued anything, and this one resumed from its files at 02:40Z.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [unman/shaker#36](https://github.com/unman/shaker/pull/36) `[sec:mid]` | keep: commit `45a0870`, tree `bf2de574`; title unchanged; new body | 1 commit, no test in it; the repository has no tests or CI, so nothing to split | `1 file changed, 3 insertions(+)` before and after | `sh -n`, `dash -n`, `shellcheck -s sh` on `main` and the head (`PR-36/logs/checks.txt`). End-to-end proof of 15 Dec on this exact tree reused (installed `qubes.Git` SHA-256 `b9dc3002...`): per-repository rule with the formula's states on debian-13-xfce, three trees; default `ask` rule with the real dom0 prompt on bare metal, three trees; normal use | `proof-for-publish/unman__shaker__git-repo-argument-debian/` (the page of 15 Dec, tracker c0f8d995, with its model line brought up to date; README only) | `JUDGE-QUEUE/items/RESUBMIT-V3-unman-shaker-PR-36.json` (`pr-keep`) |
| [unman/shaker#37](https://github.com/unman/shaker/pull/37) `[bug:mid]` | keep: commit `8958e893`, tree `a01e116d`; title unchanged; new body | 1 commit, no test in it; nothing to split | `4 files changed, 160 insertions(+), 108 deletions(-)` before and after | Both new files equal GitHub's published files (sha256 checked 16 Dec) and the key listing (`PR-37/logs/checks.txt`). Proof reused: 12 Dec live runs of both install states on Qubes OS 4.3.2 (Fedora 44 qubes, `main` and branch); 15 Dec containers on Fedora 42, 43 and 44 (18 runs: `main`, PR, reverted, key file only, with and without the import) | `proof-for-publish/unman__shaker__gh-signing-key/` (same path as the page of 12 Dec: new README, `containers/` added, `logs/` unchanged) | `JUDGE-QUEUE/items/RESUBMIT-V3-unman-shaker-PR-37.json` (`pr-keep`) |

## What changed in the resumed session

- #37 got a PLAN.md and a plan round (`COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-plan/round-1`, GPT 6.3 Astra), because
  its 15 Dec plan round had chosen a reworded commit that the 16 Dec decision dropped. The critic chose to keep the
  posted commit too; its three blocking points were about the text and were taken (answers in that round's
  RESPONSES.md). FACTS.md was revised, `prose_writer.py` wrote the body again from it, and prose round 3 cut it.
  The new body leads without code names, keeps the key table in a fold, has one trace fold per run, quotes the
  state's `Result: False` for `nodejs` next to the installed `gh`, and no longer says that dnf's key import fails
  (dnf imports the old key and then can't verify the package).
- #36: its one trace fold became a before fold and an after fold (the same point), then prose round 3.
- Both proof pages: the model sentence became a `Models used:` paragraph of short sentences. Both render cleanly on
  desktop and phone, light and dark (`render_md.py`, 0 errors, 0 warnings; screenshots in the lane's scratch).
- PR-36/PLAN.md and the scrubbed `containers/` files of the #37 proof page, which the first run had only on aws2,
  are now in the lane dir.

## Council record

| Item | Round | Critic | Result |
|---|---|---|---|
| `COUNCIL/RESUBMIT-V3-unman-shaker-PR-36` | 1, shape, tree `bf2de574` | GPT 6.3 Astra | clean, ship |
| `COUNCIL/RESUBMIT-V3-unman-shaker-PR-36-body` | 1, 2, 3, prose (cut and reader) | GPT 6.3 Astra | clean, clean, clean |
| `COUNCIL/RESUBMIT-CODE-unman-shaker-36` (15 Dec) | 1 plan, 2 shape on `bf2de574` | GPT 6.3 Astra, Gemini 4 Neon, the Fable slot (ran on Claude Opus 5.5, then Fable 5.1 and Opus 5.5) | blocking (answered, all chose keep), then clean |
| `COUNCIL/RESUBMIT-V3-unman-shaker-PR-37` | 1, shape, tree `a01e116d` | GPT 6.3 Astra | clean, ship |
| `COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-plan` | 1, plan | GPT 6.3 Astra | blocking, 3 points on the text, all answered |
| `COUNCIL/RESUBMIT-V3-unman-shaker-PR-37-body` | 1, 2, 3, prose (cut and reader) | GPT 6.3 Astra | clean, clean, clean |
| `COUNCIL/RESUBMIT-CODE-unman-shaker-w2-37` (15 Dec) | 1, plan | GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon timed out: not counted) | blocking (answered) |

The code is unchanged since the 16 Dec shape rounds, so those stay the last review of each tree. After each last
prose round only these changes were made, each recorded in that round's RESPONSES.md: for #36, "I showed this on
Qubes OS 4.3.2:" restored (style-check fails `security-grounds` without it), one cut reverted that split a
testing-fold sentence (my round-3 context lacked TEXT-LIMITS.md; the fold would have had six sentences), and the
sentence the reader skimmed deleted; for #37, one cut reverted that made the `nodejs` caveat wrong, and "qube"
made "qubes" again in the before fold.

## style-check (final texts and trees)

| Text | Result |
|---|---|
| PR-36/body.md, `--kind pr-body --title "git: serve only the repository named in the qrexec call [sec:mid]"` | 0 failures, 1 warning |
| PR-37/body.md, `--kind pr-body --title "qubes-builder, qubes-doc: update GitHub CLI signing key [bug:mid]"` | 0 failures, 0 warnings |
| commit 45a0870, `--kind commit-msg` | 0 failures, 0 warnings |
| commit 8958e893, `--kind commit-msg` | 0 failures, 1 warning |
| branch of #36, `--kind shape --git wt-36 --base 963a992` | 0 failures, 0 warnings, tree `bf2de5749eca4d585f9f6fac39f383ead6e1a239` |
| branch of #37, `--kind shape --git wt-37 --base 963a992` | 0 failures, 0 warnings, tree `a01e116d5559090dd364cc82c81855f51ef7b334` |
| both proof READMEs, `--kind issue` | 0 failures, 0 warnings each |

Answers to the warnings:

- #36 body, W11 on "Under the default `ask` rule from `git/create.sls`, approving `qubes.Git+public` served
  `secret`.": kept. The four names are the policy action, the file that writes the rule, the call the dom0 prompt
  shows and the repository that was served; together they are the precondition of the security grounds, and a
  maintainer needs each one to find the rule and repeat the run.
- #37 commit message, "an unprefixed subject is a capitalized sentence": the checker's prefix pattern allows no
  comma, so it doesn't see `qubes-builder, qubes-doc:` as a prefix; the summary after it is lowercase, the form of
  #36's subject, which passes. The posted commit stays (PR-37/DECISION.md).

## Model record

| Step | Model | Source |
|---|---|---|
| Finding (12 Dec), both PRs | not recorded | `RESUBMIT-ATTRIB/attribution.json` |
| Patch, commits 45a0870 and 8958e893 (12 Dec) | not recorded; Claude Opus 5.5 wrote the same check (#36) and the same tree (#37) again from `main` on 15 Dec and kept the posted commits on 16 Dec | attribution.json; RESUBMIT-CODE lanes; this lane |
| Tests of #36 | 12 Dec and 15 Dec: Claude Opus 5.5 | attribution.json (session SG); RESUBMIT-CODE-unman-shaker |
| Tests of #37 | table A (12 Dec): not recorded; table B (15 Dec): Claude Opus 5.5, results checked by GPT 6.3 Astra; hash and key checks of 16 Dec: Claude Opus 5.5 | attribution.json; RESUBMIT-CODE-unman-shaker-w2; this lane |
| Reviews | 12 Dec: Claude Fable 5.2 and Gemini 4 Carbon (advisory 56); 15 and 16 Dec: the council rounds above | attribution.json; COUNCIL records |
| PR bodies | `prose_writer.py` on claude-opus-5-5: one run for #36 (item `-PR-36`), two for #37 (items `-PR-37` and `-PR-37-r3`; the final text is from the second); cuts and reader reviews by GPT 6.3 Astra | writer sessions (every assistant message claude-opus-5-5), `PR-<n>/WRITER-MODEL.txt`, COUNCIL records |
| Decisions, plans, fact sheets, RESPONSES, disclosure sentences, proof READMEs, queue items, this summary | Claude Opus 5.5 | this lane's two sessions: the first has 140 assistant messages, all anthropic/claude-opus-5-5, and 20 turns that failed with connection errors; this one had 100 at 03:40Z, all anthropic/claude-opus-5-5. No refusal fallback answered any turn |

The final #37 text came from the second writer run, whose session finished it at 03:06:49Z. The tool itself then
hit its 1800-s subprocess timeout at about 03:35:55Z, because the session's omo process stayed open, and wrote no
output file. So the text is that session's final message (`PR-37/body-writer-r3-session.md`; transcript path in
`PR-37/WRITER-MODEL.txt`), and `body-r3.md` is that text plus the disclosure sentence. No second text was generated.
I didn't start another writer run, because its text would have needed a fourth prose round. I stopped the session's
orphaned memory-run supervisor with SIGTERM; no process of this lane's writer runs is left.

## For the judge

- Publish the two proof folders, then replace PROOF_URL in each `body.md` with the permalink of that folder's
  README.md: `proof-for-publish/unman__shaker__git-repo-argument-debian/` (same path as tracker c0f8d995; only
  README.md changed) and `proof-for-publish/unman__shaker__gh-signing-key/` (same path as tracker 0b444454).
- Nothing to push and no reply for either PR: nobody has commented on or reviewed them (snapshot 03:03:15Z), and
  `git ls-remote` at 03:25:53Z showed the heads in `pr_head_seen`. Each `push.md` has the check to repeat.
- `RESUBMIT-V3-unman-shaker-PR-36` supersedes the held `RESUBMIT-CODE-unman-shaker-36` (its JSON is still in
  `items/`, held by `held/RESUBMIT-CODE-unman-shaker-36.md`); never post both.
- Duplicates: these are our own open PRs (tracker `docs/submissions.md` rows 255-256); nothing else covers them.
  Our third PR here, unman/shaker#38, belongs to another lane and doesn't interact with #36 (PR-36/DECISION.md).

## Not covered

- #36: the `git.create` state and the package's `%post` were not run (named in the body).
- #37: no live run on the formulas' own templates, `fedora-42` and `fedora-43-minimal`: the 15 Dec attempt on a
  nested lab gave no result, and neither bare-metal host has those templates (`PR-37/logs/template-check.txt`,
  02:50Z). Also not run: the `create` and `clone` states, and the formulas installed as packages (named in the body).

## Tracker notes (not part of these PRs)

- On Fedora 44 both states still report one failed package name after the #37 fix: `nodejs` (a provide of
  `nodejs22`) and `pacman-key` (a command, not a package). Non-security and not user-reported, so it stays in the
  tracker (`RESUBMIT-CODE-unman-shaker-w2/TRACKER-NOTES.md`).
- The #36 proof scripts and logs published on 15 Dec name the lane in comments and in the swap-log line. No secret,
  host name or address; left as published.

## Follow-up for the orchestrator (shared tool, not changed here)

`/srv/lanes/prose_writer.py`: when the writer session has finished its text but the omo process stays open (the
session's memory-run supervisor), `subprocess.run(..., timeout=1800)` in `run_writer` raises `TimeoutExpired`. Nothing
catches it, not even the retry loop in `main`, so the tool exits with a traceback after 30 minutes and writes neither
the `--out` file nor MODEL.txt, though the session transcript holds the finished text. Here it happened on item
`RESUBMIT-V3-unman-shaker-PR-37-r3`; on the first run's item `-PR-37` the tool got out just before the timeout.

## Lab use

Neither session started a lab, VM or throwaway qube; the trees are unchanged, so no new end-to-end run was needed.
Both bare-metal hosts were checked between 02:45Z and 02:50Z: no qube, lock or swap of this lane.
