# Defensive patches for four Qubes OS components

This folder holds four small patches with their tests. Each test fails on the current upstream code and passes with the patch. Nothing here has been sent to the upstream projects.

None of the four problems lets an untrusted qube attack dom0. They are reliability and hardening bugs, and each one is described below with who has to do what to hit it.

One thing differs from the plan for this work. The connect wait and logger descriptor bugs are in `qubes-core-qrexec`, not in `qubes-core-vchan-xen`. The wait function and the agent code that sets the descriptor live in qrexec, and `qubes-core-vchan-xen` needs no change for them, so patch 03 is against qrexec. The Xen vchan code at `866285adb878` is unchanged.

## What each patch does

| # | Component | What went wrong | Who hits it | Files |
|---|---|---|---|---|
| 1 | `qubes-desktop-linux-manager` at `29328b587ebc` | Global Config sorted the rows of a policy page. qrexec uses the first rule that matches, so a deny rule could end up below an allow rule after one save, while the raw text view still showed the old order. | An administrator who saves a policy tab in Global Config | `01a`, `01b` |
| 2 | `qubes-core-qrexec` at `e0e9458a9e3a` | A call to a service redirected to dom0 with the target written as `uuid:<uuid>` reached the dom0 handler with that literal text. The lock file of `admin.vm.Console` is named after the target, so the two spellings of one qube used two locks and two callers could attach to one console. | A second caller who is already allowed to use `admin.vm.Console` | `02a`, `02b` |
| 3 | `qubes-core-qrexec` at `e0e9458a9e3a` | The server side of the vchan connect wait returned when the vchan woke up, even if the client had not connected yet. A failed wait or a closed vchan also counted as a connection, and a hangup that arrived together with data made the wait loop spin. `qrexec-agent` also copied the stderr of a plain command into its own descriptor 0. | Any qrexec call, rarely | `03` |
| 4 | `qubes-desktop-linux-i3` at `40bb085eec2b` | The Qubes patch for i3 read four bytes from a label property of any length. A label of nine or more showed the white dom0 colour. A floating window could ask for a place that hid its title bar and coloured border under the bar. | People who use i3 instead of the default Xfce window manager | `04` |

### Patch 1: keep the order of the policy file

The sort function and the code that existed only for it are removed. The page for key qubes (split GPG and similar) built its rows in reverse and relied on the sorting to hide that, so it now builds them in file order. A new test saves a deny rule followed by an allow rule and expects the file to keep that order. It replaces the old test that pinned the sorted order. Two more tests expected a new rule on top, and now expect it below the existing rules.

The fix commit alone leaves four old tests red, because they pinned the sorted order. Take the two commits together.

Not changed here: a rule from `@anyvm` to `@anyvm` is shown at the bottom of the page, so a file that has such a rule first still changes order on save. That is a separate design question.

### Patch 2: one name for one qube

For a service redirected to dom0, the policy now reports the qube name as the requested target. The handler then builds the same lock file for `work` and for its uuid. Calls to other qubes stay as they were.

### Patch 3: wait for the client

Two commits. The first keeps waiting while the server vchan is still waiting for its client. It fails when the wait fails, when the vchan is closed, and on a poll error or hangup that does not end the wait. Data that arrives together with a hangup is still read first, because the socket flavour of vchan reports a finished connection that way. The second starts `logger_fd` at `-1`, the value for no logger, so only services that have a logger write to one.

### Patch 4: the i3 patch

Two commits, both in the patch file `0001-Show-qubes-domain-in-configurable-colored-borders.patch` that the package applies to i3 4.25.1. The first reads the label only when the value has four bytes, and shows red for a short or out of range label. A window with no label property stays dom0, because the windows of dom0 itself carry none. The second moves and shrinks the rectangle of a floating window until it fits the workspace, which does not include the bar. This happens when the window asks for a new rectangle. It also happens when the window is first shown as a floating window, so a window that never sends a request is kept on the workspace too.

Not changed here: the same property read has no handler for later label changes.

## Test results

Each test is run against the original code, then against the patched code.

| # | Test | Before | After |
|---|---|---|---|
| 1 | `qubes_config/tests/test_policy_handler.py` | 4 failed, 22 passed | 26 passed |
| 2 | `test_121_execute_dom0_uuid` in `qrexec/tests/policy/parser.py` | 1 failed, 108 passed | 109 passed |
| 3 | `test_vchan_xen_fixes.c`, ASan and UBSan | 7 checks failed | all checks passed |
| 4 | `test_i3_qubes_patch.c`, ASan and UBSan | 4 checks failed, one with a heap buffer overflow | all checks passed |

The decisive lines, all from `verification.log`:

```
$ pytest qrexec/tests/policy/parser.py   (patch 2, original code)
E   AssertionError: ...requested_target=uuid:b3eb69d0-f9d9-4c3c-ad5c-454500303ea4' != '...requested_target=test-vm2'

$ test_vchan_xen_fixes   (patch 3, original code)
[FAIL] ppoll_calls == 2: gave up after 1 wake up(s) while the client had not connected
[FAIL] ppoll_calls == 1: polled 1001 times on a hung up descriptor
[FAIL] ret == -1: returned 0 for a closed vchan
[FAIL] ppoll_calls == 1: polled 1001 times on POLLIN | POLLHUP
[FAIL] seen_logger_fd == -1: logger_fd is 0, so stderr is copied into that descriptor

$ test_i3_qubes_patch   (patch 4, original patch)
ERROR: AddressSanitizer: heap-buffer-overflow ... READ of size 4
[FAIL] one byte _QUBES_LABEL is read without overrun
[FAIL] floating_enable() keeps a new window on the workspace
```

After the patches the same commands pass: 26 tests, 109 tests, and all checks of both C tests.

Other checks that were run:

- The whole `qubes_config` test suite of patch 1 passes (309 tests). The screenshot test was not run.
- The qrexec policy and tool tests pass with patch 2, 174 passed. One test module needs `pytest_asyncio`, which is not installed on the build host.
- `black` at the width each repository uses passes on the changed Python files.
- The qrexec C sources, including the two files patch 3 changes, compile with `-Wall -Wextra -Werror` and the compiler flags of the package.
- The nested i3 patch applies to the unpacked i3 4.25.1 tarball, whose checksum matches the one in the package. It applies as the intermediate patch and as the final one.
- Every patch file applies with `git am` to a clean checkout of its base and gives the tree hash in `trees.json`.

### What was not tested

- Nothing was run on a Qubes OS system. There was no GUI check of Global Config, no real `admin.vm.Console` session, no vchan between two qubes, and no i3 session.
- i3 was not built, because libev and two other libraries are missing on the build host. The test cuts the label function, the clamp function and the placement code of `floating_enable()` out of a patched i3 tree and runs them against the real `libxcb`.
- Patch 3 was tested against scripted stand-ins for libvchan and poll, not against a Xen vchan.
- The commits are not signed.
- A reviewer from another model family looked at the first version of these patches. This version fixes its findings on patches 3 and 4 and on this page, and the reviewer has not looked at it again.

## Files

| File | Content |
|---|---|
| `01a-…`, `02a-…`, `03-…`, `04-…` | The fixes, as `git format-patch` output |
| `01b-…`, `02b-…` | The tests that go with patches 1 and 2 |
| `test_vchan_xen_fixes.c` | Test for patch 3, build line in its header |
| `test_i3_qubes_patch.c` | Test for patch 4, build line in its header |
| `trees.json` | Base commit and tree, and every commit and tree |
| `verification.log` | All test, lint and sanitizer output |
| `style-check-r2.log` | Output of the commit message, shape and page checks |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Reading the audit findings, writing the patches and tests, running the checks, writing this page | Claude Sonnet 5.5 |
| Review by a model of another family, first version | Gemini 4 Carbon |

</details>

Written with AI assistance: Claude Sonnet 5.5 wrote the patches, the tests and this page, and Gemini 4 Carbon reviewed the first version. Claude Sonnet 5.5 ran every test and check listed above on a build host, with no Qubes OS system and no human review.
