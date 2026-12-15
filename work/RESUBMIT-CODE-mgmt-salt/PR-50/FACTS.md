# Facts for the text of QubesOS/qubes-mgmt-salt#50 (revision of 14 Dec 2026)

For the prose step. Written by Claude Opus 5.5 on 15 Dec 2026 from the final diff (commit `17909d5f`, tree `2875bb75`), the proof folder and its logs, and the lane records. The code and the commit message were written in this lane on 14 Dec (code by Claude Fable 5.2; message by Claude Fable 5.2, edited by Claude Opus 5.5). The thread was read again at 11:19 UTC on 15 Dec: no review, no review comment, no issue comment, head still `81774bc7`. The shape review on that commit said `ship` (council round 9, 15 Dec 11:37 UTC, three critics). Nothing here is taken from the body now on the PR, which describes the earlier commit (random name suffix, #10243 handling) and no longer applies.

Each line is one fact with a suggested place: V visible, F fold, P proof folder only, X drop. The letter in brackets is the reason a visible fact has: S symptom, C cause, W why this fix, T verification, L limit, R reference. Every number is in the file named with it.

`https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md` stands for the proof folder once the judge has published it: `proofs/QubesOS__qubes-mgmt-salt__50/README.md` in the tracker, as a commit permalink. In this lane it is `proof-for-publish/QubesOS__qubes-mgmt-salt__50/`. The earlier record of the first commit stays at `proofs/QubesOS__qubes-mgmt-salt__unique-disp-mgmt-qube/` and is not linked from the new text.

## The change as it is now

- One commit, `17909d5f6ab3ba0e35cbdd516836e245521a3a1c`, tree `2875bb75a1282568a1adaedbe63baedab71cf04f`, parent `f3619c8a669cc76961f551fae64ed618b0d6e4bb` (`main`, unchanged at 11:19 UTC on 15 Dec). It replaces the PR's only commit, `81774bc788505c8347a6a9b626f45010e80535fe`.
- Diff against `main`: 1 file, 15 insertions, 12 deletions. The PR head has 1 file, 16 insertions, 12 deletions.
- `qubessalt/__init__.py`, `ManageVM.salt_call()`, two hunks:
  1. The lookup of an existing `disp-mgmt-<target>` goes. `add_new_vm('DispVM', ...)` runs on every call, outside `try:`, with the same name as before. The four property writes move inside `try:`. `start()` loses its `is_running()` check, which is dead once nothing is reused.
  2. Cleanup: `QubesVMNotStartedError` from `kill()` now removes the DispVM by name. Inside that removal, `QubesVMNotHaltedError` is ignored. `QubesDaemonNoResponseError` from `kill()` is still ignored.
- Commit subject: "Always create a new management DispVM" (37 characters; the repository's median is 37). The PR title stays "Always create a new management DispVM [sec:mid]".
- Commit message: `PR-50/commit-msg.txt` (identical to `git log -1 --format=%B 17909d5f`). Its first sentence names no file or function. It uses the past tense for the old behaviour; the PR text describes `main` in the present tense.
- Kind and priority stay `sec:mid`, the same tag as QubesOS/qubes-issues#11412. No maintainer set a `security` label; andrewdavidwong labelled the issue `C: core`, `needs diagnosis`, `pr submitted`, `affects-4.3` and assigned it on 14 Dec 14:59 UTC, without a comment.

## Security grounds (D4.1), each slot from evidence

| Slot | Fact | Source |
|---|---|---|
| Attacker | Whoever prepared a backup that the user restores with `qvm-backup-restore --paranoid-mode`, the restore mode for backups the user doesn't trust. They control the names and the private volumes of the qubes in the backup. | `sibling/client-main-qvm-backup-restore.rst` (lane records); `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md`, "Result" |
| Boundary | They get a root shell in another existing qube, the target, which wasn't in the backup, and a copy of the target's rendered Salt pillar. qubesctl adds qrexec rules that let its management DispVM call `qubes.VMRootShell`, `qubes.VMShell` and `qubes.Filecopy` in the target as root, and it copies the pillar into that DispVM. | `qrexec_policy()` on `main`; `logs/arm-main.log` ("qrexec: qubes.VMRootShell+: disp-mgmt-work -> work: allowed to work") |
| Precondition | The backup holds a qube named `disp-mgmt-<target>` (the first 31 characters), the user restores it in paranoid mode, and later runs qubesctl for that target while the restored qube exists. Paranoid mode is opt-in. Nothing reserves the `disp-mgmt-` prefix, and the restore DispVM may create AppVMs (`85-admin-backup-restore.policy`). | `PR-50/ctx/85-admin-backup-restore.policy`; `logs/restore-.log` |
| Shown | Qubes OS 4.3.2 on real hardware. With the shipped qubes-mgmt-salt-admin-tools 4.2.4-1 and with `main` `f3619c8a`, qubesctl started the restored qube; it wrote a file as root in the target (`uid=0(root)`) and received the target's pillar (the test token in its `QubesIncoming`). With this change qubesctl refused ("VM disp-mgmt-work already exists", exit status 1): no root file, no pillar. With the change reverted, the same as `main`. | `logs/arm-stock.log`, `logs/arm-main.log`, `logs/arm-fix.log`, `logs/arm-revert.log` |

Limits of the claim:

- The restored qube's name has to be the management DispVM name of a qube the user runs qubesctl for. No claim is made about how an attacker would learn that name.
- The rules exist only while the qubesctl run for that target lasts. The pillar is whatever the user put there; the test used a token.

## Fact list

| # | Fact | Place | Source |
|---|---|---|---|
| 1 | A qube restored from an untrusted backup can get a root shell in another of the user's qubes, one that wasn't in the backup, the next time qubesctl runs for that qube. It also receives that qube's rendered pillar. | V [S] | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md`, "Result"; `logs/arm-main.log` |
| 2 | Who and when: users who restore a backup in paranoid mode and later run qubesctl for the target while the restored qube exists. | V [S] | security grounds above |
| 3 | Cause: `salt_call()` uses any existing qube named `disp-mgmt-<target>` as its management DispVM. It adds the qrexec rules for root in the target and copies the target's pillar into that qube, without checking what the qube is. | V [C] | `PR-50/ctx/qubessalt-init-main.py`, `salt_call()` |
| 4 | The change: qubesctl always creates a new management DispVM, with the same name as before. If the name is taken, qubesd refuses ("VM disp-mgmt-<target> already exists"), and qubesctl fails for that target before it adds a rule or copies the pillar. The existing qube stays as it is. | V [W] | diff; `logs/arm-fix.log`; `logs/running-fix.log` |
| 5 | The cleanup now also removes a DispVM that never started, because `auto_cleanup` removes a DispVM only when it shuts down. Without it, a failure before the start would block the next run on the taken name. On `main` such a DispVM stayed halted and the next run used it. | V [W], one sentence | `logs/prestart-fix-configure.log`, `logs/prestart-fix-policy.log`, `logs/startfail-fix-no-memory.log`; `logs/prestart-main-*.log`, `logs/startfail-main-no-memory.log` |
| 6 | qubesd in Qubes OS 4.3 can't cancel a start. After Ctrl-C early in the DispVM's start, `kill()` reports the DispVM as not started, and its removal fails once the start completes. So the removal ignores that error and leaves the DispVM running, as `main` does. Without the guard, that error replaced the `SystemExit` and qubesctl was still running 90 s after Ctrl-C (an earlier tree of this revision, ended with SIGKILL). With the guard, qubesctl exited with 130. | V [W], one or two sentences (round 7 asked that the text say why the guard matters on 4.3); numbers F or P | `PR-50/LIVE-FINDING.md`; `logs/interrupt-fix-while-the-DispVM-starts.log`; `logs/probe-fix.log` (`SystemExit: 130` 8.3 s after the call), `logs/probe-main.log` (1.0 s) |
| 7 | qubesd from core-admin main cancels a start in `kill()` (core-admin 9bb1f6d8, on main only), so there the guard's case should not arise. Read from the source, not run. | V [L], one clause; it is the untested item a reviewer would most likely assume | `PR-50/LIVE-FINDING.md`, "Why" |
| 8 | Behaviour change beyond the fix: a DispVM left behind by an earlier run that couldn't clean up (SIGKILL, or Ctrl-C while the DispVM is created or starts) now makes the next run for that target fail with "already exists" until the user removes it, with `qvm-kill` if it runs and `qvm-remove` if it's halted. `main` reused such a leftover. | V [L] (D2.3, a user-visible behaviour change) | `PR-50/TESTS.md`, "Failures and interruptions"; `logs/sigkill-fix.log`, `logs/interrupt-fix-*.log` |
| 9 | Why the same name and not a random one (the earlier commit on this PR): it keeps the name the Salt documentation tells users to look for (qubes-doc `salt.rst`, Debugging, step 3: "Open terminal in disp-mgmt-qube_NAME"), it fixes one problem per commit, and it is how qvm-backup-restore's own DispVM code handles the same object (`RestoreInDisposableVM` in qubes-core-admin-client: `add_new_vm('DispVM', ...)` with a constant name on every run; cleanup `kill()`, and on `QubesVMNotStartedError` `del self.app.domains[...]`). | V [W], one sentence, only if the text needs it; else X | `PR-50/PLAN.md`, "Which one the maintainers would prefer"; https://github.com/QubesOS/qubes-core-admin-client/blob/9bd168a0688eb48ff711a45994b393adcb1d9945/qubesadmin/backup/dispvm.py#L368-L376 |
| 10 | Verification: Qubes OS 4.3.2 on real hardware, packages built from `rpm_spec/qubes-mgmt-salt.spec.in` and installed in dom0. The restored-qube check failed with the shipped 4.2.4-1 and with `main`, passed with this change, and failed again with the change reverted. Normal use and nine failure or interruption cases ran with the change too. | V [T], one or two sentences, with `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md` | `PR-50/TESTS.md`; `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md` |
| 11 | The one example (D1.3): `main` against this change, verbatim (below). | V [T] | `logs/arm-main.log`, `logs/arm-fix.log` |
| 12 | The four-row result table (shipped, main, this change, reverted; started the restored qube / root file / pillar). | F or P (D1.3 allows a table of at most 3 rows visible) | `https://github.com/faycalbaklouti/qubes-os-security-lab/blob/5b975265dd8b6c08228866fd1c49bdb42ac7dc2e/proofs/QubesOS__qubes-mgmt-salt__50/README.md`, "Result" |
| 13 | Normal use with this change, each with exit status 0 and no DispVM or rule left: a halted AppVM target twice, a running one (stays running), `state.highstate` with a user top file and pillar, dom0-only `state.sls` with and without `test=True` and `state.show_top`, two AppVMs at once, a Fedora and a Debian template alone and together, three `salt_call()` calls with no delay for one running target, a template and an AppVM that map to one 31-character DispVM name, `state.highstate test=True` and `state.highstate` on four targets. | F (one sentence may stay V: "normal use worked the same as on `main`") | `PR-50/TESTS.md`, "Normal use"; `logs/normal-fix.log`, `logs/twice-fix.log`, `logs/pair-fix.log`, `logs/multi-fix.log`, `logs/templates-fix.log`, `logs/parallel-fix.log` |
| 14 | The failures and interruptions table, `main` against this change (9 rows). | F or P | `PR-50/TESTS.md`, "Failures and interruptions" |
| 15 | Environment: Xen 4.19.6, dom0 kernel 6.18.64, qubes-core-dom0 4.3.53 and qubes-core-admin-client 4.3.36 (the 4.3 `current` repository on 14 Dec; `security-testing` had nothing newer), salt 3007.15, KSM off. | P (D2.5: no versions beyond the release and the changed package unless the claim needs them) | `logs/env.log` |
| 16 | Lint: pylint 4.2.0 with the repository's `.pylintrc` gives the same 80 messages on `main` and on this change. CI only builds packages. | P | `build/pylint-main.txt`, `build/pylint-fix.txt` |
| 17 | Build: each RPM's `qubessalt/__init__.py` has the SHA-256 of the file in git for its tree (fix `ce8691cf...`, main and revert `85a17990...`). | P | `build/verify-rpms.log` |
| 18 | Not run: Qubes OS 4.2; qubes-core-dom0 4.3.54 and 4.3.55 (`current-testing`); Whonix qubes as targets; more than one run per interruption. | P (fact 7 is the one visible untested item) | `PR-50/TESTS.md`, "Not run" |
| 19 | Backport: `release4.3` and `release4.2` are ancestors of `main` (they point at the 4.2.4 and 4.2.3 version commits), so the fix reaches them with the next version. The commit doesn't cherry-pick onto them as is, because `d8a2787` (#48) is on `main` only, but no cherry-pick is needed. | X | `git merge-base --is-ancestor`, lane check of 15 Dec |
| 20 | QubesOS/qubes-issues#10243 ("No such domain" in place of the real start error): the earlier commit handled it; this one doesn't, and its output is the same as `main`'s. Not mentioned in the new text; no `Related to` line. | X | `notes/10243-start-error-replaced.md` |
| 21 | Two targets whose names share their first 21 characters can't be managed at the same time. Unchanged by this commit (same as `main`). | X | `logs/parallel-main.log`, `logs/parallel-fix.log`; tracker `proofs/t6-live__mgmt-salt-disp-mgmt-name-collision` |
| 22 | qubesctl from `main` sometimes doesn't exit after Ctrl-C while salt runs (a worker-pool race in `main`, also seen with this change; the new branch isn't reached there). | X (tracker note) | `notes/qubesctl-does-not-exit-after-ctrl-c.md` |
| 23 | After SIGKILL, qubesctl's rules stay in `/run/qubes/policy.d/30-qubesctl-salt.policy`, on `main` and with this change. | X (tracker note, unconfirmed lead) | `notes/stale-qubesctl-rules-after-sigkill.md` |
| 24 | How the bug was found, the history of this PR, the council rounds, lab and lane names. | X | D2.5 |
| 25 | Issue line in the PR text: `Fixes QubesOS/qubes-issues#11412`. | V [R] | commit message |

The one example (fact 11), verbatim from the logs. With `main`:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work:
  hi-from-restored-qube
$ qvm-run -p -u root work 'cat /tmp/root_proof'
uid=0(root) gid=0(root) groups=0(root) context=unconfined_u:unconfined_r:unconfined_t:s0-s0:c0.c1023
written as root over qubes.VMRootShell from disp-mgmt-work
```

With this change:

```
$ qubesctl --skip-dom0 --targets=work --show-output test.ping
work: ERROR (exception VM disp-mgmt-work already exists)
$ qvm-run -p -u root work 'cat /tmp/root_proof'
cat: /tmp/root_proof: No such file or directory
```

## Folds (D2.6)

`PR-50/traces.md` (52,444 bytes, built by `scripts/make_pr_traces.py` from the proof folder's logs) has five folds, each with a `<summary>`: before (shipped, `main`, `main` with the restored qube running); with this change (refused, running case, after removal); this change reverted; normal use; a start that fails for lack of memory and Ctrl-C during the start, with the direct call. With about 3 KB of visible text the body stays under GitHub's 65,536-character limit. The logs name test qubes by role (`work`, `vault`); they contain no lab host, lane or qube-prefix names (checked on 15 Dec). The folds go between the visible text and the trailer lines.

## Trailer lines

1. `Fixes QubesOS/qubes-issues#11412`
2. `Models used: finding by Gemini 4 Carbon, verification by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Neon, patch by Claude Fable 5.2 (commit message edited by Claude Opus 5.5), review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5, text by <the prose step's model>.`
3. `Written with AI assistance.`

Where each model comes from:

| Step | Models | Source |
|---|---|---|
| finding | Gemini 4 Carbon | RESUBMIT-ATTRIB `attribution.json`, item QubesOS/qubes-mgmt-salt#50 (lane EXP-U17) |
| verification | Claude Opus 5.5 and Gemini 4 Neon (the first proof, lanes EXP-U17-REV2, EXP-U17-rev, EXP-U17-ver); Claude Fable 5.2 (this revision's live runs on 14 Dec, started 19:39 and 21:28 UTC); Claude Opus 5.5 (reading the final pass and the lab cleanup, 22:43-23:03 UTC, as refusal fallback) | `attribution.json`; this lane's `attempt-2/out.jsonl` on aws2 |
| patch | Claude Fable 5.2 (every code edit: 14 Dec 16:28, 19:30 and 21:23 UTC; the commit message up to 22:24 UTC); Claude Opus 5.5 (commit-message edits 22:44-22:59 UTC, refusal fallback) | `attempt-1/out.jsonl`, `attempt-2/out.jsonl` on aws2 (model of each assistant message) |
| review | council rounds 1-9 (`COUNCIL/RESUBMIT-CODE-mgmt-salt-50/`): GPT 6.3 Astra, Gemini 4 Neon (Gemini 4 Carbon also answered in round 4), Claude Opus 5.5 (also in the Fable 5.2 slot of round 7). Round 9, the last, added no other model. | each round's `SUMMARY.md` |
| text | the prose step | |

GPT 6.3 Astra also answered 33 turns of this lane on 14 Dec (22:31-22:34 UTC, read-only checks, no file written); it is not a writer of anything here.
