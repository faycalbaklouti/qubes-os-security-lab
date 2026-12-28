# HVM stubdomain calls skip the qrexec deny rules that apply to their qube [sec:low]

A compromised stubdomain of an HVM qube can make qrexec calls that policy denies to the qube itself. Dom0 matches `@anyvm` and `*` rules against the stubdomain name, but never a rule that names the qube, its type or its tag. A live run on Qubes OS 4.3.2 showed a stubdomain call passing the stock `qubes.GetDate` deny for the `anon-vm` tag. The attacker must first compromise the stubdomain, and the HVM qube needs `stubdom-qrexec` enabled.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-qrexec` `origin/main` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770`, tree `91aeb9e1215c33073f19b513241135b1c946d93f` |
| Commit 1 (production fix) | `6e3ab46e6dc9fec65cc6b2d132d01ad14180746b`, tree `463e82f24a308ea8ea7ab33dadb3ecfa6ea57859` |
| Commit 2 (regression tests) | `c8c97de3b2f5adbf896f9200bf890a3e3052aaf3`, tree `d57f5561f23668c072a34e8bd5f851f435bfbc1c` |
| Live system | Qubes OS 4.3.2 with `qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64` and `xen-hvm-stubdom-linux-4.3.4-1.fc41.x86_64` |

Commit hashes change when the commits are signed, so the trees identify the tested content.

Issue: [QubesOS/qubes-issues#ISSUE_NUM](https://github.com/QubesOS/qubes-issues/issues/ISSUE_NUM)

PR: [QubesOS/qubes-core-qrexec#PR_NUM](https://github.com/QubesOS/qubes-core-qrexec/pull/PR_NUM)

## What breaks

When an HVM qube has `stubdom-qrexec`, dom0 runs a qrexec daemon for its device model stubdomain. The daemon forwards the stubdomain's calls to the policy daemon with the source name `<qube>-dm`. Qube names cannot end in `-dm`, so that name is not in the system info that the matchers read.

A rule that names the qube, or uses its `@type:` or `@tag:`, does not match that name. The `@anyvm` and `*` tokens do. `AnyVM.match()` only excludes dom0:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L523-L530

```python
    def match(
        self,
        other: str,
        *,
        system_info: FullSystemInfo,
        source: Optional[VMToken] = None,
    ) -> bool:
        return not is_dom0(other)
```

`WildcardVM.match()` returns `True` for every name:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/policy/parser.py#L474-L481

```python
    def match(
        self,
        other: str,
        *,
        system_info: FullSystemInfo,
        source: Optional[VMToken] = None,
    ) -> bool:
        return True
```

The stock policy denies `qubes.GetDate` to the `anon-vm` tag and then allows it to every other qube, so the stubdomain skips the deny and reaches the allow. Custom rules with a deny above an `@anyvm` or `*` allow are affected in the same way.

A denied call also breaks the notification. `handle_request()` looks up the GuiVM by the stubdomain name, which raises `KeyError`:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/tools/qrexec_policy_exec.py#L398-L399

```python
        if err.notify and not just_evaluate:
            guivm = system_info["domains"][source]["guivm"]
```

For an `allow` rule with `notify=yes`, a guard for the same lookup silently skips the notification:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/tools/qrexec_policy_exec.py#L126-L131

```python
        try:
            guivm = self.request.system_info["domains"][self.request.source][
                "guivm"
            ]
        except KeyError:
            guivm = None
```

The attacker needs a compromised stubdomain first, for example through an escape from the HVM guest into its device model. Only HVM qubes with `stubdom-qrexec` have this daemon. Whonix Workstation qubes carry the `anon-vm` tag but run as PVH by default, which has no stubdomain.

## What the fix does

The fix makes the `@anyvm` and `*` tokens skip stubdomain names. The rule that usb-proxy adds for a stubdomain names it exactly, so it keeps matching. A denied call now notifies the GuiVM of the qube behind the stubdomain, which the code finds by dropping the suffix.

An `ask` rule that names the stubdomain still fails with `KeyError`, as before, because the confirmation dialog cannot show a stubdomain. The same code is on `release4.3`, where the parser hunks apply with an offset and the other hunk and the tests need adapting.

## What was verified

Unit tests for the two touched test modules (132 tests) ran in a Fedora 41 container with the packages that CI installs, on Python 3.13.9 and pytest 8.3.4:

| Production code | Result |
|---|---|
| Base, with the new tests | 4 failed, 128 passed |
| HEAD | 132 passed |
| HEAD, matcher hunk reverted | 1 failed, 131 passed |
| HEAD, helper hunk reverted | 3 failed, 129 passed |

The full `xvfb-run ./run-tests` suite in the same container:

| Tree | Result |
|---|---|
| Base | 1 failed, 411 passed |
| Commit 1 alone | 1 failed, 411 passed |
| HEAD | 1 failed, 415 passed |

The failing test, `test_exec_service_bad_service`, fails the same way on the base.

- `black -l80 --check qrexec` leaves 43 files unchanged on black 26.12.0 at the base and at HEAD. The older black 24.4.2 of the container lists the same 6 files on both, and this change touches 3 of them. Black 24.4.2 would also reformat the `StringPolicy` call in the new `test_002_stubdomain_source`, which copies the style of the tests around it.
- Pylint 4.2.1 reports the same two messages, `W0718` and `W1508`, on both. The pylint 3.3.7 of CI rates 10.00/10 on both.
- A scenario run of the real `handle_request()` on stock-style rules, with the GuiVM call mocked, shows each denied stubdomain call notifying the GuiVM of its qube. An exact-name rule with `notify=yes` notifies too, where the base stays silent.
- Two independent reviews re-ran the new tests against the base and HEAD. They also probed the usb-proxy rule and the stock `qubes.GetDate` rule. They checked the `@default` and `@dispvm` targets too.
- An earlier version of the fix also changed the `ask` path. A review found that the confirmation dialog cannot show a stubdomain, so that hunk and its test were removed.
- A live run on Qubes OS 4.3.2 showed the bypass on the stock package and the refusal after Commit 1's hunks were applied. See [Live Qubes OS 4.3.2 verification](#live-qubes-os-432-verification) for the scope and the trace.
- Not run: `./run-vim-tests` and `make -C fuzz test`, because the change touches no C, Vim or fuzz file.
- Not tested live: attaching a real USB device through a `50-usb-proxy-*.policy` rule, and showing the `policy.Notify` popup in a GUI domain.

## Observed output

Unit tests, the command and the first failure on the base production code with the new tests:

```text
# command: python3 -m pytest -p no:cacheprovider -o 'python_files=*.py' -v qrexec/tests/policy/parser.py qrexec/tests/tools/qrexec_policy_exec.py
```

```text
            if err.notify and not just_evaluate:
>               guivm = system_info["domains"][source]["guivm"]
E               KeyError: 'source-dm'

qrexec/tools/qrexec_policy_exec.py:399: KeyError
```

The end of that run, then the end of the same command at HEAD:

```text
=========================== short test summary info ============================
FAILED qrexec/tests/policy/parser.py::TC_40_evaluate::test_002_stubdomain_source
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_005_allow_notify_stubdomain
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_023_deny_stubdomain[source-dm-calls0]
FAILED qrexec/tests/tools/qrexec_policy_exec.py::test_023_deny_stubdomain[gone-dm-calls1]
======================== 4 failed, 128 passed in 0.62s =========================
```

```text
============================= 132 passed in 0.49s ==============================
```

The full suite on the base, with Commit 1 alone, and at HEAD:

```text
FAILED qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_exec_service_bad_service
================== 1 failed, 411 passed, 4 warnings in 45.29s ==================
```

```text
FAILED qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_exec_service_bad_service
================== 1 failed, 411 passed, 4 warnings in 45.17s ==================
```

```text
FAILED qrexec/tests/socket/agent.py::TestAgentExecQubesRpc::test_exec_service_bad_service
================== 1 failed, 415 passed, 4 warnings in 45.31s ==================
```

Black at HEAD, then pylint of CI at the base and at HEAD:

```text
43 files would be left unchanged.
# exit: 0
```

```text
Your code has been rated at 10.00/10

pylint exit: 0
```

```text
Your code has been rated at 10.00/10

pylint exit: 0
```

Scenario run of the real handle function with the GuiVM call mocked, on the base and then at HEAD:

```text
source      -> target   service              outcome                                          agent calls
anon-ws     -> @default qubes.GetDate+       result=deny                                      [('dom0', 'policy.Notify', 'deny')]
anon-ws-dm  -> @default qubes.GetDate+       user=DEFAULT result=allow target=dom0 autostar   -
work        -> @default qubes.GetDate+       user=DEFAULT result=allow target=dom0 autostar   -
work-dm     -> @default qubes.GetDate+       user=DEFAULT result=allow target=dom0 autostar   -
work-dm     -> target   qubes.ConnectTCP+22  EXC KeyError('work-dm')                          -
work-dm     -> target   qubes.Filecopy+      EXC KeyError('work-dm')                          -
work-dm     -> @dispvm  qubes.VMShell+       EXC KeyError('work-dm')                          -
work-dm     -> dom0     qubes.NotifyUpdates+ user=DEFAULT result=allow target=dom0 autostar   -
work        -> dom0     qubes.NotifyUpdates+ user=DEFAULT result=allow target=dom0 autostar   [('dom0', 'policy.Notify', 'allow')]
anon-ws-dm  -> sys-usb  qubes.USB+1-1        user=root result=allow target=sys-usb target_u   -
anon-ws-dm  -> sys-usb  qubes.USB+2-2        EXC KeyError('anon-ws-dm')                       -
anon-ws-dm  -> sys-usb  qubes.USB+3-3        user=root result=allow target=sys-usb target_u   -
```

```text
source      -> target   service              outcome                                          agent calls
anon-ws     -> @default qubes.GetDate+       result=deny                                      [('dom0', 'policy.Notify', 'deny')]
anon-ws-dm  -> @default qubes.GetDate+       result=deny                                      [('dom0', 'policy.Notify', 'deny')]
work        -> @default qubes.GetDate+       user=DEFAULT result=allow target=dom0 autostar   -
work-dm     -> @default qubes.GetDate+       result=deny                                      [('dom0', 'policy.Notify', 'deny')]
work-dm     -> target   qubes.ConnectTCP+22  result=deny                                      [('dom0', 'policy.Notify', 'deny')]
work-dm     -> target   qubes.Filecopy+      result=deny                                      [('dom0', 'policy.Notify', 'deny')]
work-dm     -> @dispvm  qubes.VMShell+       result=deny                                      [('dom0', 'policy.Notify', 'deny')]
work-dm     -> dom0     qubes.NotifyUpdates+ result=deny                                      [('dom0', 'policy.Notify', 'deny')]
work        -> dom0     qubes.NotifyUpdates+ user=DEFAULT result=allow target=dom0 autostar   [('dom0', 'policy.Notify', 'allow')]
anon-ws-dm  -> sys-usb  qubes.USB+1-1        user=root result=allow target=sys-usb target_u   -
anon-ws-dm  -> sys-usb  qubes.USB+2-2        result=deny                                      [('dom0', 'policy.Notify', 'deny')]
anon-ws-dm  -> sys-usb  qubes.USB+3-3        user=root result=allow target=sys-usb target_u   [('dom0', 'policy.Notify', 'allow')]
```

## Live Qubes OS 4.3.2 verification

The run used a throwaway HVM qube with the features `stubdom-qrexec=1` and `audio-model=ich6`. It also had the `anon-vm` tag. In this trace the throwaway HVM qube is `ta-dm-hvm`, so its stubdomain is `ta-dm-hvm-dm`. Dom0 ran a qrexec daemon for its stubdomain, and a root shell opened with `xl console` on the stubdomain could call `qrexec-client-vm` and reach the agent socket:

```text
=== LIVE STUBDOM QREXEC-DAEMON ===
159701 /usr/sbin/qrexec-daemon -q -u 2971c97a-f86e-4c2a-8059-b74ad84e29cd -- 285 ta-dm-hvm-dm root
159707 /usr/sbin/qrexec-daemon -q -u 1074677e-b72b-4385-8b23-09ea70e641d1 -- 284 ta-dm-hvm user
=== INSIDE LIVE STUBDOMAIN (UID / SOCKET / QREXEC-CLIENT-VM) ===
uid=0(root) gid=0

-rwxr-xr-x    1     52728 /bin/qrexec-client-vm

srwxrwxrwx    1         0 /var/run/qubes/qrexec-agent [rc=0]
```

On the stock package, the policy decisions for the stubdomain were `allow` where the qube itself got `deny`. A `qubes.GetDate` call from the stubdomain returned the time of dom0:

```text
=== POLICY.SOCK RESULTS [BEFORE_STOCK] ===
  stock GetDate anon-vm parent (control)    : result=deny
  stock GetDate stubdom -dm (BYPASS)        : result=allow
  name deny + @anyvm allow: parent          : result=deny
  name deny + @anyvm allow: stubdom -dm     : result=allow
  @type:StandaloneVM deny + *: parent       : result=deny
  @type:StandaloneVM deny + *: -dm          : result=allow
  exact-name usb-proxy style: stubdom -dm   : result=allow
  normal VM control: vault -> GetDate       : result=allow
```

```text
=== LIVE IN-STUBDOMAIN /bin/qrexec-client-vm CALLS [BEFORE_STOCK] ===
  stubdom -> @default qubes.GetDate         : 2026-12-28T11:54:27+00:00 [rc=0] 
```

```text
=== JOURNALCTL BEFORE ===
Dec 28 11:54:27 dom0 qrexec-policy-daemon[158641]: qrexec: qubes.GetDate+: ta-dm-hvm-dm -> @default: allowed to dom0
```

A denied `qubes.ConnectTCP` call left a `KeyError` traceback in the journal:

```text
Dec 28 11:54:32 dom0 qrexec-policy-daemon[158641]: qrexec: qubes.ConnectTCP+22: ta-dm-hvm-dm -> vault: denied: denied by policy /etc/qubes/policy.d/90-default.policy:22
Dec 28 11:54:32 dom0 qrexec-policy-daemon[158641]: Traceback (most recent call last):
Dec 28 11:54:32 dom0 qrexec-policy-daemon[158641]: Traceback (most recent call last):
Dec 28 11:54:32 dom0 qrexec-policy-daemon[158641]: KeyError: 'ta-dm-hvm-dm'
```

Commit 1's hunks were then applied directly to the installed `parser.py` and `qrexec_policy_exec.py`, and the policy daemon restarted:

```text
=== APPLYING EXACT COMMIT-1 HUNKS IN DOM0 ===
APPLIED_COMMIT1_HUNKS_OK
96c24991a6da16a0e1b7a46316458c24fba8735f313824a5561aa0d054bf88b9  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
0dab1e736d8df344f6395c439e9fb02b830960c987fe1ec98cdd8a0105ba302c  /usr/lib/python3.13/site-packages/qrexec/tools/qrexec_policy_exec.py
POLICY_DAEMON_AFTER=active
```

The same decisions, the same call, a call from the normal qube `vault`, and the journal lines for the two calls:

```text
=== POLICY.SOCK RESULTS [AFTER_PATCHED] ===
  stock GetDate anon-vm parent (control)    : result=deny
  stock GetDate stubdom -dm (BYPASS)        : result=deny
  name deny + @anyvm allow: parent          : result=deny
  name deny + @anyvm allow: stubdom -dm     : result=deny
  @type:StandaloneVM deny + *: parent       : result=deny
  @type:StandaloneVM deny + *: -dm          : result=deny
  exact-name usb-proxy style: stubdom -dm   : result=allow
  normal VM control: vault -> GetDate       : result=allow
```

```text
=== LIVE IN-STUBDOMAIN /bin/qrexec-client-vm CALLS [AFTER_PATCHED] ===
  stubdom -> @default qubes.GetDate         : Request refused [rc=126] 
```

```text
=== NORMAL-USE REGRESSION (vault -> dom0 qubes.GetDate) ===
2026-12-28T11:54:40+00:00
```

```text
=== JOURNALCTL AFTER ===
Dec 28 11:54:33 dom0 qrexec-policy-daemon[159792]: qrexec: qubes.GetDate: ta-dm-hvm-dm -> @default: denied: no matching rule found
```

```text
Dec 28 11:54:39 dom0 qrexec-policy-daemon[159792]: qrexec: qubes.ConnectTCP+22: ta-dm-hvm-dm -> vault: denied: no matching rule found
```

The pristine files were restored with their original SHA-256 values, and `rpm -V` printed nothing. The qube list printed after that holds no throwaway qube:

```text
=== CLEANUP & ROLLBACK ===
POLICY_DAEMON=active
=== POST-CLEANUP HASHES ===
15d9cecb504900114af68238cafdd87b506dd9f16862da8a6944967efac35e3e  /usr/lib/python3.13/site-packages/qrexec/policy/parser.py
b3501a1415c1db97e9df73f57119a7fdbd5d43211c9a5717ad24d7c7e5a170e5  /usr/lib/python3.13/site-packages/qrexec/tools/qrexec_policy_exec.py
=== POST-CLEANUP RPM -V (UNFILTERED) ===
=== POST-CLEANUP QVM-LS ===
```

```text
CLEAN_NO_TA_VMS
```

This run applied the hunks directly to the installed files. It did not rebuild the RPM or boot a build of `main`. The unmodified log also holds the calls to two custom test services and the exact-name rule: `live-qubes-4.3.2.log`.

<details><summary>Files</summary>

- `0001-policy-don-t-match-stubdomains-with-anyvm-or.patch`: Commit 1, the production fix.
- `0002-tests-cover-policy-calls-from-stubdomains.patch`: Commit 2, the regression tests.
- `live-qubes-4.3.2.log`: live Qubes OS 4.3.2 dom0 trace, unmodified.
- `probe_stock_policy.py`, `probe-stock-policy-base.txt` and `probe-stock-policy-head.txt`: the scenario run and its output before and after.
- `arm1.txt` and `arm2.txt`: unit tests on the base production code with the new tests, and at HEAD.
- `arm4.txt` and `arm5.txt`: unit tests at HEAD with only the matcher hunk reverted, and with only the helper hunk reverted.
- `full-base.txt`, `full-commit1-alone.txt` and `full-head.txt`: the full suite on the base, with Commit 1 alone, and at HEAD.
- `lint-host-black-base.txt`, `lint-host-black-head.txt`, `lint-host-pylint-base.txt` and `lint-host-pylint-head.txt`: formatting and lint runs on the host.
- `lint-ci-base.txt` and `lint-ci-head.txt`: the lint job of CI in the container, on the base and at HEAD.
- `review-gemini-neon.md`, `review-astra-r1.md` and `review-astra-r2.md`: independent code reviews.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Adversarial triage and verification | Gemini 4 Neon |
| Fix and test code | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Independent code review (two rounds, earlier and final version) | GPT 6.3 Astra |
| Independent code review (final version) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Prose review | Gemini 4 Neon |

No step was checked by hand.

</details>

Written with AI assistance: discovery by Gemini 4 Carbon, triage and review by Gemini 4 Neon, code review by GPT 6.3 Astra, code and text by Claude Sonnet 5.6 and 5.5, nothing checked by hand.
