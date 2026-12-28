# Proof: resetting the default GuiVM or AudioVM leaves the old qube's tags on qubes

Finding: resetting the default GuiVM or AudioVM leaves the old qube's tag on every qube that used the default, until qubesd restarts. Running qubes also keep the old AudioVM's ID in QubesDB. An attacker who controls a compromised `sys-gui` or `sys-audio` keeps what qrexec policy grants to that tag after the administrator takes it out of that role. Shown on a live Qubes OS 4.3.2 system: after the reset a qube that used the defaults still had both old tags and the ID 317. With the fix it had `audiovm-dom0` and `guivm-dom0` and the ID 0. The commands are `qubes-prefs --default default_guivm` and `qubes-prefs --default default_audiovm`.

Security grounds: the attacker controls a compromised `sys-gui` or `sys-audio` that the administrator trusted as GuiVM or AudioVM and then took out of that role with a reset. The boundary is that removal. The Salt formulas for these qubes give the tag `guivm-<name>` the local read-write Admin API on tagged qubes and some qrexec calls. They give the tag `audiovm-<name>` read-only Admin API calls. Since `qubes-core-dom0` 4.3.54 and on `main`, the Admin API refuses to set or remove these tags from any qube except dom0, so a compromised qube can't change them itself. A stale tag stays until qubesd restarts, the property is set again, or dom0 removes it. The precondition is an opt-in `sys-gui` or `sys-audio` that was the default. The stock `sys-gui` pillar also grants global `rwx`, which lets a compromised GuiVM set the default back, so the GUI side matters most when the administrator limited it. Shown: the stale tags and the stale audio ID on a live system. Not shown: a call that a stale tag allowed, and the effect on a running audio stream.

Fix: [QubesOS/qubes-core-admin#1061 (existing open PR by another contributor; no duplicate PR opened)](https://github.com/QubesOS/qubes-core-admin/pull/1061), for [not filed (duplicate of QubesOS/qubes-core-admin#1061)](https://github.com/QubesOS/qubes-issues/issues/none). A GitHub search on 28 December found no earlier issue about this. It found one open pull request with the same change, [QubesOS/qubes-core-admin#1061](https://github.com/QubesOS/qubes-core-admin/pull/1061), described at the end of the evidence below. The queries were:

```text
repo:QubesOS/qubes-issues default_guivm reset
repo:QubesOS/qubes-issues default_audiovm reset
repo:QubesOS/qubes-core-admin default_guivm reset
repo:QubesOS/qubes-core-admin default_audiovm reset
org:QubesOS "property-reset:default_guivm"
org:QubesOS "property-reset:default_audiovm"
```

| Item | Value |
| --- | --- |
| Base | `8e45f31d198d5e70a991e77ab38395ea60424ada`, `main` of qubes-core-admin |
| Commit 1, the fix | `d0ecfaf196256034e751ceeb86293a57d85c2d92`, `qubes/ext/gui.py` (+7) and `qubes/ext/audio.py` (+9), 16 lines in all, tree `c89ee0dca1dcfceb759611f87e0385467b507084` |
| Commit 2, the tests | `9b2bad537f559117d4024f0fa57b96beb4562b4b`, `qubes/tests/app.py` (+32) |
| Reviewed tree | `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8`, both commits, unsigned |
| Stock files on the live system | `qubes/ext/gui.py` and `qubes/ext/audio.py` of `qubes-core-dom0-4.3.51-1.fc41`, the same as the `v4.3.51` tag |
| Patched files on the live system | the same two files with commit 1 applied |

The tree is what was tested and reviewed. Signing the commits changes their hashes and leaves the tree as it is. SHA-256 of the four files, as printed in the live log:

```text
fa23a879509022a45dc42c176240feba84ff47f0d04d98136e69a10a665c5315  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
e9a1b8970eb0a5bc7db42653f41a345d5e52d6f896cf18143e9b86b207524a82  /usr/lib/python3.13/site-packages/qubes/ext/audio.py
8d8b993c7b2c405945f81049d435e93592d4715880cf298dd20448a5551a81c2  /usr/lib/python3.13/site-packages/qubes/ext/gui.py
980d3597fd7e92a1b1b54ce8a0a27ce2d0747491336f8dd74e926d807098b4ac  /usr/lib/python3.13/site-packages/qubes/ext/audio.py
```

The first two lines are the stock files and the last two are the patched files. Commit 1 applied to the two `v4.3.51` files gives the last two hashes, as checked on 28 December. The check used `git apply -C1`, because plain `git apply` fails on these files. The lines around the new handlers differ from `main`. With reduced context the handler in `gui.py` lands after `on_domain_start`, a few lines from the set handler.

## What each piece of evidence shows

| Evidence | Shows | Does not show |
| --- | --- | --- |
| Live Qubes OS 4.3.2 with the stock files, [`logs/live-qubes-4.3.2.log`](logs/live-qubes-4.3.2.log) | After the two resets `qubes-prefs` reports dom0, and the qube that uses the defaults keeps both old tags and the old audio ID. The qube with explicit GuiVM and AudioVM settings keeps its tags. | A call that a stale tag allowed. The system info that qrexec reads. |
| The same run with commit 1 applied | After the two resets that qube has `audiovm-dom0`, `guivm-dom0` and the ID 0. The qube with explicit GuiVM and AudioVM settings is unchanged. | The HVM stubdomain call, the audio daemon in the old audio qube, the system info. |
| Unit tests: [no fix](logs/unit-tests-main-plus-new-tests.txt), [fix](logs/unit-tests-with-fix.txt), [fix reverted](logs/unit-tests-fix-reverted.txt) | The two new tests fail without the fix and with it reverted, and pass with it. | Live behavior: the tests use an offline `qubes.Qubes()` object with QubesDB mocked. |
| Offline probe, [`main`](logs/offline-probe-main.txt) and [with the fix](logs/offline-probe-with-fix.txt) | With the fix a reset gives what setting the default to dom0 gives, on every observable listed below. On `main` it does not. | Live behavior. |

## The live run

The system ran Qubes OS 4.3.2 with `qubes-core-dom0-4.3.51-1.fc41` and `python3-qubesadmin-4.3.35-1.fc41` on 28 December 2026. KSM was off in dom0, which matters for timing and memory accounting and not for this test. The log starts with the date line, the package list and the SHA-256 of the two stock files. The script created three throwaway AppVMs, with their own names:

- `ta-rst-srv` is the default GuiVM and AudioVM, with Xen ID 317.
- `ta-rst-app` is a running qube that uses both defaults.
- `ta-rst-exp` is a qube with explicit GuiVM and AudioVM settings.

The issue and the pull request call them by role.

1. Stock phase: the script set both defaults to the first qube and reset both with `qubes-prefs --default`. Then `qubes-prefs` printed dom0 for both defaults. The second qube still had the tags of the first one, and its QubesDB still held 317. The third qube had the same two tags in both phases, because it has explicit GuiVM and AudioVM settings.
2. The script replaced `gui.py` and `audio.py` in dom0 with the patched files. The log prints their hashes and then the line `active`, which is probably the state of qubesd after a restart. The changed results of the patched phase show that qubesd ran the patched files.
3. Patched phase: the same two steps. After the resets the second qube had the dom0 tags and the ID 0 in its QubesDB. The third qube was unchanged.
4. Cleanup: the log ends with qubesd active, both defaults at dom0, no test qube left and the stock hashes of both files again.

Both phases also print `SYSINFO_APP_GUIVM=` followed by a Python traceback. That one-liner asked qubesd for the system info over its socket and failed with `JSONDecodeError: Expecting value: line 1 column 1 (char 0)`. The run therefore shows nothing about the system info that qrexec policy reads. The unit test `test_210_default_guivm_reset` covers that refresh instead.

The driver script isn't kept with the log. The commands in the issue are the log's steps written out by hand. The log shows only what the script printed.

Step 2 of the issue starts with two `qvm-prefs` lines that the log doesn't show. They give the first qube dom0 as its own GuiVM and AudioVM. Setting `default_guivm` to a qube that would use itself as GuiVM fails with `Loops in guivm are unsupported` ([code](https://github.com/QubesOS/qubes-core-admin/blob/8e45f31d198d5e70a991e77ab38395ea60424ada/qubes/ext/gui.py#L81-L93)). That check is in `qubes-core-dom0` 4.3.54 and later and on `main`. The unit tests and the probe below also set the GuiVM or AudioVM of the qube they make the default to dom0 first. The log doesn't show whether the script did.

In this copy of the log, five lines differ from the original, and nothing else changed. The original had an internal label for the job, shown here as `<label>`:

| Line | Original | In this copy |
| --- | --- | --- |
| 39 | `=== APPLY <label> PATCHED gui.py & audio.py TO DOM0 ===` | `=== APPLY PATCHED gui.py & audio.py TO DOM0 ===` |
| 45 | `=== PHASE: AFTER_PATCHED_<label> ===` | `=== PHASE: AFTER_PATCHED_PATCHED_EXT ===` |
| 47 | `--- [AFTER_PATCHED_<label>] Step 1: ...` | `--- [AFTER_PATCHED_PATCHED_EXT] Step 1: ...` |
| 50 | `--- [AFTER_PATCHED_<label>] Step 2: ...` | `--- [AFTER_PATCHED_PATCHED_EXT] Step 2: ...` |
| 68 | `=== LIVE_<label>_COMPLETE ===` | `=== LIVE_PATCHED_EXT_COMPLETE ===` |

## Unit tests and checks

The new tests are in `TC_90_Qubes` in `qubes/tests/app.py`. The three runs in the table below used this command from the repository root, with a qubes-core-qrexec checkout at `e0e9458a` beside it:

```sh
QUBES_TEST=1 PYTHONPATH=test-packages:../qubes-core-qrexec python3 -m pytest -p no:cacheprovider -q -rfE --tb=short qubes/tests/app.py -k 'test_210 or test_211'
```

| Run | Tree | Result |
| --- | --- | --- |
| `main` plus the tests commit, no fix | `209311b532beccd4df2ca7ecf10d090261558f1b` | 2 failed: `'guivm-dom0' not found` and `'audiovm-dom0' not found` in the qube's tags |
| The fix and the tests | `ac88ec7cc0844c6c8c2f2d64c94346256336e2e8` | 2 passed |
| The fix commit reverted | `209311b532beccd4df2ca7ecf10d090261558f1b`, the same tree as the first run | 2 failed, with the same two assertion errors |

Commit 1 passes on its own. `black` leaves the tree unchanged, and the four test modules for the app, the GUI extension, the audio extension and the system info report 85 passed and 1 skipped ([log](logs/unit-tests-first-commit-alone.txt)). On the final tree the same four modules report 87 passed and 1 skipped ([log](logs/unit-tests-extension-modules.txt)).

Three mutations of the final tree each make one test fail ([log](logs/unit-tests-mutations.txt)). The audio code writing no `/qubes-audio-domain-xid` fails `test_211`. The audio code skipping that write for the inheriting qube only fails `test_211`. The system info cache never dropping its content fails `test_210`.

The whole suite has the same two failures with and without the change ([`main`](logs/suite-main.log), [with the fix](logs/suite-with-fix.log)). The test `test_notes_set` needs `libqubes-pure.so.0`. The test `test_000_load` hits an lxml error on `relaxng/domain.rng`. The change adds the two passing tests.

| Suite | Result |
| --- | --- |
| `main` | 2 failed, 1122 passed, 125 skipped, 3 xfailed |
| With the change | 2 failed, 1124 passed, 125 skipped, 3 xfailed |

The tests use fixed paths under `/tmp`, so two runs on one host at the same time collide. These runs used a private `/tmp`. They ran on Python 3.12 on a Linux build host, not on Qubes OS.

| Check | `main` | With the change |
| --- | --- | --- |
| `black -l80 --check --extend-exclude artifacts/ qubes` | 134 files unchanged, no log kept | 134 files unchanged ([log](logs/lint-black-with-fix.log)) |
| `pylint qubes` | 9.99/10, five `import-error` messages for `sphinx` ([log](logs/lint-pylint-main.log)) | the same ([log](logs/lint-pylint-with-fix.log)) |
| `mypy` | 4 errors in 4 files ([log](logs/lint-mypy-main.log)) | the same ([log](logs/lint-mypy-with-fix.log)) |

Nine of the logs on this page differ from the originals on one line each. They are the two suite logs, the two probe logs and five of the six unit test logs. In each, the path of the `DeprecationWarning` for `qubes/tests/__init__.py` began with the private mount point of the run, and the copies start it at the checkout directory. The first line of the docstring in `scripts/probe_reset.py` lost the job label shown above as `<label>`. The mutation log and the lint logs are unchanged.

## The offline probe

The probe ([`scripts/probe_reset.py`](scripts/probe_reset.py)) builds a real `qubes.Qubes()` object in offline mode with the real extensions. It mocks only QubesDB and `is_running()`, so it is not a Qubes OS run. It checks a qube that uses the default after a reset and after setting the default to dom0. Run it from a qubes-core-admin checkout:

```sh
PYTHONPATH=test-packages:../qubes-core-qrexec python3 -m pytest -q -s -p no:cacheprovider scripts/probe_reset.py
```

| What the qube that uses the default shows | `main`, reset | With the fix, reset | Set to dom0, `main` and with the fix |
| --- | --- | --- | --- |
| GuiVM tag after `default_guivm` changes | `guivm-sys-gui` | `guivm-dom0` | `guivm-dom0` |
| `guivm` in the system info | `sys-gui` | `dom0` | `dom0` |
| AudioVM tag after `default_audiovm` changes | `audiovm-sys-audio` | `audiovm-dom0` | `audiovm-dom0` |
| QubesDB write for a running qube | none | `/qubes-audio-domain-xid` set to 0 | the same |
| Tags after `domain-load`, which a qubesd restart fires | `guivm-dom0`, `audiovm-dom0` | the same | the same |

For both properties the result of a reset with the fix equals the result of setting dom0, field by field. On `main` the two differ, and the set path is the same on both trees.

## What is not shown

- A qrexec or Admin API call that a stale tag allowed. The policy rules come from the Salt formulas, and the live run did not install them.
- The refresh of the system info that qrexec reads, live. Only `test_210` covers it.
- The HVM stubdomain call `qubes.SetAudioVM+0`, and the audio daemon in the old audio qube. A reviewer's reading of the code says that a policy scoped to the tag `audiovm-sys-audio` hides the new `property-set:audiovm` event from the old audio qube, so the daemon there may not stop. That is the same for setting the default to dom0, and it was not run.
- The workaround in the issue, setting the defaults to dom0 instead of resetting them, on a live system. The probe above shows it offline.
- The tip of `release4.3` live. The first commit applies there with `git apply -C1` and the files compile. Both `main` and `release4.3` have the same handlers.
- A preloaded disposable that uses the default gets the new events on a reset, as it already does on a set. The reviewer checked this offline, not live.
- The commands of the issue, typed as written on a Qubes OS system. They follow the log's step labels, and the two `qvm-prefs` lines in step 2 follow the unit tests.

## The other pull request

[QubesOS/qubes-core-admin#1061](https://github.com/QubesOS/qubes-core-admin/pull/1061) was opened on 26 December by another contributor on the same base commit. Its description shows the same stale tags on 4.3.2. It adds the reset event to the two existing handlers, with a `newvalue = app.default_guivm` or `app.default_audiovm` lookup on a reset, and its tests call the handlers with mocks. Applying both changes works without a conflict, but each reset event then has two handlers (checked on 28 December), so only one of the two should merge. The tests here go through the real extensions, the system info cache and QubesDB.

## Models used

<details><summary>Per-step model table</summary>

| Step | Model |
| --- | --- |
| Finding | Gemini 4 Carbon, in an audit of the Salt formulas, qrexec and dom0 code. 47 replies, no fallback. |
| Triage | Gemini 4 Neon, 30 replies, no fallback. It rated the item `sec:low` and asked for a live check, a fresh duplicate search and a review by another model family before filing. |
| Patch, tests and commit messages | Claude Sonnet 5.5 wrote all of it. Claude Sonnet 5.6 was the model set for the session. Two provider errors (HTTP 503), one on each route, ended its two attempts before it wrote anything. |
| Review of the patch | GPT 6.3 Astra in two rounds. Round 1, on an earlier tree, said shrink: a test still passed when the running qube's QubesDB write was suppressed. The test was narrowed, and round 2, on the final tree, said ship. Gemini 4 Neon reviewed the final tree on its own and said ship. |
| Live run on Qubes OS 4.3.2 | An AI session, outside the steps above. Its model is not recorded in their transcripts. |
| This page, the issue and the pull request text, first draft | Claude Sonnet 5.6 wrote the opening message and made the first reads, then two provider errors ended its turns. Claude Sonnet 5.5 read the rest, checked the facts and wrote every file. |
| Review of the text | Gemini 4 Neon, 22 replies, no fallback. It checked every claim in the five files against the logs, the commits and the transcripts of the steps above. It found two wrong statements, one about the tag protection and one about the reproduction steps, and a few wording points. |
| Corrections after the review | Claude Sonnet 5.6 read the review and the files in its first three replies. Two provider errors then ended its turns. Claude Sonnet 5.5 checked the two statements against the source and the project's unit tests, and made every edit. The corrected text hasn't been reviewed again. |

</details>

Written with AI assistance: Gemini 4 Carbon and Neon, Claude Sonnet 5.5 and GPT 6.3 Astra did the finding, triage, patch, review and text, an AI session ran the live check, unchecked by hand.
