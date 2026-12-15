# Plan: revise QubesOS/qubes-core-qrexec#263 (fix for qubes-issues#10914)

Author of this plan and of the code: anthropic/claude-fable-5-2. The PR is open with one commit, b545286 on main af10573. Nobody has reviewed it yet; marmarek is assigned.

## Problem

For a RemoteVM target, `AllowResolution.execute()` builds the transport service as `TRANSPORT_RPC+<target>+<service>` and takes `<target>` from `request.target` (what the caller asked for), not from the resolved target. After an `ask` prompt or an `allow target=` redirect the two differ, so the relay gets `@default` and the call fails (qubes-issues#10914, filed by marmarek), or it gets another RemoteVM behind the same relay and the call goes there.

Owner of the state: `AllowResolution.target` holds the resolved target, and the RemoteVM branch of `execute()` (qrexec/policy/parser.py:839-862) is the only place that builds the transport service. The tool subclasses call `super().execute()` and qrexec-daemon passes `service=` through. The branch already holds `target_info`, the system-info entry of the resolved target.

## Options

A. Keep the posted tree. Code (+2 -1): `target_name = uuid_to_name(request.system_info["domains"], target)`, then `{target_name}` in the f-string. Tests (+77): `test_135` (redirect), `test_136` (prompt, `@default`), `test_137` (RemoteVM given by UUID), each with the full seven-line expected answer.

B. One changed line, one test. Code (+1 -1):

    -            service = f"{transport_rpc}+{request.target}+{request.service}"
    +            service = f"{transport_rpc}+{target_info['name']}+{request.service}"

   Tests (about +29): keep the posted prompt test as `test_135_execute_remotevm_chosen_in_ask` in `TC_40_evaluate` (request for `@default`, `AskResolution.handle_user_response(True, "test-remotevm1")`, then `execute()`), the case #10914 reports. Drop the redirect and UUID tests. Commit message: the same subject, a body of two short paragraphs, `Fixes QubesOS/qubes-issues#10914`.

C. As B, but `{target}` instead of `{target_info['name']}`.

Sub-question for B: one test (prompt, `@default`) or two (also the `allow target=` redirect, +25 lines, same expected block with one line different)?

## Trade-offs

- A: nothing to push, CI is green. But it looks the resolved target up twice (`target_info` and again inside `uuid_to_name()`), and it carries 77 test lines for one behaviour, three near-copies through the same line. The UUID test covers a case the issue does not report.
- B: smallest diff that is right in every state `AllowResolution.target` can have. `target_info['name']` is a name whether the target was given by name or as `uuid:` (`get_system_info()` sets `name` on every entry, qrexec/utils.py:171; `SystemInfoEntry.name`). The line is exactly 80 columns. Cost: one force-push on an unreviewed single-commit PR, and the redirect and UUID cases are covered by the same line but not by their own unit test (the live rerun covers redirect, prompt and `@default`).
- C: as short as B, but `AllowResolution.target` stays a `uuid:` string after `allow target=uuid:...` (`test_087_eval_override_target_uuid`), and the relay looks the RemoteVM up by name in QubesDB (doc/qrexec-remotevm.rst, "Destination lookup"). So C can pass `uuid:...` to the relay and break a setup that works today (redirect by UUID to the RemoteVM the caller named).
- Two tests instead of one: each sentence of the commit message gets its own test, but the second test is a copy of the first with another request, and both fail and pass together.

## What the maintainers would prefer, with evidence

B, with one test.

- Size of a small parser fix and its test: 3cccbede7b33 ("policy: handle missing default DispVM template", merged in origin/pr/245) changes 6 code lines and adds one 6-line test.
- A test per new case or branch, not per sentence: repository guide section 3, "A fix adds a test that fails without it ... each new branch 'wants testing too'" (qubes-core-qrexec#182). This change adds no branch.
- Duplication is what marmarek objected to in our code: "This now iterates 3 times over the rules, and duplicates some of the code in `self.save()`" (qubes-core-admin#999, inline comment of 11 Dec 2026).
- Reading `name` from the entry in hand is the file's own idiom: `info[source]["name"]` (parser.py:1874), next to `relayvm_info['uuid']` and `target_info['uuid']` in this function.
- The issue's expected behaviour is exactly B's result: "Transport rpc called with `remotevm+qubes.Filecopy+` as the argument (where `remotevm` is the RemoteVM that user selected)" (qubes-issues#10914).

## Verification planned

`xvfb-run ./run-tests` in a Fedora 41 container on main and on the branch, the new test in three arms (main plus test, fix, fix reverted), black -l80 and pylint on `qrexec` as CI runs them. End to end on Qubes OS 4.3.2 with RPMs of 4.3.15 plus the same one-line change: official, patched, official again, for the prompt case, the redirect case and `@default`, plus the earlier must-keep-working list. `git diff --shortstat` before: 2 files changed, 79 insertions(+), 1 deletion(-).

## Questions for the critics

1. A, B or C?
2. For B: one test or two, and is the prompt case the right one to keep?
3. Anything in B a maintainer of this repository would still remove or word differently?

## Choice (after council round 1, 14 Dec 2026)

Option B with two tests. All three critics (GPT 6.3 Astra, Gemini 4 Neon, Opus 5.5) chose B for the code line and blocked on the single test.

- Code: `service = f"{transport_rpc}+{target_info['name']}+{request.service}"`, +1 -1.
- Tests, both in `TC_40_evaluate` through `parser.StringPolicy`: `test_135` evaluates `* * test-vm1 @anyvm ask` for a request to `@default`, answers the prompt with `test-remotevm1` and executes; `test_136` evaluates `allow target=uuid:<test-remotevm1>` for a request to `test2-remotevm2` and executes. No test comments.
- Commit body: what fails, the cause, the change and why the name; `Fixes QubesOS/qubes-issues#10914`.

Corrections to the reasoning above, from the critics: `uuid_to_name()` repeats the lookup only for a `uuid:` target; the qubes-core-admin#999 comment is about another kind of duplication and is not evidence here; the precedent for test size is bea8916b7b02 (a test for each case the message names), so "both fail and pass together" was no reason to drop the second test. Answers to every point: `round-1/RESPONSES.md` in the council record.
