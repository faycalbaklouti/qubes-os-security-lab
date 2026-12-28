# dom0 stays selectable in ask prompts despite a matching deny rule [sec:mid]

A compromised source qube can call a target under an ask rule despite a deny for dom0, and the prompt still offers dom0. A compromised GuiVM has control of the prompt reply and can answer dom0, so the call crosses into dom0. The real policy parser confirmed the bypass.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-qrexec` `origin/main` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`, tree `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Commit 1 (production fix) | `642ba6baae1c788c170a1347391b8234720d87c6`, tree `a7a3912a6add6c2cd3147787b041dc2fec634352` |
| Commit 2 (regression tests) | `309af745678385bea20cabf8b773cd01e1555292`, tree `55fdbd4e1a5ff938e717ef8f816548544f4e500c` |
| Affected release branch | `origin/release4.3` at `205db68abd6d89dff1bc03bce8ce0c88749b7248` (Qubes OS 4.3.2) |

Issue: [QubesOS/qubes-issues#11496](https://github.com/QubesOS/qubes-issues/issues/11496)

PR: [QubesOS/qubes-core-qrexec#274](https://github.com/QubesOS/qubes-core-qrexec/pull/274)

## What breaks

On main, the admin token expands to `@adminvm` while every other dom0 token expands to `dom0`:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L493-L499

```python
class AdminVM(Source, Target, Redirect, IntendedTarget):
    # no Source, for calls originating from AdminVM policy is not evaluated
    # pylint: disable=missing-docstring,unused-argument
    EXACT = "@adminvm"

    def expand(self, *, system_info: FullSystemInfo) -> Iterable["AdminVM"]:
        yield self
```

The method that collects ask targets expands rule targets and applies deny subtraction inside its reversed rule loop. It rewrites the admin token to dom0 only after the loop:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L1923-L1943

```python
                        expansion.add(uuid_to_name(info, potential_target))
                    except KeyError:
                        continue
                if isinstance(rule.action, Action.deny.value):
                    targets.difference_update(expansion)
                else:
                    targets.update(expansion)

        # expand default DispVM
        if "@dispvm" in targets:
            targets.remove("@dispvm")
            dispvm = DispVM("@dispvm").get_dispvm_template(
                source, system_info=request.system_info
            )
            if dispvm is not None:
                targets.add(dispvm)

        # expand other keywords
        if "@adminvm" in targets:
            targets.remove("@adminvm")
            targets.add("dom0")
```

So the two spellings never match during subtraction. A deny for `@adminvm` removes `@adminvm` while a dom0 entry from a wildcard or a redirect survives. A deny for dom0 under its name, UUID or type spelling removes that spelling while an admin token from a lower ask rule survives and becomes dom0 afterwards. The compat-4.0 parser synthesizes an implicit deny on the admin token, which fails the same way.

The ask response handler accepts any target in the prompt list without checking deny rules again:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L959-L960

```python
        if target not in self.targets_for_ask:
            raise AccessDenied("target {} is not a valid choice".format(target))
```

The same code is on the 4.3 release branch at `205db68abd6d`. The bypass reproduces on main, on that release branch, on main with [QubesOS/qubes-core-qrexec#250](https://github.com/QubesOS/qubes-core-qrexec/pull/250) applied, and with [QubesOS/qubes-core-qrexec#272](https://github.com/QubesOS/qubes-core-qrexec/pull/272) applied.

## Fix

Commit 1 normalizes dom0 aliases during rule expansion in the ask target collector, before deny subtraction. It also deletes the post-loop rewrite:

```python
target_name = uuid_to_name(info, potential_target)
if is_dom0(target_name):
    target_name = "dom0"
expansion.add(target_name)
```

The admin token expansion keeps yielding `@adminvm`, preserving the contract of the existing expand test.

Commit 2 adds two tests in `qrexec/tests/policy/parser.py`. One covers the deny and ask rule combinations:

- a deny on the admin token above a wildcard ask rule
- a deny on the admin token above anyvm ask plus an allow redirecting to dom0
- a deny on dom0 above an admin token ask and an anyvm ask
- a deny on the dom0 UUID above an admin token ask and an anyvm ask
- a deny on the AdminVM type above an admin token ask and an anyvm ask
- a positive control where an admin token ask still offers and allows dom0

The other test covers the compat-4.0 implicit deny with a user ask rule. Each of the five deny subcases in the first test checks that dom0 is absent from the prompt list and that an allow reply choosing dom0 raises `AccessDenied`. The compat-4.0 test checks that `dom0` is absent from `collect_targets_for_ask()`.

## What was verified

- Base with only the test commit applied: the five subcases of the first test and the compat-4.0 test fail, for 6 failures in total. The other 108 tests in the parser suite pass.
- At HEAD: both tests pass and the parser suite gives 110 passed.
- Reverting Commit 1 on HEAD makes the 6 failures return.
- Non-socket suites: the four modules that need missing dependencies and the socket directory are excluded. Base with the test commit gives 2 failed and 174 passed, and HEAD gives 176 passed and 6 skipped.
- `black -l80 --check qrexec` leaves 43 files unchanged.
- `pylint qrexec/policy/parser.py` rates 10.00/10.
- `mypy` reports the same 13 pre-existing errors on base and HEAD.
- Applying both patches onto a fresh clone at the base commit with `git am` reproduces both commit trees listed in Setup.
- An independent cross-family review replayed both patches with matching trees. It re-ran the base-with-tests, HEAD, and reverted-fix test checks, and confirmed the fix and tests pass.
- A live run on Qubes OS 4.3.2 dom0 with `qubes-core-qrexec-4.3.15-1.fc41.x86_64` showed `dom0` in the ask target list on the stock package and stripped from it once Commit 1's hunk was applied. See [Live Qubes OS 4.3.2 verification](#live-qubes-os-432-verification) for the exact scope and trace.
- Upstream GitLab CI passed.

## Observed output

```text
$ cd /tmp/qubes-core-qrexec-base-with-tests && PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -o 'python_files=*.py' qrexec/tests/policy/parser.py -k 'test_021_collect_targets_for_ask_adminvm_deny or test_022_compat40_adminvm_deny' 2>&1 | grep -E '^(E |FAILED|___|[0-9]+ (failed|passed))'
__________ TC_20_Policy.test_021_collect_targets_for_ask_adminvm_deny __________
E               AssertionError: 'dom0' unexpectedly found in ['test-remotevm1', 'test-vm4', 'test-relayvm1', 'test-standalone', 'test-template', 'test-vm3', 'test-no-dvm', '@dispvm:test-vm4', 'dom0', 'test2-relayvm2', 'default-dvm', 'test2-vm1', 'test2-relayvm1', '@dispvm:default-dvm', 'test2-remotevm1', '@dispvm:test-vm3', 'test-invalid-dvm', 'test-vm2', 'test2-remotevm2']
_________________ TC_20_Policy.test_022_compat40_adminvm_deny __________________
E       AssertionError: 'dom0' unexpectedly found in {'dom0', 'test-vm2'}
FAILED qrexec/tests/policy/parser.py::TC_20_Policy::test_021_collect_targets_for_ask_adminvm_deny
FAILED qrexec/tests/policy/parser.py::TC_20_Policy::test_022_compat40_adminvm_deny
2 failed, 108 deselected in 0.13s

$ cd /tmp/qubes-core-qrexec-head && PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -o 'python_files=*.py' qrexec/tests/policy/parser.py -k 'test_021_collect_targets_for_ask_adminvm_deny or test_022_compat40_adminvm_deny' 2>&1 | tail -3
..                                                                       [100%]
2 passed, 108 deselected in 0.08s

$ cd /tmp/qubes-core-qrexec-head && PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -o 'python_files=*.py' qrexec/tests/policy/parser.py 2>&1 | tail -2
......................................                                   [100%]
110 passed in 0.16s

$ cd /tmp/qubes-core-qrexec-base-with-tests && SKIP_SOCKET_TESTS=1 PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -o 'python_files=*.py' qrexec/tests --ignore=qrexec/tests/gtkhelpers.py --ignore=qrexec/tests/rpcconfirmation.py --ignore=qrexec/tests/server.py --ignore=qrexec/tests/tools/qrexec_policy_daemon.py --ignore=qrexec/tests/socket 2>&1 | tail -3
FAILED qrexec/tests/policy/parser.py::TC_20_Policy::test_021_collect_targets_for_ask_adminvm_deny
FAILED qrexec/tests/policy/parser.py::TC_20_Policy::test_022_compat40_adminvm_deny
2 failed, 174 passed, 6 skipped, 16 warnings in 3.88s

$ cd /tmp/qubes-core-qrexec-head && SKIP_SOCKET_TESTS=1 PYTHONDONTWRITEBYTECODE=1 python3 -m pytest -q -o 'python_files=*.py' qrexec/tests --ignore=qrexec/tests/gtkhelpers.py --ignore=qrexec/tests/rpcconfirmation.py --ignore=qrexec/tests/server.py --ignore=qrexec/tests/tools/qrexec_policy_daemon.py --ignore=qrexec/tests/socket 2>&1 | tail -1
176 passed, 6 skipped, 16 warnings in 4.05s

$ cd /tmp/qubes-core-qrexec-head && black -l80 --check qrexec 2>&1 | tail -1
43 files would be left unchanged.
$ cd /tmp/qubes-core-qrexec-head && pylint qrexec/policy/parser.py 2>&1 | grep rated
Your code has been rated at 10.00/10 (previous run: 10.00/10, +0.00)
$ cd /tmp/qubes-core-qrexec-head && mypy qrexec/policy/parser.py qrexec/tests/policy/parser.py 2>&1 | tail -1
Found 13 errors in 2 files (checked 2 source files)
```

## Live Qubes OS 4.3.2 verification

A live run on Qubes OS 4.3.2 dom0 with `qubes-core-qrexec-4.3.15-1.fc41.x86_64` used the installed package. It loaded the real policy files, including the compat-4.0 directive, through `FilePolicy()` and live `qubesd` system info. On the stock package `dom0` was present in the ask target list for each deny and ask combination. The hunk from Commit 1 was then applied directly to the installed parser and the ask target resolution was checked again. The dom0 entry was gone from the prompt list. The two cases where dom0 was the only target raised `AccessDenied`. The allowed dom0 control and the `qubes.NotifyUpdates` call still resolved to a dom0 target. The temporary policy was removed and the pristine parser was restored, SHA-256 `15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e`.

This run applied the hunk directly to the installed file and checked the ask target resolution directly. It did not rebuild the RPM, boot `origin/main` live, or exercise a prompt in a running GuiVM.

```text
=== BEFORE (stock qubes-core-qrexec-4.3.15-1.fc41) ===
  adminvm_deny_vs_star_ask: type=AskResolution dom0_in_targets=True n_targets=20
  adminvm_deny_vs_target_dom0: type=AskResolution dom0_in_targets=True n_targets=1
  dom0_deny_vs_adminvm_ask: type=AskResolution dom0_in_targets=True n_targets=1
  allowed_dom0_ctrl: type=AskResolution dom0_in_targets=True n_targets=1
  normal_notifyupdates: type=AllowResolution target=dom0
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
=== AFTER (Commit 1 hunk applied to live dom0 parser.py) ===
  adminvm_deny_vs_star_ask: type=AskResolution dom0_in_targets=False n_targets=19
  adminvm_deny_vs_target_dom0: AccessDenied (policy define 'ask' action at /etc/qubes/policy.d/09-live-ask-adminvm.policy:4 but no target is available to choose from)
  dom0_deny_vs_adminvm_ask: AccessDenied (policy define 'ask' action at /etc/qubes/policy.d/09-live-ask-adminvm.policy:8 but no target is available to choose from)
  allowed_dom0_ctrl: type=AskResolution dom0_in_targets=True n_targets=1
  normal_notifyupdates: type=AllowResolution target=dom0
RESTORED_PRISTINE_SHA: 15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e
```

<details><summary>Files</summary>

- `0001-policy-normalize-dom0-targets-before-ask-rule-subtra.patch`: Commit 1, the production fix.
- `0002-tests-cover-dom0-alias-deny-rules-in-ask-prompts.patch`: Commit 2, the regression tests.
- `live-qubes-4.3.2.log`: live Qubes OS 4.3.2 dom0 before/after trace.
- `review-r2-gemini-neon.md`: independent cross-family code review.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon and Gemini 4 Neon |
| Adversarial QSB triage and verification | Gemini 4 Neon |
| Fix and test code | Claude Sonnet 5.6 |
| Independent code review (Round 1 and Round 2) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Carbon and Gemini 4 Neon found, triaged, verified and reviewed it, Claude Sonnet 5.6 wrote the code, tests and this text, and no step was checked by hand.
