# Facts for QubesOS/qubes-core-admin#1036

Input for the prose step, not a text to post. Written 14 Dec 2026 by Claude Fable 5.2 from the final diff (commit e5cb6ef3, tree dbab1ff6) and the published proof README; an earlier version of this file by Claude Opus 5.5 was not used. Placement marks: V visible, F fold, P proof folder only, X drop.

## The item

- PR https://github.com/QubesOS/qubes-core-admin/pull/1036, branch `faycalbaklouti:fix/firewall-expire-on-resume`, base `main`. One commit replaces the PR's one commit.
- Title today: `api/internal: drop expired firewall rules on resume [sec:low]`. The new commit subject is `Drop expired firewall rules on resume`, so the title becomes `Drop expired firewall rules on resume [sec:low]`.
- No issue; the PR carries the explanation. No review and no comment by a person so far.

## Security grounds (first lines of the text, D4.1)

- Who: software in a qube that the user restricts with firewall rules. It controls only its own traffic.
- Boundary: the firewall qube keeps forwarding that qube's traffic to destinations the rules forbid, after the end time of a temporary rule that dom0 already shows as ended.
- Precondition: a temporary rule (`expire=`, what Qube Settings writes for "Allow full access for N min") is active when the system suspends. Default settings otherwise.
- Shown: on Qubes OS 4.3.2 the rule stayed in the firewall qube's QubesDB for 191.4 s after the wake-up, and 1829 UDP packets and 366 TCP SYNs that only this rule allowed reached the upstream qube after its end.
- What sets the priority: the qube gets no more network time than the user granted. It gets the rest of it after the wake-up.

## Facts

- [V] Symptom: after a suspend, a temporary firewall rule stays enforced in the firewall qube for as long as the system slept, at most the time the rule had left, while `qvm-firewall list` no longer shows it.
- [V] Cause: `Firewall.save()` schedules the removal with `loop.call_later()`, and that clock doesn't advance while the system is suspended.
- [V] Change: before `internal.SuspendPost` resumes the qubes, it saves the firewall of every qube that has a rule with an end time. Saving already skips expired rules, updates the net qube's QubesDB and schedules the timer for the rules still valid.
- [V, one clause, only if the text has room] Why this design: it calls the existing `Firewall.save()` and adds no expiry logic. Independent of QubesOS/qubes-core-admin#999; either can merge first.
- [V] Verification: live on a nested Qubes OS 4.3.2 lab with about four minutes of S3 per arm. The rule left the firewall qube's QubesDB 191.4 s after the wake-up with `qubes-core-dom0` 4.3.53-1, 0.9 s after it with the package built from v4.3.53 plus this change, and 187.1 s after it with the signed 4.3.53-1 installed again.
- [V] Proof link: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/a66993cb196b11f9a3ec3aa5b05101e267525f67/proofs/QubesOS__qubes-core-admin__expire-on-resume/README.md
- [V, the one limit] With the fix, 17 UDP packets and 4 TCP SYNs still passed until the resumed firewall qube applied the update, 29.6 s after the wake-up in that lab. dom0 can't shorten that part. Not measured on real hardware.
- [F] The three-arm table from the proof README: time asleep, time rule A had left, QubesDB and nftables removal times, packets that only rule A allowed (stock 1829 UDP and 366 TCP SYN; fix 17 and 4; stock again 417 and 83), rule B.
- [F] Must keep working, all pass (proof README): a temporary rule still valid at the wake-up keeps working and ends on time; permanent rules after the resume; the three qubes are `Running` after the wake-up; a halted qube with a truncated `firewall.xml` logs `Failed to expire firewall rules` and the resume goes on; a temporary rule without any suspend ends on time; a client with 82 rules. The last two ran with the first form of the commit, which selected the qubes differently and makes the same two calls.
- [F] Unit test and CI on the final tree: `test_002_suspend_post_expire_firewall_rules` fails on the base with only the test added, passes on the commit, fails with `qubes/api/internal.py` reverted. The repository's CI commands in a Fedora 41 container: 1073 passed against 1072 on `main`, the same 50 failing or erroring test ids as `main` (storage and pool tests the container can't run), pylint 10.00/10, mypy clean, black unchanged.
- [F] Other limits: a wall-clock step while a temporary rule is active is not covered; `SuspendPost` now loads `firewall.xml` of halted qubes too, so a broken file in a halted qube logs one warning per resume; the timer set before the suspend is not cancelled and saves the same rules once more when it fires, as every expiry does today.
- [F or one clause] Release 4.3 is affected (shown on 4.3.53-1). The commit cherry-picks onto `release4.3` d092db8b without conflict.
- [X] Lab names and build tags (`lab A`, `lab B`, `.u27v`), lane names, the history of the first form beyond the one clause above.

## What changed in this revision

- `qubes/api/internal.py`: nothing. Blob 2035df8d is identical to the PR's current head d3b98311 and to the file in the package of the published proof, so the live run stands.
- `qubes/tests/api_internal.py`: the new test lost the setup lines that served no assertion, the expiring rule has an explicit `expire` value, the comment says only what the assertion checks.
- Commit message: new subject without the `api/internal:` prefix, present tense, no `Co-authored-by` trailer.
- `git diff --shortstat` against the base: 42 insertions before and after.

## The commit that ships

- Commit e5cb6ef3e45a7e2154f4f895efb78b4f13152a20 on parent e4f81ba169bc (the same parent as the live head). Tree dbab1ff64554b1127b77c81dad792e62ac75a9d6.
- It merges into `main` a9419362 without conflict, and `qubes/tests/api_internal.py` passes on the merged tree.
- Shape rounds: round 1 on tree 39ec465f and round 2 on tree dbab1ff6, both clean with three `ship`.

## Models, for the disclosure line (from the lane records and transcripts)

- Finding: Claude Opus 5.5 (lane EXP-U27, its SUMMARY.md: all steps on `anthropic/claude-opus-5-5`).
- Verification and the patch: Claude Fable 5.2 (lane EXP-U27-ver, its SUMMARY.md: every step on `anthropic/claude-fable-5-2`). This revision's test and commit message: Claude Fable 5.2.
- Review: Gemini 4 Neon for kind and priority (lane EXP-U27-PR-GEMINI-REVIEW; its transcript has 105 Gemini messages and 1 by Claude Opus 5.5); GPT 6.3 Astra, Gemini 4 Neon and Claude Opus 5.5 for the two shape rounds.
- Text: to be written by the prose step. The body now on the PR was posted by the judge session of `JUDGE-QUEUE/done/EXP-U27-expire-after-suspend-pr.md`; that record names the model.
