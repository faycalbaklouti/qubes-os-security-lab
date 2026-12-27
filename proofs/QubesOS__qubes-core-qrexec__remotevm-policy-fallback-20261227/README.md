# RemoteVM policy fallback: qrexec-daemon evaluates the call as the relay qube [sec:mid]

An untrusted RemoteVM that can send qrexec calls through its relay qube gets the relay qube's qrexec policy privileges while the policy daemon is unreachable. It controls the call's target and service, and the fallback evaluates them as if the relay qube called. A test run confirmed that a call denied for the RemoteVM is allowed under the relay qube's rule while the socket is down. RemoteVM is opt-in and not configured on a default install.

The policy socket is unreachable during a package upgrade of the policy daemon (the package runs `%systemd_postun_with_restart`), at early boot, and after the daemon exits, because the unit has no `Restart=` and no socket activation. The same fallback runs when the daemon receives a malformed reply.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-core-qrexec` `origin/main` at `e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770` |
| Fix | Commit 1 `e266b22310ecd3f4bae7b8b649712336610b9318`, tree `84edb52f9bfabf878b5932762c6ff93e14628e95` |
| Tests | Commit 2 `2efd0b50f72c0c2e4805c20fab431c2d6d61d5d1`, tree `8c577c559db1e7c69b376955218c2dff4062d264` |

Issue: [QubesOS/qubes-issues#11487](https://github.com/QubesOS/qubes-issues/issues/11487)

PR: [QubesOS/qubes-core-qrexec#271](https://github.com/QubesOS/qubes-core-qrexec/pull/271)

## What breaks

On `main`, the fallback drops the requested source:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/daemon/qrexec-daemon.c#L1126-L1134

```c
            execl(policy_program,
                    "qrexec-policy-exec",
                    "--",
                    remote_domain_name,
                    target_domain,
                    requested_service_name,
                    NULL);
            PERROR("execl");
            daemon__exit(QREXEC_EXIT_PROBLEM);
```

`qrexec-policy-exec` calls `handle_request()` without a requested source:

https://github.com/QubesOS/qubes-core-qrexec/blob/e0e9458a9e3a439a4e81bed97fe6b0a8a5ec1770/qrexec/tools/qrexec_policy_exec.py#L268-L278

```python
    result_str = asyncio.run(
        handle_request(
            source,
            intended_target,
            service_and_arg,
            log,
            just_evaluate=just_evaluate,
            assume_yes_for_ask=parsed_args.assume_yes_for_ask,
            policy_cache=policy_cache,
        )
    )
```

The fix adds a `--requested-source` option to the policy exec tool and forwards it to `handle_request()`. That function hands the value to `parser.Request`, which already validates the RemoteVM and its `relayvm`. The daemon builds one argument of the form `--requested-source=<domain>` so the single-token form keeps a leading-dash source name unambiguous. Calls without a requested source keep the old invocation. An older `qrexec-policy-exec` without the option exits non-zero, so the daemon fails closed.

## What was verified

- The daemon builds on Fedora 41 with `-Wall -Wextra -Werror` (`f41-build.log`). The build uses `BACKEND_VMM=xen`.
- Three pytest builds cover the policy exec and socket daemon tests. The socket tests deselect `test_run_vm_command_from_dom0_with_local_command`, which hangs identically on the base under the local socket shim. Arm 1 is the base plus Commit 2 tests, Arm 2 is Commit 1 alone, Arm 3 is HEAD.
- A Clang ASan+UBSan daemon drove the real `qrexec-policy-exec` with the policy socket unreachable across 15 scenarios, with no sanitizer report. They cover denied and allowed RemoteVM calls, a normal call without a requested source, a nonexistent RemoteVM, a local qube impersonating the relay, and 10 leading-dash and special source strings. Every invalid name was denied with a clean exit status 1, with no `argparse` usage output. A separate mixed-version check against the unmodified base `qrexec-policy-exec` also failed closed.
- `black -l80 --check --diff qrexec` leaves 43 files unchanged on `black` 26.5.1 and 26.12.0, matching the base. `pylint` stays at 9.99/10 with the two warnings already present on the base.

Not run: a live Qubes OS 4.3.2 dom0 RemoteVM end-to-end test. The PR is a draft until a live dom0 or openQA run passes. The host has no system `libvchan-socket`, so the C builds and socket tests use a local out-of-tree socket shim.

## Observed output

```text
=== Arm 1: base plus Commit 2 tests only ===
__main__.py: error: unrecognized arguments: --requested-source
==================== 2 failed, 20 passed, 2 errors in 0.22s ====================
E       AssertionError: Lists differ: ['--', 'domain_name', 'target_domain', 'qubes.Service'] != ['--requested-source=remote_domain', '--', 'd[41 chars]ice']
================== 1 failed, 47 passed, 1 deselected in 7.16s ==================
=== Arm 2: Commit 1 alone ===
============================== 20 passed in 0.09s ==============================
qrexec/tests/socket/daemon.py::TestDaemon::test_new_style_request PASSED [ 29%]
======================= 47 passed, 1 deselected in 6.13s =======================
=== Arm 3: HEAD ===
============================== 22 passed in 0.10s ==============================
qrexec/tests/socket/daemon.py::TestDaemon::test_new_style_request_requested_source PASSED [ 31%]
======================= 48 passed, 1 deselected in 7.18s =======================
=== Arm 3: HEAD, Clang ASan+UBSan ===
qrexec/tests/socket/daemon.py::TestDaemon::test_new_style_request_requested_source PASSED [ 31%]
======================= 48 passed, 1 deselected in 8.64s =======================
=== Fedora 41 xen build ===
cc qrexec-daemon.c -c -o qrexec-daemon.o -I../libqrexec -g -O2 -Wall -Wextra -Werror -fPIC -I/deps -fstack-protector -fstack-protector-strong -std=gnu11 -D_POSIX_C_SOURCE=200809L -D_GNU_SOURCE -Wstrict-prototypes -Wold-style-definition -Wmissing-declarations -fvisibility=hidden -fno-strict-aliasing -Wvla -MD -MP -MF qrexec-daemon.o.dep
cc -L/src/libqrexec -L/deps -Wl,--allow-shlib-undefined -pie -g -o qrexec-daemon qrexec-daemon.o qrexec-daemon-common.o -L/deps -lvchan-xen -Wl,--allow-shlib-undefined -lqrexec-utils
make: Leaving directory '/src/daemon'
=== Formatting and lint ===
43 files would be left unchanged.
Your code has been rated at 9.99/10 (previous run: 9.99/10, -0.00) -- below fail-under threshold (10)
```

<details><summary>Files</summary>

- `0001-daemon-preserve-requested-source-in-policy-fallback.patch`: Commit 1, the fix.
- `0002-tests-cover-requested-source-in-policy-fallback.patch`: Commit 2, the tests.
- `f41-build.log`: Fedora 41 xen build with `-Wall -Wextra -Werror`.
- `review-r3-gemini-neon.md`: Round-3 independent code review.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Carbon |
| Adversarial QSB triage | Gemini 4 Neon |
| Fix and test code (rounds 1 to 3) | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Independent code reviews (rounds 1 to 3) | Gemini 4 Neon |
| Issue, PR and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.6 and Claude Sonnet 5.5 wrote the code and tests, Claude Sonnet 5.6 wrote this text, Gemini 4 Neon reviewed them, and no step was checked by hand.

