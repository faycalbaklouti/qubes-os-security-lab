# RESUBMIT-V3-mgmt-salt: lane notes

Lane model: Claude Opus 5.5 (`anthropic/claude-opus-5-5`, `PI_MODEL=claude-opus-5-5`). The writer gate gave this lane Opus 5.5 while Fable 5.2 access is constrained; every record below names it.

skills loaded: qubes-code-quality, qubes-description-quality, clear-human-communication, qubes-maintainer-review, qubes-submission-council 2026-12-16T01:52Z
guide read: qubes-mgmt-salt 2026-12-16T01:51Z (references/repos/qubes-mgmt-salt.md and families/management.md)

## State read, 16 Dec 2026

- QubesOS/qubes-mgmt-salt#50 (anonymous API, 01:54:41Z): open, not a draft, head `81774bc788505c8347a6a9b626f45010e80535fe` (one commit), base `main` at `f3619c8a669cc76961f551fae64ed618b0d6e4bb`. No review, no review comment, no issue comment. Statuses: GitLab pipeline success, code-signing success, maintainer-tag pending. The GitHub snapshot of 00:55Z shows the same.
- QubesOS/qubes-issues#11412: no comment.
- `main` of QubesOS/qubes-mgmt-salt: `f3619c8a`, unchanged (lab clone fetched 01:54Z, and a fresh clone here).
- Open PRs in the repository: only #50 (anonymous API).
- Our records: `docs/submissions.md` row for #50 (`sec:mid`). JUDGE-QUEUE: `RESUBMIT-CODE-mgmt-salt-50` held (written before the 15 Dec standards; reused here), `TIGHTEN-POSTS-20261214-r04-...-50` held (superseded), `RESUBMIT-ISSUES-qi-8-qubes-issues-11412` held (the issue's own body edit, not this PR), `EXP-U45-qubes-ansible-unique-mgmt-dispvm-pr` held (another repository). No duplicate of this item.
- Class (REVIEW-RULES): (f) nothing pending from a maintainer. No reply is owed, so no `reply_file`.

## Reused from the earlier rework (RESUBMIT-CODE-mgmt-salt)

- The revision commit `17909d5f6ab3ba0e35cbdd516836e245521a3a1c`, tree `2875bb75a1282568a1adaedbe63baedab71cf04f`, from its bundle (sha256 `83ba6be4...5ef2`, verified with `git bundle verify`). Author and committer faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, one commit on `f3619c8a`.
- Its plan and council (`COUNCIL/RESUBMIT-CODE-mgmt-salt-50/`, rounds 1-9), its live finding and its end-to-end proof, published as tracker `proofs/QubesOS__qubes-mgmt-salt__50/` at commit `5b975265dd8b6c08228866fd1c49bdb42ac7dc2e`. The tree, the base and the PR head are the same as when that proof ran, so it still holds.

## Checks run in this lane

- `style-check --kind commit-msg --repo QubesOS/qubes-mgmt-salt` on the commit message: 0 failures, 0 warnings, 2 low INFO items (W7 "It" on line 6 refers to qubesctl, the subject of the sentence before; S3 "is taken" keeps the name as the topic). Both kept.
- `style-check --kind shape --git <clone> --base origin/main`: 0 failures, 0 warnings; tree `2875bb75...`; 27 changed non-test code lines.
- pylint 4.2.0 with the repository's `.pylintrc` (without its `init-hook` line), `qubessalt qubesctl ssh-wrapper`, on `main` and on the final tree: 85 messages each, identical sets with line numbers ignored; exit status 30 on both. `python3 -m py_compile` passes. salt and qubesadmin aren't installed in that venv, so import errors appear on both sides alike.
- Duplication (C3.7), base to head: `add_new_vm(` 1 to 1; `del self.app.domains[` 0 to 1; `dispvm.kill()` 1 to 1; `dispvm.start()` 1 to 1; `except` handlers on `qubesadmin.exc` 1 (two exceptions) to 3 (one each, because each needs different handling).
- `git diff --shortstat origin/main`: PR head 16 insertions, 12 deletions; final 15 insertions, 12 deletions.

## Shape review (council `RESUBMIT-V3-mgmt-salt-PR-50-shape`, tree `2875bb75`)

- Round 1 (02:03Z), GPT 6.3 Astra: `shrink`, one point: delete `return_data = "NO RESULT"`. Rejected with evidence (round-1 RESPONSES.md): the line is `main`'s (0e35693, 2016), dead there too, directly above the same `try:`; outcome (c), tracker note `notes/dead-no-result-initialization.md`. pylint gives the same 85 messages with and without it. No code changed.
- Round 2 (02:08Z), GPT 6.3 Astra: `ship`, no blocking point; it confirmed the rejection holds (reversing the patch gives `main`'s blob `927f685`). `round-2/TREE.txt` records tree `2875bb75a1282568a1adaedbe63baedab71cf04f`.

## Body

- `prose_writer.py` (writer `anthropic/claude-opus-5-5`, from `.fable.state`) started 02:12:29Z. The writer session finished at 02:13:35Z (stop reason `stop`, lifecycle `done`), but the `omo` process didn't exit, and the tool timed out at 1800 s without writing its output. During the run, `prose_writer.py` was changed on disk (retry on the gateway's "Publisher model not found" error). `PR-50/body-draft.md` is the session's final assistant text, extracted by the tool's own rule (`PR-50/body-draft-PROVENANCE.md`). 21 of 55 writer folders on aws2 have no MODEL.txt, and most finished runs took 13-29 minutes: a follow-up for the tool, not for this PR.
- style-check on the draft plus the disclosure: 1 FAIL (`security-grounds`: attacker, what they control, what was shown). Fixed by editing two sentences of the first paragraph (`PR-50/body-edits-before-round.md`).
- Prose round (council `RESUBMIT-V3-mgmt-salt-PR-50-body`, round 1, 02:47Z), GPT 6.3 Astra for cuts and reader: clean, 11 cuts applied. Author step: 3 required facts restored, the reader-skipped sentences deleted (the guard paragraph whole, because its other two sentences pointed at the deleted ones); every change is in that round's RESPONSES.md. No second round: the first was clean.
- Final `PR-50/body.md`: style-check 0 failures, 1 warning (the lead names the restore command, the precondition itself). 258 visible words.

## Proof page

- `proof-for-publish/QubesOS__qubes-mgmt-salt__50/` on the lab host is the published folder (tracker `5b975265`) with only README.md changed: a paragraph on why the name stays (qubes-doc `43dfee9c` salt.rst line 639; qubes-core-admin-client `e0746d6f` dispvm.py lines 170-174 and 371-376, both fetched from GitHub by hash and read), one clause on `auto_cleanup`, and the per-step model line from the transcripts. style-check `--kind issue`: 0 failures, 1 warning (the one-line model list).

## Queue

- `JUDGE-QUEUE/items/RESUBMIT-V3-mgmt-salt-PR-50.json` (02:59Z), kind `pr-revision`; every path in it exists on the lab host.

## Lab

- No VM, qube or lab was started by this lane; the end-to-end proof of the earlier rework holds because the tree, the base and the PR head are unchanged.
