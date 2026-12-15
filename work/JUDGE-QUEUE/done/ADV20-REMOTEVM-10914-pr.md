# ADV20-REMOTEVM-10914-pr: done

Judge: JQ-ADV20-REMOTEVM (independent; wrote none of the planned texts). Claimed 2026-12-14 04:00 UTC, posted 04:15 UTC.

## Posted

- PR: https://github.com/QubesOS/qubes-core-qrexec/pull/263 (base `main` af105736920a03d5ad1baa4c0406c67578404d20, head `faycalbaklouti:fix/remotevm-transport-target`), ready for review, not a draft.
- Title: `policy: pass the resolved target to the RemoteVM transport [sec:mid]`
- Signed commit: `b545286fe3f64a9dad974052978e140a6c5be442`. It is the lane's `96ed05148b42` amended with `-S` (message and author kept). Its tree is `750bede58f66cdd538d2f75e1253fad1f9c75e03`, the tested tree, and its parent is `af105736920a`. Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`.
- Checks right after posting: GitHub commit verification `verified: true, reason: valid`; `policy/qubesos/code-signing` success ("Signed with C639016166787AC6"); `policy/qubesos/maintainer-tag` pending (normal); GitLab CI and Read the Docs pending; `mergeable: MERGEABLE`; `closes: [10914]`.
- Logged in ACTIONS.md (2026-12-14 04:15 UTC).

## Priority call: [sec:mid] (lane proposed [sec:low])

Kind `sec`: the claim bar is met. A compromised qube that may reach a RemoteVM through an `ask` rule or an `allow target=` redirect gets its call delivered to another RemoteVM behind the same relay. The dom0 prompt choice or `target=` does not decide where the call goes. The lane showed this end to end with shipped RPMs (three arms, plus a second system and a two-system run). I reproduced it on a different lab (below). Limits stated in the body: only RemoteVM setups, and the receiving system's policy still has to accept the caller.

Priority `mid`: the PR fixes QubesOS/qubes-issues#10914, which marmarek filed and labelled `P: default` himself, and `mid` maps to `P: default` (tracker docs/title-suffix.md). Tagging it `:low` would rank the PR below the maintainer's own priority for the issue it fixes, and the lane's own fallback without the security claim was already `[bug:mid]`. Not `high`: RemoteVM is opt-in, the security case needs a relay serving several RemoteVMs, and the other system's policy still applies.

## Gates

1. Issue: QubesOS/qubes-issues#10914 is open, filed by marmarek 2026-06-09, labels `C: core`, `P: default`, `needs diagnosis`, `affects-4.3`. It has no assignee and no comments. Its timeline has one cross-reference, from an unrelated securedrop-workstation issue, and no PR. No other QubesOS PR mentions it, and only our lane ADV20-REMOTEVM claims it in ISSUE-FIX-CLAIMS.txt. Re-checked right before posting: unchanged.
2. Maintainer view: the change sits in the only place that builds the transport argument (`AllowResolution.execute()`, RemoteVM branch). It reuses `uuid_to_name`, which is already imported and used in parser.py. `requested_target=` stays the caller's value as in every other branch; qrexec-daemon uses it only for dom0 targets. The three tests follow test_134's style. Upstream `main` is still af105736. `git merge-tree` shows the fix merges cleanly with open PRs #246, #250, #254 and #213; #133 and #169 already conflict with `main` on their own. Pacing: we have five open PRs in the repo (#256, #257, #259, #261, #262). None has a maintainer review or comment to answer (only codecov; #257 is labelled `Low priority`). As a verified security fix this PR is exempt from the spacing holds (13 Dec rule). Our last new PR there was #262 on 2026-12-11 20:36 UTC, more than 24 h before.
3. Proof: the lane's three arms used RPMs in dom0 (official FAIL, fixed PASS, official again FAIL, `rpm -V` clean), plus a rerun on a second system, a stock-rebuild control, a 13-item must-keep-working list and unit tests (404 passed on main, 407 with the fix). Independent checks by this judge: (a) unit tests in a fresh upstream clone on aws, three arms: the three new tests pass with the fix, exactly those three fail with only parser.py reverted, and they pass again (`logs/judge-unit.txt`); (b) a live three-arm rerun of the lane's rerun kit on a different nested Qubes OS 4.3.2 lab (lab2 on e2e1, boot_id c9003412-a75d-4e74-b4a9-3f31cef0422d, official qubes-core-qrexec-4.3.15-1.fc41): official RESULT FAIL; with the fix applied to the installed parser.py RESULT PASS; restored RESULT FAIL (`logs/lab2-three-arm-rerun.txt`). The fixed parser.py hash e4cdd42f is the same as in the lane's fixed RPM. The swap was done under /root/e2e/LOCK and logged in SWAP.log, and `rpm -V` was identical before and after (only the lab's pre-existing mtime flag on /etc/qubes-rpc/policy.RegisterArgument). KSM is on at the e2e1 host; nothing here depends on timing. The screenshot was checked by eye: it shows the whole dom0 screen, with the real prompt and `a20-drop-remote` typed.
4. Maintainer answer: matrix-inbox.jsonl, read at 04:0x and again at 04:14 UTC (17 lines, newest 2026-12-14 04:13:49 UTC), has no message from an `:invisiblethingslab.com` sender after 2026-12-13 00:25 UTC. The last ITL messages are ben's from 12 Dec.

## Body changes against planned/pr-body.md

- A bare `#10914` became `QubesOS/qubes-issues#10914` (bare, it would link to a qubes-core-qrexec PR).
- Security paragraph: "can name another one and get it" became "can name another RemoteVM behind the same relay, and the call goes there instead of where the user or the policy sent it".
- Added "nested under KVM" to the Tested sentence, and "(both nested on one host, connected over SSH)" to the two-system sentence, so nobody assumes real hardware or separate machines.
- Added the reason `requested_target=` is unchanged ("as in the other branches").
- Backport: no release4.3 PR. The body links the 4.3 version of the patch and offers to open it on request; the main commit doesn't cherry-pick cleanly, and maintainers usually backport themselves.
- Dropped the fold "Official packages installed again". It repeated the before run almost verbatim; the visible table keeps the third row and the proof link has its full log. Four folds remain: before, after, regression checks, unit tests and lint.
- Final body: 21,415 characters, 16 visible lines above the first fold. Saved as `JQ-ADV20-REMOTEVM/posted/pr-body.md`.

## Follow-ups (not done here)

- If a maintainer reviews #263, wait at least a day before pushing a revision (rule 7e) and redo the maintainer-view review first.
- Open a release4.3 PR only if a maintainer asks.
- The lane's other open items (advisory 20 page edits, H02-03 warning for qubes-issues#11017, part B) are outside this item.
