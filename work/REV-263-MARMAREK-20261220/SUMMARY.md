# REV-263-MARMAREK-20261220: answer to marmarek's review of QubesOS/qubes-core-qrexec#263

Priority: maintainer. Nothing was pushed, posted or mailed by this lane.

## Result

marmarek asked, on the changed line 849 of `qrexec/policy/parser.py` ("`self.target` as in the non-remote case?"), in a review with "changes requested" and no other text, whether the RemoteVM branch should pass `self.target` like the other branches.

The answer is to keep the line, and nothing changes in the PR. The other branches hand the target to qrexec-daemon, which takes a name or a `uuid:...`. The RemoteVM branch hands it, inside `TRANSPORT_RPC+<target>+<service>`, to the relay qube's transport script. That script can find a RemoteVM only by name, because qubes-core-admin writes only `/remote/<name>` into the relay's QubesDB (`qubes/ext/relay.py` L38-42 at upstream main `fb2b66d8`). `self.target` stays `uuid:...` after an `allow target=uuid:...` rule (`test_087_eval_override_target_uuid`) and when the caller gives a UUID. So with `self.target` the PR's UUID redirect test fails, and a `target=uuid:` rule for a RemoteVM that the caller names, which works on `main` today, would give the relay a UUID it can't look up. The brief's step 2 covers this case ("If his suggestion would break a case our change meant to cover, show that case with a test and explain it in the reply instead"), and both council rounds agreed.

So only a reply is queued. There is no `pr-revision` item, no body edit and no new live run. The tree is still `ce404c673990757b8aa7b1de00735face6451a8a`, and its published proof page stands.

## State check

- Snapshot of 18:17:34Z and the live anonymous API at 20:30Z and 20:49:46Z agree: PR open, head `b21d985c14713a1fe88fc6149beb3d53b4702e38`, updated_at 14:32:41Z. The only review is 6430709835 (marmarek, CHANGES_REQUESTED, empty body). The only review comment is 4993427594, with no reply. The only issue comment is codecov's.
- No queue item answers it yet (items, claimed, held, parked, prejudge and done were checked for `4993427594` and `REV-263`).
- Upstream `main` moved to `b36b251` (19 Dec, docstrings and Sphinx markup only). The PR still merges without conflicts, and nobody asked for a rebase.

## Tests (aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636, 20:39Z)

`cases.py` (scratch harness, in `evidence/`) prints the transport service for six cases. Trees: `main` b36b251, PR head b21d985, and PR head with `{self.target}` in line 849 (a scratch worktree, never committed).

| # | Case | main | PR head | `self.target` |
|---|---|---|---|---|
| 1 | `ask`, caller `@default`, `test-remotevm1` picked (#10914) | `@default` | `test-remotevm1` | `test-remotevm1` |
| 2 | `allow target=test-remotevm1`, caller names `test2-remotevm2` | `test2-remotevm2` | `test-remotevm1` | `test-remotevm1` |
| 3 | `allow target=uuid:<test-remotevm1>`, caller names `test2-remotevm2` | `test2-remotevm2` | `test-remotevm1` | `uuid:3d225b39-...` |
| 4 | `allow target=uuid:<test-remotevm1>`, caller names `test-remotevm1` | `test-remotevm1` | `test-remotevm1` | `uuid:3d225b39-...` |
| 5 | `allow`, caller gives `uuid:<test-remotevm1>` | `uuid:3d225b39-...` | `test-remotevm1` | `uuid:3d225b39-...` |
| 6 | `allow`, caller names `test-remotevm1` | `test-remotevm1` | `test-remotevm1` | `test-remotevm1` |

`python3 -m pytest -o 'python_files=*.py' qrexec/tests/policy/parser.py` (Python 3.12.3, pytest 7.4.4): the PR head passes all 108 tests. With `{self.target}`, 1 fails (`test_136_execute_remotevm_redirected_by_uuid`, where the relay gets `uuid:3d225b39-88e9-4696-8978-b27c1360e041`) and 107 pass.

Live evidence that a relay refuses a `uuid:` target already exists. On official 4.3.15-1 packages on 14 Dec, the call got "Request refused" (exit 126), in the tracker's `proofs/QubesOS__qubes-core-qrexec__263/logs/live/1-official/uuid-target.txt`. No new live run was needed, because no package changes. The full suite, lint and the end-to-end runs of tree `ce404c67` are on its proof page.

## Queued (JUDGE-QUEUE/items/)

| id | kind | what |
|---|---|---|
| REV-263-MARMAREK-20261220-reply | `reply`, `in_reply_to` 4993427594, `"priority": "maintainer"` | `reply.final.md`, sha256 `49ec50da00f6949e4042a511c5e02c82ae926ec02df364a6ae816f584fb49d44`; `proof` is the PR's current proof page, which still holds for the unchanged tree |

Reply text (final, round 2's `cut-reply.md` byte for byte):

> No, the relay finds a RemoteVM only [by its name](https://github.com/QubesOS/qubes-core-admin/blob/fb2b66d8a11b8d11ded97decce978ce9b18c6f28/qubes/ext/relay.py#L38-L42), and `self.target` stays a UUID after an `allow target=uuid:...` rule. The relay would refuse the call, and the UUID redirect test in this PR fails, so I kept the name.
>
> Written with AI assistance (test runs by Claude Opus 5.5, reply drafted by Claude Opus 5.5, checked by GPT 6.3 Astra).

## Council (COUNCIL/REV-263-MARMAREK-20261220-reply/)

- Round 1, plan (`PLAN.md`, options K keep, S `self.target`, C keep plus a comment): GPT 6.3 Astra, 0 blocking points, chose K. `RESPONSES.md` answers all four non-blocking points, and the choice is recorded at the end of PLAN.md.
- Round 2, reply, cut and reader: GPT 6.3 Astra, 2 cuts applied, 0 open reader points, RESULT clean. `RESPONSES.md` answers both cuts and all seven reader answers.
- No shape round, because no code changes. The last shape review of tree `ce404c67` said ship (council RESUBMIT-V3-core-qrexec-2-PR-263 round 2, GPT 6.3 Astra).

## Style-check (`style-checks.txt`)

- `reply.final.md`, `--kind reply`: 0 failures, 0 warnings (66 visible words, information only).
- Commit messages of the unchanged commits `bc68312` and `b21d985`, `--kind commit-msg`: 0 failures, 0 warnings. An INFO S2 prompt on the fix commit's first body line is a `[low]` re-read prompt, and that message isn't changing.
- Branch, `--kind shape --base af10573 --last-review 2026-12-20T14:32:41Z`: 0 failures and 2 warnings, both `test-copy` on the expected answer blocks of `test_135` and `test_136`. Every `execute()` test of `TC_40_evaluate` asserts that block inline. That is the module's own pattern, it was answered the same way by RESUBMIT-V3-core-qrexec-2, and marmarek's review doesn't touch it. INFO review-gap: 6.2 h.

## Models per step

| Step | Model |
|---|---|
| finding (the question) | marmarek (a person) |
| state check, code reading, comparison runs and tests | Claude Opus 5.5 (this lane) |
| PLAN.md, NOTES.md, fact sheet, RESPONSES.md, queue item, this summary | Claude Opus 5.5 (this lane) |
| reply text | Claude Opus 5.5 through `prose_writer.py` (WRITER-OUT model=claude-opus-5-5). One verb and the model names were filled in by Claude Opus 5.5 (this lane) before round 2, and GPT 6.3 Astra cut it. |
| plan review (round 1) | GPT 6.3 Astra (`openai/gpt-6.3-astra`, actual `gpt-6.3-astra`) |
| reply cut and reader test (round 2) | GPT 6.3 Astra (`openai/gpt-6.3-astra`, actual `gpt-6.3-astra`) |
| code | none in this lane (the PR's code is unchanged) |

This lane's transcript (`/srv/lanes/REV-263-MARMAREK-20261220/out.jsonl` on aws2): all 239 assistant messages up to 20:51Z are `anthropic/claude-opus-5-5`, with no refusal fallback. Fable was unavailable at start (`family.note`), so the writer gate chose Opus 5.5.

## Deviations from the brief

- Steps 3 to 6 (revision, shape review, re-proof, body) and the `pr-revision` item were not done. Step 2's alternative applies: the suggestion would break a case the change covers, so the reply explains it, and the PR's own test shows the case.
- There is no `proof-for-publish/` folder, because the reply links only the core-admin lines. The raw comparison outputs stay in `evidence/` for the judge.

## Follow-ups (not for this lane)

- If marmarek still prefers `self.target` after the reply, a later lane implements it (and changes or drops `test_136`) or withdraws the PR. That is his decision (code skill C6.3).

## Cleanup

The scratch clone and its three worktrees on aws2 were deleted. No VM, lab, container or dom0 package swap was started, so nothing else needed removal.

## Files (lab host, /srv/qubes-lab/runs/completion-20261212/REV-263-MARMAREK-20261220/)

`SUMMARY.md`, `STATUS`, `NOTES.md` (state check, owner note, what was asked), `PLAN.md`, `round-1-RESPONSES.md`, `round-2-RESPONSES.md`, `facts-reply.md`, `reply-draft.md` (writer output), `reply.md` (round 2 input), `reply.final.md` (the text to post), `REV-263-MARMAREK-20261220-reply.json` (copy of the queue item), `style-checks.txt`, `fix-commit.diff`, `council-r1.log`, `council-r2.log`, `examples/`, `evidence/` (`cases.py`, `cases-main.txt`, `cases-head.txt`, `cases-self-target.txt`, `pytest-policy-parser-head.txt`, `pytest-policy-parser-self-target.txt`).
