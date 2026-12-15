# RESUBMIT-CODE-mgmt-salt: summary

Our open pull request QubesOS/qubes-mgmt-salt#50 was brought in line with the rules of 14 Dec 2026. Its code is rewritten, smaller, and every step is recorded. Nothing was pushed, posted or mailed; the judge does that from the queue item.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-mgmt-salt#50](https://github.com/QubesOS/qubes-mgmt-salt/pull/50) | rewrite, smaller (`PR-50/DECISION.md`) | before: 16 insertions, 12 deletions (head 81774bc7); after: 15 insertions, 12 deletions (commit 17909d5f, tree 2875bb75) | The repository has no test suite and CI only builds packages. Lint: the same 80 pylint messages on main and on the fix. Packages built from the spec. Live on bare-metal Qubes OS 4.3.2: the restored-qube check fails with the shipped 4.2.4-1 and with main, passes with the fix, and fails again with the fix reverted. Normal use and 9 failure or interruption cases also ran (`PR-50/TESTS.md`). | `proof-for-publish/QubesOS__qubes-mgmt-salt__50/`, to be published as `proofs/QubesOS__qubes-mgmt-salt__50/` | `JUDGE-QUEUE/items/RESUBMIT-CODE-mgmt-salt-50.json`, kind `pr-revision`, `not_before` empty |

## The revision

One commit on main f3619c8a, replacing the PR's only commit. `ManageVM.salt_call()` always creates a new management DispVM with the same name as before, so qubesd refuses a name that a restored qube already holds, and qubesctl never gives that qube root in the target. The cleanup removes a DispVM that never started. It also ignores the removal error that qubesd 4.3 raises after Ctrl-C early in the start, a failure reproduced on the installed package (`PR-50/LIVE-FINDING.md`). The random name suffix and the #10243 handling of the first commit are gone; #10243 is a tracker note. A shared-prefix name clash, the other side issue, is already in the tracker.

The security grounds are in the first lines of `PR-50/push.md` and the item's notes. The attacker is whoever prepared a backup restored in paranoid mode. The boundary crossed is root in another existing qube, plus a copy of its pillar. The precondition is the restore plus a later qubesctl run for that target. It was shown live, before and after the change. The tag stays `[sec:mid]`, the same as the issue.

## Council and shape review

`/srv/lanes/council/RESUBMIT-CODE-mgmt-salt-50/` on aws2, copied to `COUNCIL/RESUBMIT-CODE-mgmt-salt-50/` on the lab host. Round 1 was the plan. Rounds 2 to 5 and 7 were patch rounds; round 4 was blocking and was answered after the live finding. Rounds 6 and 9 were shape rounds on tree `2875bb75a1282568a1adaedbe63baedab71cf04f`, and both were clean, with three `ship` verdicts each. Round 9 ran on the final commit and message and is the last round. Round 8 was interrupted after one critique and doesn't count (`round-8/INTERRUPTED.md`). GPT 6.3 Astra and Gemini 4 Neon are the families other than the author's; in round 9 each critic ran on its own model. Every round has its `RESPONSES.md`.

Checker on the final commit: `style-check --kind commit-msg` 0 failures, 0 warnings; `--kind shape` 0 failures, 0 warnings, 27 changed non-test lines. On the proof README, `--kind issue` gives 0 failures and 1 warning. The warning is the `Models used:` line, one sentence in its required form.

## Who wrote what (from the transcripts, model of each assistant message)

| Part | Model |
|---|---|
| Code (every edit of `qubessalt/__init__.py`) | Claude Fable 5.2 (14 Dec) |
| Commit message | Claude Fable 5.2, edited by Claude Opus 5.5 (14 Dec 22:44-22:59 UTC, refusal fallback) |
| Decision, plan, live runs, live finding, tracker notes | Claude Fable 5.2 (14 Dec) |
| Final-pass reading, lab cleanup, TESTS.md and DECISION.md updates, proof README | Claude Opus 5.5 (14 Dec from 22:43 UTC, and 15 Dec) |
| FACTS.md, push.md, queue item, this summary, round-9 answers | Claude Opus 5.5 (15 Dec; the writer gate chose it while Fable 5.2 access is constrained) |
| PR body | not written here; the prose step writes it from `PR-50/FACTS.md` |

GPT 6.3 Astra answered 33 lane turns with read-only checks and wrote nothing. Claude Fable 5.1 answered in two attempts that wrote no file. No Gemini model wrote anything here. The suggested `Models used:` line is in `PR-50/FACTS.md`, under "Trailer lines".

## Tracker notes (not sent: non-security, unconfirmed, or others' code)

- `notes/10243-start-error-replaced.md`: "No such domain" in place of the real start error (QubesOS/qubes-issues#10243). Non-security, so no PR.
- `notes/qubesctl-does-not-exit-after-ctrl-c.md`: a worker-pool race in main after Ctrl-C while salt runs. This is code we didn't write.
- `notes/stale-qubesctl-rules-after-sigkill.md`: qrexec rules outlive a killed run. Unconfirmed lead, no security impact demonstrated.
- `notes/del-no-response.md`: no handler when qubesd stops answering during the removal. Not reproduced.

## Lab state

This session started no VM. The live runs of 14 Dec used perf2bm under its lock. The lane's END line there (14 Dec 23:03 UTC) says all throwaway qubes were removed and the stock package was back with `rpm -V` clean, and a check on 15 Dec at 11:16 UTC confirmed it: no qube, process or policy file of this lane is left.
