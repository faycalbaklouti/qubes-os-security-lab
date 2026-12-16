# RESUBMIT-V3-qvm-create-windows-qube: summary

Lane writer: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, the writer gate's model while Fable 5.2 access is
constrained). Transcript on aws2: 155 assistant messages at 03:13 UTC, all `claude-opus-5-5`, no refusal fallback.

| PR | keep or rewrite | commits | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|---|
| [QubesOS/qvm-create-windows-qube#102](https://github.com/QubesOS/qvm-create-windows-qube/pull/102) `[sec:mid]` | rewrite: shrunk to the security fix | 1 (`d6b9454`, tree `f339f4f9`, on `master` `3da35c5`) | `2 files changed, 17 insertions(+), 8 deletions(-)` -> `1 file changed, 1 insertion(+), 1 deletion(-)` | no unit tests in the repository; both shellcheck commands of its CI, same result on base and branch; 6 `install.sh` runs in dom0 of bare-metal Qubes OS 4.3.2 (Fedora 44: `master`, branch, branch with the fix reverted, branch normal use; Debian 13: branch tampered and normal use); command-level checks (real GitHub clone, foreign key, key added to `maintainers.asc`, the repository's own web merge) | `proof-for-publish/QubesOS__qvm-create-windows-qube__102-revision/` (to publish) | `JUDGE-QUEUE/items/RESUBMIT-V3-qvm-create-windows-qube-PR-102.json` (`pr-revision`) |

## PR #102

State read (snapshot 03:03 UTC and `git ls-remote` at 03:12 UTC): open, head `4f27f290` (one commit), base `master`
`3da35c5` (the upstream tip), no review, no comment, no label. No duplicate: the PR is ours (tracker
`docs/submissions.md` line 57).

Decision (`PR-102/DECISION.md`): the head bundled three changes in one commit. The branch keeps only the security fix,
one argument in `install.sh` (`git verify-commit HEAD` instead of the root commit). The two cleanup traps (the resources
qube left on its net qube after an early stop, and the temporary `qubes.Filecopy` rule left after an early stop) are
reliability changes without a demonstrated security impact, found by code analysis. So they leave the PR (one problem
per PR; this repository's maintainers had the bundled PR #40 split) and go to a tracker note. The commit message is new:
the old one said "Not run on a live dom0" and carried test notes.

Owner note: the check at `install.sh:119` is the one place that decides whether the clone is trusted before line 131
copies into dom0. `git verify-commit`: 1 place on base, 1 on head. Tests in their own commits: not applicable, the
repository has no tests and no fixtures (its guide: Fixtures none).

End-to-end proof (16 Dec 01:55-02:00 UTC, bare-metal Qubes OS 4.3.2, Xen 4.19.6, KSM off in dom0): with the tampered
mirror, `master` and the reverted branch printed Elliot Killick's 2019 signature, exited 0 and installed the tampered
program; the branch stopped at the check (exit 1) and installed nothing, with Fedora 44 and Debian 13. With the upstream
mirror the branch showed Marek's signature on `3da35c5`, exited 0 and installed a file byte-identical to upstream's,
with both templates. The runs used private mount namespaces (an empty QWT ISO placeholder, an overlay on `/usr/bin`), so
dom0 kept no file. Every qube created was removed (`SWAP.log` NOTE START 01:46:52Z, NOTE END 02:02:52Z, 0 left).

Council, code (`COUNCIL/RESUBMIT-V3-qvm-create-windows-qube-PR-102-code`, one critic per round, GPT 6.3 Astra each
time): round 1 plan, 5 blocking, all answered (option C kept); round 2 patch, 3 blocking, answered (commit message
narrowed, run evidence completed, tree unchanged); round 3 shape on tree `f339f4f9c6df4af35fefbef0603ef7ad4ade1b9d`:
`ship`, RESULT clean (`round-3/TREE.txt`).

Text (`PR-102/body.md`, sha256 `3aec455d...`): prose_writer.py, Claude Opus 5.5, from FACTS.md, the final patch and the
bodies of the merged maintainer PRs #86, #58 (marmarek) and #87 (fepitre); details in `PR-102/writer-record.md`. Council,
prose (`COUNCIL/RESUBMIT-V3-qvm-create-windows-qube-PR-102-body`, cut-only with a reader test, GPT 6.3 Astra): round 1
clean (14 cuts; 2 restorations, 2 reader-quoted sentences deleted); round 2 clean (5 cuts, to bring the testing fold to
five sentences; 1 restoration). The disclosure sentence was added by this lane from its records, before the rounds.
New title: `install.sh: Verify signature of HEAD instead of root commit [sec:mid]` (`PR-102/title.txt`).

## Mechanical checks and the answer to every WARN

- `style-check --kind shape --git <checkout> --base origin/master`: 0 failures, 0 warnings, tree `f339f4f9`.
- `style-check --kind commit-msg`: 0 failures, 2 warnings, both on the `install.sh:` prefix. Kept: the repository's own
  `install.sh` commits `dfde283` ("install.sh: Update GitHub URL") and `80338ee` use that prefix with a capital after the
  colon, as does marmarek's `cc83cbc` ("Win11: Create partitions using diskpart.exe"); the repository guide says
  "capitalized after colon".
- `style-check --kind pr-body --sec` on `body.md` with the title: 0 failures, 1 warning (W12, two possessives in "from
  the clone's HEAD into dom0's `/usr/bin`"). Kept as the writer and both cut rounds left it: both are on plain nouns,
  and changing it would be new prose after the cut rounds.
- `style-check --kind issue` on the proof README: 0 failures, 7 warnings. The models-line warning is about bodies; this
  is the proof page, where the per-step list belongs. Four W11 warnings are on lines that list hashes, log files and
  commit names a reader needs to find or compare. Two (S11, S6) are on the one-line `Models used:` list, kept in the form
  the other proof pages use.
- `style-check --kind issue` on the tracker note: 0 failures, 1 warning (W11 on the line listing the six log files a
  reader opens).

## Models for each step

- Finding (before 12 Dec): not recorded (RESUBMIT-ATTRIB `attribution.json`, finding empty).
- First patch, head `4f27f290` (12 Dec): Gemini 4 Neon and Gemini 4 Carbon; first PR text: Gemini 4 Neon. Both are
  replaced by this revision.
- First end-to-end test (12 Dec, lane L7b): Claude Opus 5.5.
- Kind and priority `[sec:mid]` (14 Dec, SEC-KIND-XFAM): Claude Opus 5.5.
- This revision: decision, plan, patch and commit message, test scripts, the six installer runs, the command-level
  checks, the proof README, FACTS.md, the tracker note and the queue item: Claude Opus 5.5 (this lane). The one changed
  line can only read `git verify-commit HEAD`, so it equals the line of the Gemini-written head; the commit itself was
  rebuilt from `master` in this lane.
- Review: GPT 6.3 Astra (code rounds 1-3, prose rounds 1-2 with their reader checks).
- PR text: Claude Opus 5.5 through prose_writer.py; disclosure sentence, two one-word security-grounds fixes and the
  restorations after each round: Claude Opus 5.5 (this lane).

## Left for the orchestrator

- Publish `proof-for-publish/QubesOS__qvm-create-windows-qube__102-revision/` (push.md step 5); leave the 12 Dec
  folder `proofs/QubesOS__qvm-create-windows-qube__102/`, which the issue and the tracker note link.
- Issue QubesOS/qubes-issues#11392: its live body still describes the two cleanup problems. The queued item
  `RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11392` (02:48 UTC) rewrites it to the signature problem and matches this
  revision; it should land before or with this item. This lane queued no issue edit.
- Tracker note `PR-102/TRACKER-NOTE-cleanup-traps.md` with `PR-102/cleanup-traps.diff`: the two cleanup changes, not
  submitted (no security impact shown, not reported by users).
- Tooling: prose_writer.py lost two finished texts to its 1800 s timeout, because `omo` waits for its
  `memory-run-supervisor.mjs` child after the reply. Dozens of those supervisors were running on aws2 at 02:58 UTC
  (`PR-102/writer-record.md`).
- Seen while testing, not part of this PR: `install.sh` prints the gpg result and goes on without a prompt, so the
  out-of-band check it asks for can only happen after the copy into dom0.
