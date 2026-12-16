# QubesOS/qubes-core-qrexec#261: decision

Decision: **rewrite, smaller; held: the council's last round said shrink, and the live run found a mixed-version problem that needs the maintainers' decision.** The five calls that move a variable-length control message switch to the existing `read_vchan_all()`/`write_vchan_all()`; nothing else in the C code changes. Decided on 16 Dec 2026 by this lane (RESUBMIT-V3-core-qrexec-2), running on Claude Opus 5.5, after plan round 1 (Gemini 4 Neon), patch round 2 (GPT 6.3 Astra) and shape round 3 (GPT 6.3 Astra, shrink).

## State read

Open, head `2e2737bf` on `main` `af105736`, one commit, no review, no comment by a person (Codecov only). It closes QubesOS/qubes-issues#11377 (ours; `C: core`, `P: minor`, `needs diagnosis`, `pr submitted`, `affects-4.3`).

## Why rewrite

- The posted patch was written by Gemini 4 Carbon (RESUBMIT-ATTRIB). The 15 Dec rework ran on lanes4 (no readable transcript); nothing of it is reused.
- It also converted three calls that move fixed or short data, made `read_vchan_all()`/`write_vchan_all()` fail on a 0 return, and edited a type and whitespace (C3.3).

## Owner note (C1.2)

1. Owners: `handle_message_from_agent()` (reads the `MSG_TRIGGER_SERVICE3`/`4` parameters), `handle_cmdline_body_from_client()` (forwards a command line), the agent's `handle_server_exec_request_init()` (reads it).
2. Helpers reused: `read_vchan_all()`/`write_vchan_all()`, as dbc3ac84 did for the agent's send.
3. Siblings: headers, the 8-byte `params` and the default user name fit the ring and stay single calls.
4. Places changed: the two parameter reads, the two command-line sends (explicit user and `DEFAULT:`), the agent's read.

Duplication counts (C3.7), base -> head: `read_vchan_all(` 5 -> 8, `write_vchan_all(` 6 -> 8 (helpers replacing single calls), raw `libvchan_recv(`/`libvchan_send(` in daemon/ and agent/ -5.

## Commits and size

- `83d6f88` `Read and write long qrexec requests in parts` (tree 551b0ef9), `6cdce31` `tests: cover control messages larger than the vchan ring` (four daemon tests, one agent test on the existing fixtures).
- Diff against `main`: posted head `5 files changed, 75 insertions(+), 16 deletions(-)`; revision `4 files changed, 60 insertions(+), 7 deletions(-)`. Final tree `e1083e869bb4e20f1a186cb90fed145bd09440e7`.

## Why held

1. Shape round 3 (the council's last round) said shrink: remove the generic trigger helper and use the existing `trigger_service()` for the v4 test. Done (+64 -7 -> +60 -7, test-only). The new tree has had no shape review, and `council.py` runs a fourth round only with GRANT-ROUND-4 from the orchestrator in `/srv/lanes/council/RESUBMIT-V3-core-qrexec-2-PR-261/`.
2. The live run of 16 December (bare metal, proof-for-publish/QubesOS__qubes-core-qrexec__261-v3) answers round 2's second blocking point, and the answer is a problem: with the change in dom0 and the official 4.3.15 agent in the target, a 4,500-byte call makes the target's daemon exit, so the target loses qrexec. With the official dom0 only the caller loses it, and no qube can make another lose qrexec this way. This is the upgrade case the repository guide asks to keep working (#182, #141, #98). The fix needs a design choice for the maintainers (FACTS.md, "The open problem": accept it, refuse command lines longer than the ring, or have the agent announce that it reads long messages in parts). Per C6.3 and the maintainer-view rule, that is a question for them, not a guess in the code.

Prepared for whoever decides: the proof page, FACTS.md, and the bundle of the current branch (PR-261/PR-261.bundle, tree e1083e86, head 6cdce313; not queued). Not prepared: the body and the queue item, which follow the design decision and a shape round on the tree that ships.

The posted PR body also says long dom0 command lines already worked with the official packages; the 16 December run shows that the target's daemon exits on a 5013-byte command line (TRACKER-NOTES.md 9).

## Limits stated in the body

- Both sides can wait on each other when long messages cross at the same moment (tracker note 1). The posted PR had the same property.
- Mixed versions: measured live (FACTS.md).

## Checks

`main` 404 passed; fix-only commit 404 (tree 551b0ef9); both commits 409 (tree e1083e86); ASan/UBSan 409, fuzz and vim pass on e1083e86; black and pylint clean on each commit. Each of the five new tests blocks on `main` plus the tests (tree b78c286c, stopped after 60 s) and passes with the fix (tree e1083e86) in about 0.3 s. `style-check`: commit messages 0 FAIL 0 WARN, `--kind shape` 0 FAIL 0 WARN.

## Withdrawal (16 Dec 2026, after 07:19 UTC)

The orchestrator decided to withdraw QubesOS/qubes-core-qrexec#261, with no shape round 4 (ORCHESTRATOR-DECISIONS.md). The reason is the mixed-version result above: with the change in dom0 and the official 4.3.15 agent in the target, a 4,500-byte call from another qube makes the target's daemon exit, which the official dom0 doesn't allow, and the repository wants that upgrade case to keep working (#182, #141, #98). Also, the posted body's claim about long dom0 command lines is wrong (TRACKER-NOTES.md 9).

This lane wrote one closing comment (comment.md, from FACTS-withdraw.md through prose_writer.py --kind reply, then one cut-only reply round, council RESUBMIT-V3-core-qrexec-2-PR-261-close round 1, clean) and queued JUDGE-QUEUE/items/RESUBMIT-V3-core-qrexec-2-PR-261.json (kind pr-withdraw). Nothing is pushed, and the branch stays as it is. QubesOS/qubes-issues#11377 stays open. The finding stays in TRACKER-NOTES.md 8 and 9, and the proof page is proof-for-publish/QubesOS__qubes-core-qrexec__261-v3 (its title and lead now say the PR was withdrawn). The bundle PR-261.bundle (tree e1083e86) is kept for reference and is not queued.

