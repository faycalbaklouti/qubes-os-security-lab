# RESUBMIT-CODE-mgmt-salt: lane notes

Lane host aws2, session model anthropic/claude-fable-5-2 (PI_MODEL, PI_PROVIDER; every assistant message in out.jsonl so far carries that model).

skills loaded: qubes-code-quality 2fd6207f, qubes-description-quality 3e31c4ef, clear-human-communication 7c53c016, qubes-submission-council c4bf7894, qubes-maintainer-review 23ae10c4 2026-12-14T15:29:43Z
guide read: qubes-mgmt-salt (references/repos/qubes-mgmt-salt.md 1b95e771, families/management.md 385f02a2) 2026-12-14T15:29:43Z

Rules read before the first read of the repository: /srv/lanes/AGENTS.md, /root/.omo/agent/AGENTS.md, rules/BRIEF.md, PROOF-RULES.md, REVIEW-RULES.md, DUP-999-ROOTCAUSE/INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), JUDGE-QUEUE/README.md.

## PR 50 as read on 2026-12-14T15:26Z (anonymous API, fetched on the lab host)

- QubesOS/qubes-mgmt-salt#50 "Always create a new management DispVM [sec:mid]", open, not a draft, mergeable.
- Head 81774bc788505c8347a6a9b626f45010e80535fe (signed, verified), tree 4a8501ba774412dc372c539a1bbd3709ca349863, base main f3619c8a669cc76961f551fae64ed618b0d6e4bb, which is still origin/main.
- One commit, one file: qubessalt/__init__.py, 16 insertions, 12 deletions.
- Reviews: 0. Review comments: 0. Issue comments: 0. Timeline: our commit and our own cross-reference from QubesOS/qubes-issues#11412. No comment or review by another person.
- QubesOS/qubes-issues#11412 (ours, open): andrewdavidwong labelled it "C: core", "needs diagnosis", "pr submitted", "affects-4.3" and assigned it at 2026-12-14T14:59:30Z. No comment. No "security" label.
- QubesOS/qubes-issues#10243 (zaz, 2025-09-19, open, unassigned): only the EOL bot's comment; our PR is its only cross-reference.

skills loaded (again, after a session reload that dropped the context): qubes-code-quality 2fd6207f, qubes-description-quality 3e31c4ef, clear-human-communication 7c53c016, qubes-submission-council c4bf7894, qubes-maintainer-review 23ae10c4 2026-12-14T17:37:22Z
guide read (again): qubes-mgmt-salt (references/repos/qubes-mgmt-salt.md 1b95e771, families/management.md 385f02a2) 2026-12-14T17:37:22Z

## Resumed session, 2026-12-14T19:19Z (attempt 2)

The first run ended at 18:48Z on a provider connection error, right after council round 2 (clean) and after starting the end-to-end chain on the bare-metal host. Session model again anthropic/claude-fable-5-2.

skills loaded (after the restart, before any edit or text): qubes-code-quality 89ff5616, qubes-description-quality f066158b, clear-human-communication ce0062ea, qubes-submission-council c4bf7894, qubes-maintainer-review cac13d2e 2026-12-14T19:22:47Z
guide read (again): qubes-mgmt-salt (references/repos/qubes-mgmt-salt.md 1b95e771, families/management.md 385f02a2) 2026-12-14T19:22:47Z
Rules read again: rules/PROOF-RULES.md, rules/REVIEW-RULES.md, ref/DUP-INSTRUCTIONS.md (CG1-CG7, RV1-RV5, P1-P6), ref/JQ-README.md.
(The code-quality, description-quality, communication and maintainer-review skill files changed at 17:59Z-18:00Z, after the first load; the hashes above are the current ones.)

State found on resume (checked directly, 19:21Z): bare-metal host boot_id 2b9452b8: no process of this lane, stock qubes-mgmt-salt-admin-tools-4.2.4-1 installed with rpm -V clean, global management_dispvm at its default, 11 throwaway qubes e2e-rcms-* halted, no disp-mgmt-* or disp-backup-restore qube, no policy file left. Chain "base" stopped at the paranoid-mode restore (the host's fedora-44-xfce has no qubes-core-admin-client); chain "base2" stopped because rpm -ivh refused the whole transaction over one package that was already installed (qubes-repo-templates). The swap log has this lane's START line of 18:04:47Z and no END yet.

## Resume work, 19:22Z-19:50Z

- PR #50 read again at 19:29Z (anonymous API through another host, because this host's and the lab host's quota were used up): head 81774bc7, base main f3619c8a, no review, no review comment, no issue comment, pipeline success, signature check success. Issue #11412: no comment. Files in live2/.
- Round 2 (patch) was clean. Its points are answered in council round-2/RESPONSES.md (copy in PR-50/ctx/RESPONSES-round-2.md).
- Code change after round 2: `return_data = "NO RESULT"` no longer moves to the top of the function; it stays directly above `try:`. New commit 09f20de6, tree c4bdb40c, `1 file changed, 11 insertions(+), 12 deletions(-)`, two hunks (before: d0892f23, tree 1d0e50c2, same counts, three hunks). The line is the maintainer's from 0e35693 (2016), dead on main too; I left it in instead of deleting it because that is a cleanup of its own.
- Commit message rewritten from the round-2 points. style-check --kind commit-msg: 0 failures, 0 warnings.
- style-check --kind shape --base origin/main: 0 failures, 0 warnings; 23 changed non-test code lines; tree c4bdb40c.
- Lint (guide's command, pylint 4.2.0): 80 messages in the code on main and on the fix, identical by file, code and text; 5 more on each side are about the old .pylintrc itself.
- Packages rebuilt for the new tree (fix, revert); main's package is the one built at 16:36Z. build/out/verify-rpms.log ties each RPM's qubessalt/__init__.py to the git blob.
- Duplication counts (C3.7): `add_new_vm(`: 1 place on base, 1 on head. `del self.app.domains[`: 0 on base, 1 on head. `except qubesadmin.exc.` in the cleanup: 1 handler for two exceptions on base, 2 handlers for one each on head, because the two now need different handling.
- The LSP server for Python is not installed on this host; I did not install it and used py_compile and pylint.
- Bare-metal run: the restore failed twice in the first session for lab reasons (the host's fedora-44-xfce has no qubes-core-admin-client; then rpm -ivh refused the transaction over one installed package). Fixed with rpm -Uvh --replacepkgs in a clone of the template that is used only as the restore DispVM's template. First-session logs are kept in logs/attempt1/. Chain "base2" started 19:39:35Z.
- Test script changes after round 2: pillar value for the target and the restored qube's state and features before and after (arm.sh); second injection point at the first feature write (prestart.py, prestart.sh); three calls with a new Qubes() each for a running target (twice.py, twice.sh); state.sls test=True and state.show_top in dom0 (normal.sh).
- Council round 3 (patch, revised code and message) started 19:43:54Z.

## Live run, base chain (19:39Z onwards), observations so far

Host: bare-metal Qubes OS 4.3.2, boot_id 2b9452b8, qubes-core-dom0 4.3.53, qubes-core-admin-client 4.3.36, qubes-core-qrexec-dom0 4.3.15, salt 3007.15, KSM off (env.log).

- Restore: qvm-backup-restore --paranoid-mode created the AppVM disp-mgmt-e2e-rcms-work (restore-.log).
- Shipped 4.2.4-1 and main: qubesctl started the restored qube, the root file appeared in the target, the pillar value was in the restored qube (arm-stock.log, arm-main.log). With the restored qube already running, main used it and killed it at the end (running-main.log).
- Main, two targets sharing 21 characters at once: the second fails with "VM disp-mgmt-e2e-rcms-accounting-a already exists"; one after the other both work (parallel-main.log). Same as the tracker record t6-live__mgmt-salt-disp-mgmt-name-collision.
- Main, injected failure at the first feature write: a halted DispVM without auto_cleanup stays; the next run uses it and it still stays afterwards (prestart-main-configure.log). Injected failure when the rules are added: a halted DispVM with auto_cleanup stays; the next run uses it and it is removed after that run (prestart-main-policy.log).
- Main, template_for_dispvms False on the management DVM template: qubesd refuses to create the DispVM; nothing is left (startfail-main-unusable-template.log).
- The step "dies-at-boot" (kernelopts init=/bin/false on the management DVM template) did not stop the DispVM from booting, so it showed a normal run and is not evidence for anything. Replaced by "qrexec-timeout" (qrexec_timeout 3 on the management DVM template), which runs in the second main phase and in the fix phase.
- Main, DispVM killed while salt runs: qubesctl prints "ERROR (exception No such domain: 'disp-mgmt-e2e-rcms-personal')" (the #10243 pattern); nothing is left; the next run works (dies-main.log).
- Main, Ctrl-C while the DispVM is created: a halted DispVM without auto_cleanup stays; the next run uses it; it stays after that run too. Ctrl-C while the DispVM starts (0.3 s after qubesd logs the start): a running DispVM stays; the next run uses it and it is removed afterwards. qubesd 4.3.53 has no cancel of a start in progress (core-admin 9bb1f6d8 is on main only), so kill() answers "not started" while the start goes on.
- Main, Ctrl-C while salt runs: the worker cleaned up (DispVM removed, no policy file) but the qubesctl parent process did not exit. After 279 s it had two threads (one in a futex wait, one reading a pipe) and four defunct worker processes. I ended it with SIGKILL so the step could go on and the host's lock was released (interrupt-main-while-salt-runs.hang.txt). interrupt.sh now waits at most 90 s and then records the same data and ends the process itself. This is main's behaviour without the patch; it gets its own tracker note.
- Main, normal use (halted and running AppVM, state.highstate with top file and pillar, dom0 state.sls with and without test=True, state.show_top, two AppVMs at once, a 31-character DispVM name): all as expected (normal-main.log).

core-admin facts used: v4.3.53 kill() raises QubesVMNotStartedError when the qube is neither running nor paused and has no cancel_start; v4.3.53 DispVM.start() calls cleanup() on failure, which removes the DispVM only through the shutdown event; "Skip cleanup of named disposables" (3b2dcc1b) is in v4.3.55, not in the installed 4.3.53.

## 21:20Z-21:35Z: first live pass complete on tree c4bdb40c; one finding changed the code

First pass on tree c4bdb40c (commit 83c67aa1), all steps done by 21:18Z. Results are tabled in PR-50/TESTS-SO-FAR.md. Four arms: shipped 4.2.4-1 FAIL, main FAIL, c4bdb40c PASS, c4bdb40c reverted FAIL (FAIL = the restored qube got root in the target and the target's pillar).

Council round 3 (patch): clean, 3 critics, 0 blocking. Answers in round-3/RESPONSES.md. Commit message rewritten from its points (past tense for the old behaviour, one proposition per sentence).

Finding of the pass: with c4bdb40c on qubesd 4.3.53, Ctrl-C 0.3 s after the DispVM's start was logged left qubesctl running (ended with SIGKILL after 90 s); main exits 130 there. Probe (salt_call() called directly with qubesctl's handlers): QubesVMNotHaltedError from the deletion replaced the SystemExit, 8.0 s after the call. Cause: qubesd in 4.3 can't cancel a start (core-admin 9bb1f6d8 is on main only), kill() says "not started", the deletion waits for the start and then fails. PR-50/LIVE-FINDING.md has traces, cause and options.

Triage (C3.8): (b), fixed with a new branch, because the failure is the patch's own and was reproduced on the built package on real hardware. Change: the deletion ignores QubesVMNotHaltedError (4 added lines, nested try). Shortstat before: 11 insertions, 12 deletions (tree c4bdb40c). After: 15 insertions, 12 deletions (commit 9c7d05b0, tree 2875bb75). The PR head has 16 and 12. Duplication count unchanged except: `except qubesadmin.exc.` in the cleanup: 1 handler on base, 3 on head (not started, not halted inside it, no response), each for a different exception with different handling.

style-check on the new commit message: 0 failures, 0 warnings. style-check --kind shape: 0 failures, 0 warnings, 27 changed non-test code lines, tree 2875bb75.

Packages rebuilt for 2875bb75 (fix 5c8b6f76..., revert b93750e0...); main's package unchanged (eb6f5be0...). The earlier fix and revert packages are kept in build/out/tree-c4bdb40c/.

Two steps of the first pass were not valid and are repeated: the lack-of-memory step for the fix started with the halted DispVM that the same step had left on main, and the direct call on main used that leftover too. startfail.sh now removes a leftover at its end.

Package repositories checked at 21:27Z: r4.3 current has qubes-core-dom0 4.3.53 (what the host runs) and qubes-mgmt-salt-admin-tools 4.2.4-1; security-testing has neither; current-testing has qubes-core-dom0 4.3.54 and 4.3.55. So the host is current plus security-testing. 4.3.55 was not run.

Second pass ("final" chain, started 21:28:33Z) on tree 2875bb75: restore again (the removal step of the first pass removed the restored qube), shipped arm, main arm with the running and shared-prefix steps, direct call on main, all fix steps (with lack of memory and the direct call), revert arm, removal. First-pass logs are in logs/pass1/ on the host; the main steps that are not repeated stay in logs/.

Council round 4 (patch, the guard with the live evidence and four options) started 21:29Z.

Tracker notes written in notes/: 10243-start-error-replaced.md, qubesctl-does-not-exit-after-ctrl-c.md, stale-qubesctl-rules-after-sigkill.md (unconfirmed lead, no security impact demonstrated).

## Resumed session, 2026-12-15T11:14Z (attempt 6)

Session model anthropic/claude-opus-5-5 (PI_MODEL; the writer gate picked Opus 5.5 because Fable 5.2 access is constrained, family.note). Attempts 3 and 4 (03:07Z and 09:53Z) ended in provider errors without writing a file. Attempt 5 (Opus 5.5, 10:39Z-11:07Z) updated TESTS.md, DECISION.md, the proof README and make_pr_traces.py, and started council round 8 (shape), which ended after one critique when the session stopped.

skills loaded: qubes-code-quality 89ff5616, qubes-description-quality f4e23140, clear-human-communication ce0062ea, qubes-submission-council c4bf7894, qubes-maintainer-review cac13d2e 2026-12-15T11:17Z
guide read: qubes-mgmt-salt (references/repos/qubes-mgmt-salt.md 1b95e771, families/management.md 385f02a2) 2026-12-15T11:17Z

State found on resume (checked directly, 11:16Z): perf2bm boot_id 2b9452b8: no process and no qube of this lane, no qubesctl policy file, stock qubes-mgmt-salt-admin-tools-4.2.4-1 with rpm -V clean, management_dispvm at its default; SWAP.log has this lane's END line of 2026-12-14T23:03:07Z ("throwaway qubes e2e-rcms-* removed (0 left)"). The LOCK there is held by another lane (EXP-11352-F2-FABLE). No council process of this item was running. Nothing else of this lane runs on any host.

PR #50 read again at 11:19Z (anonymous API, live4/): open, head 81774bc7, base main f3619c8a (still the tip of main), no review, no review comment, no issue comment. QubesOS/qubes-issues#11412: no comment; andrewdavidwong's labels and assignment of 14 Dec 14:59Z are the last events.

Authorship checked in the transcripts (model of each assistant message): every edit of qubessalt/__init__.py was made by anthropic/claude-fable-5-2 (14 Dec 16:28Z, 19:30Z, 21:23Z); the commit message by Fable 5.2 up to 22:24Z and edited by anthropic/claude-opus-5-5 from 22:44Z to 22:59Z (commit 17909d5f, tree unchanged since 9c7d05b0). openai/gpt-6.3-astra answered 33 turns at 22:31Z-22:34Z with read-only checks and wrote nothing.

I read salt_call() in full on tree 2875bb75 and the sibling RestoreInDisposableVM cleanup; the decision stands (DECISION.md).

Checks on the final commit (11:25Z): style-check --kind commit-msg 0 failures, 0 warnings; --kind shape 0 failures, 0 warnings, 27 changed non-test code lines, tree 2875bb75. Shortstat before 16 insertions, 12 deletions (PR head); after 15 insertions, 12 deletions (final/SHORTSTAT.txt). The revision doesn't cherry-pick onto release4.3 or release4.2, but both are ancestors of main (version commits 1dbe078 and bfd270d), so no backport is needed. The traces and the proof folder contain no lab host, lane or qube-prefix name.

style-check WARN on the proof README (S6 long sentence, line 119): it is the Models used line, which is one sentence by its required form; left as is.

Council round 9 (shape, the rerun of round 8 on commit 17909d5f with the final message) started 11:21:32Z; its critics waited for a free slot (18 critics running, the limit for RESUBMIT items).

Bundle: PR-50/final/qubes-mgmt-salt-50-revision.bundle (one commit 17909d5f on f3619c8a, tree 2875bb75, author and committer faycalbaklouti noreply, unsigned, no Co-authored-by), verified by fetching it into a fresh clone of upstream.


Council round 9 (shape, commit 17909d5f, tree 2875bb75): clean at 11:37Z, three valid critiques, ship from openai/gpt-6.3-astra (76 s), ai-gateway/gemini/gemini-4-neon (298 s) and anthropic/claude-opus-5-5 (88 s), each on its own model. Non-blocking points answered in round-9/RESPONSES.md (the recovery sentence and the "here" comment stay, as in round 5). TREE.txt written. Round 8's folder has INTERRUPTED.md. Nothing changed after the round; shortstat before and after: 15 insertions, 12 deletions.
