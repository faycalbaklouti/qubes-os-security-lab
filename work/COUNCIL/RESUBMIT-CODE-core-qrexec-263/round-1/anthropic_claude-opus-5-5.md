BLOCKING:
- The plan keeps one test (prompt, `@default`). That leaves the commit message's second claim without a test, and that claim is the reason for the `[sec:mid]` tag. | The message and the posted security paragraph say this: a caller that names another RemoteVM behind the same relay gets its call sent there. The test that requests `@default` stays green for a fix that only handles `@default`, such as `request.target if request.target in request.system_info["domains"] else target_info["name"]`, and that fix brings the cross-RemoteVM case back. qubes-code-quality C4.5 says: "Each behaviour the commit message claims has a test that goes red when that behaviour breaks." Marek's own fix to ask-target handling adds tests for each case its message names: https://github.com/QubesOS/qubes-core-qrexec/commit/bea8916b7b0281488a6103a16c7382d44e6d10d1 (`test_054` and `test_055` for `@dispvm`, `test_070` to `test_073` for dom0). Section 7 of the repo guide records "Tests for each new case" (https://github.com/QubesOS/qubes-core-qrexec/pull/182). | Keep the posted `test_135_execute_remotevm_redirected` and `test_136_execute_remotevm_chosen_in_ask` unchanged, and delete only `test_137_execute_remotevm_by_uuid`. That is about 54 test lines, fewer than the posted 77, and in the posted order both test comments stay correct.

NON-BLOCKING:
- Part of the plan's case for B over A doesn't hold. | Drop "looks the resolved target up twice": `uuid_to_name()` returns a target given by name unchanged (utils.py:143-148). Also drop the qubes-core-admin#999 quote, which is about production code going over the rules three times, not about one dict read or test size. Say that parser.py already calls `uuid_to_name()` at lines 395, 660 and 1897. B still wins on the points that hold:
  - it changes 1 line and adds no new local;
  - it gives the same output for targets given by name and by `uuid:`;
  - the line is 80 columns (checked);
  - `SystemInfoEntry.name: str` is set by `get_system_info()` (utils.py:171) and by the test fixture's `patch_system_info()`.

  For test size, cite bea8916 instead of 3cccbede, which only adds an `assertRaises` check on an error path.
- The commit message drops the reason for reading the name, and the posted sentence has S11 and T6 problems. | Once test_137 is gone, nothing says why the line doesn't use `self.target`, as the `target=` lines do. That edit passes every test and breaks `allow target=uuid:...` (test_087 keeps the `uuid:` string, and the relay runs `qubesdb-read "/remote/$target"`, doc/qrexec-remotevm.rst:150). Maintainers ask for the reason in the commit message (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/329). Replace "Use the resolved target, by name, since the relay looks it up by name." (S11, T6) with "Use the resolved target's name, which the relay looks up in QubesDB."
- S6, if the posted body is reused: "The relay then got "@default" and the call failed, or it got another RemoteVM behind the same relay and the call went there instead of the qube the user or the policy chose." | Replace with: "If the caller asked for "@default", the relay got "@default" and the call failed. If it named another RemoteVM behind the same relay, the call went there instead of to the qube the user or the policy chose."
- S3 and W7: "The <target> part was taken from the request" and "the two differ". | Replace with "`AllowResolution.execute()` took <target> from the request" and "the requested and the resolved target differ".
- The end-to-end scope is wrong: "RPMs of 4.3.15 plus the same one-line change". The release4.3 code is different, so this tests an equivalent edit, not the PR tree, and the commit doesn't cherry-pick cleanly. The line is https://github.com/QubesOS/qubes-core-qrexec/blob/205db68abd6d89dff1bc03bce8ce0c88749b7248/qrexec/policy/parser.py#L852: `f"service=..."` inside the list. | First try main's own 4.4.2 RPMs with the fix on the 4.3.2 dom0. If they don't install, write "the equivalent change on 4.3.15" in the plan and in the PR (T7). Also add the D2.1 clause: 4.3 is affected (#10914 has `affects-4.3`), and the backport needs a one-line adapted change.
- The must-keep-working list misses one behaviour that A and B both change. | A call that names a RemoteVM by `uuid:` now reaches the relay by name instead of as `uuid:...`. Record its before and after result so it doesn't end up in an "unchanged" sentence. No new claim or test is needed. The maintainers' openQA test `TC_10_RemoteVM.test_000_full_connect` (qubes-core-admin `qubes/tests/integ/misc.py`) calls by name and isn't affected.
- The body rewrite has to go out with the same force-push. | The body is:
  - the commit message;
  - one verification sentence;
  - the `Security grounds:` paragraph (D4.1);
  - one fold per run, with role names only (no `a20-*`, no `1.0adv20fix`).

  Keep the visible text within qrexec's p90 (90 words) plus the grounds paragraph (FAMILY F2 and F4). Take `Models used:` from the lane records; the revised patch is by Fable 5.2. Edit the body in place and post no comment about the push (D2.9).

CHOICE: B, keeping the posted test_135 (redirect) and test_136 (prompt with `@default`) and dropping test_137.
- **B over A:** they give the same output for every target this branch can see. No linked maintainer comment decides between them, so the one-line diff without a new local wins.
- **C:** out. After `allow target=uuid:` it sends `uuid:...` to the relay, which breaks a setup that works today.
- **Two tests over one:** only the redirect test fails for a fix that handles only `@default`, so it is the test that guards the `[sec]` claim. Marek also tests each case his commit message names (bea8916).
- **UUID test:** goes. #10914 doesn't report that case, and C8 warns against a test for each sentence.
- **Force-push now vs keeping 77 test lines:** these maintainers amend and force-push (https://github.com/QubesOS/qubes-linux-utils/pull/152), so replace the single commit before anyone reviews it. A review that arrives first wins over this plan.

VERDICT: blocks submission
