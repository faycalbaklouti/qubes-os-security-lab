# QubesOS/qubes-core-qrexec#263: decision

Decision: **rewrite** (shrink). The fix stays in the same function; the diff goes from 79 insertions and 1 deletion to 44 insertions and 1 deletion (`SHORTSTAT.txt`).

Decided on 14 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec, running on `anthropic/claude-fable-5-2`, after reading the PR, its thread and the code around it.

## State of the PR when read (14 Dec 2026, 13:51 UTC)

- Open, not a draft, title `policy: pass the resolved target to the RemoteVM transport [sec:mid]`.
- One commit, `b545286fe3f64a9dad974052978e140a6c5be442`, tree `750bede58f66cdd538d2f75e1253fad1f9c75e03`, on `main` `af105736920a03d5ad1baa4c0406c67578404d20`. `main` has not moved.
- No review and no comment by a person. The only comment is the codecov bot's. marmarek assigned the PR to himself at 04:22 UTC, seven minutes after it was opened.
- CI: GitLab pipeline success, codecov patch and project success, code signing success, maintainer tag pending (normal).
- It fixes QubesOS/qubes-issues#10914, which marmarek filed in June 2026 (`P: default`, `needs diagnosis`, `affects-4.3`).
- No other PR in the repository touches this code. Searches for `RemoteVM` and `transport_rpc` in PRs return only #263 and two merged PRs (#182, #204). No duplicate.
- Raw copies of everything read: `live/` and `live2/` in this folder.

## The three-line note (code skill C1.2), with the owner line (CG1)

1. Module and trust domain: the policy engine in dom0, `qrexec/policy/parser.py`. The caller's requested target is input from a less trusted qube; the resolved target is dom0's decision.
2. Existing helper: the RemoteVM branch already holds `target_info`, the system-info entry of the resolved target. Every entry carries `name` (`qrexec/utils.py:171`, `SystemInfoEntry`), and `parser.py:1874` reads `info[source]["name"]` the same way.
3. Sibling handling: the other branches of the same function (dom0, `@dispvm`, default) all write the resolved target into `target=` and keep `requested_target=` as the caller's value. Only the RemoteVM branch reads `request.target` for something that is executed.

Owner: `AllowResolution.execute()` builds the policy answer, and its RemoteVM branch is the only place that builds `TRANSPORT_RPC+<target>+<service>`. `AllowResolution.target` holds the resolved target. Places this patch changes: that one line. `NotifyAllowedResolution` and `LogAllowedResolution` in the tools delegate to `AllowResolution.execute()`, `JustEvaluateAllowResolution` returns only `result=allow`, and `qrexec-daemon` passes `service=` through, so no second place does this job.

## What the posted code does, and what I would write

Posted (`qrexec/policy/parser.py`, +2 -1):

    target_name = uuid_to_name(request.system_info["domains"], target)
    service = f"{transport_rpc}+{target_name}+{request.service}"

It is correct, sits in the owner and adds no second place. Two things are larger than the problem needs.

1. The code adds a local and a helper call for a value the branch already holds. `target_info = request.system_info["domains"][target]` is set a few lines above; for a `uuid:` target `uuid_to_name()` reads `info[target]["name"]` from that same entry, and for a name it returns the name. Reading `target_info['name']` in the existing line changes one line (+1 -1), needs no new local, and gives the same string in both cases. The line is exactly 80 columns, so black and pylint accept it.

   Passing `target` itself would be as short but wrong for one supported case: `allow target=uuid:...` leaves `AllowResolution.target` as a `uuid:` string (`test_087_eval_override_target_uuid`), and the relay looks the RemoteVM up by name in QubesDB (`doc/qrexec-remotevm.rst`).

2. The tests are three near-copies, 77 lines for one changed line. Each repeats the same seven-line expected answer; they differ in how the request and the resolved target come to differ (redirect, prompt, UUID). Two tests cover the same ground: the case the issue reports (the caller asks for `@default`, the user picks the RemoteVM in the prompt), and a redirect by UUID for a caller that names another RemoteVM. The second one also fails if the line used `target` instead of the name.

   My first plan kept only the prompt test. The council's plan round blocked that (all three critics): the redirect case is the ground for the `[sec:mid]` tag and had no test, and nothing separated `target_info['name']` from `target`. The precedent they cite, `bea8916` (Marek, a test for each case the message names), is better evidence than the one I had used (`3cccbed`). The record is in `COUNCIL/RESUBMIT-CODE-core-qrexec-263/round-1/`.

The commit message is written again as well: what fails first, then the cause, then the change and why it reads the name.

## Why a revision now is acceptable

- Nobody has reviewed the PR, so no review is thrown away and no request has to be answered first. The queue item carries `not_before` empty; the judge re-reads the thread before pushing, and a review that arrives first wins over this plan.
- The PR has one commit, so the revision replaces it (one force-push), as the code skill C5.2 allows.
- The revision is smaller than the posted head (RV3). `git diff --shortstat` before: `2 files changed, 79 insertions(+), 1 deletion(-)`. After: `2 files changed, 44 insertions(+), 1 deletion(-)` (`SHORTSTAT.txt`).
- The description has to be written again in any case: it has 494 visible words, and its folded traces carry lab qube names (`a20-*`) and a package release tag with an internal ID (`1.0adv20fix`). New traces from this lane's rerun use role names and a neutral release tag.

## What I leave alone

- The kind and priority tag `[sec:mid]`: the judge set it on 14 Dec with the four grounds, and nothing I read changes them. FACTS.md restates the grounds.
- `requested_target=`: it stays the caller's value, as in the other branches. `qrexec-daemon` uses it only for dom0 targets (`daemon/qrexec-daemon.c:1208`, `1235-1250`).
- The typo `RemoveVM` in a nearby log message, and the fact that a RemoteVM named by UUID was passed to the relay as `uuid:...`: not part of #10914. The second one goes away with this change because the name now comes from the entry; I make no separate claim or test for it.

## Records

- Earlier lane: `ADV20-REMOTEVM` (its SUMMARY says every turn ran on `anthropic/claude-fable-5-2`; its transcript is not on this host, so I could not check that).
- Earlier judge record: `JUDGE-QUEUE/done/ADV20-REMOTEVM-10914-pr.md`.
- Pending body edit by another lane: `JUDGE-QUEUE/items/TIGHTEN-POSTS-20261214-r11-QubesOS-qubes-core-qrexec-263.json`. It shortens the posted body and keeps the old folds. The orchestrator held it at 16:01 UTC (`JUDGE-QUEUE/held/`, "Never apply this draft"); this lane's queue item says so too.
- Published proof of the posted head: tracker `proofs/QubesOS__qubes-core-qrexec__remotevm-transport-target/` at `7448a987`.
