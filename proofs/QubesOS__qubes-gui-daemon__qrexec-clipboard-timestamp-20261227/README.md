# Delayed qrexec clipboard copy overwrites the global clipboard [sec:mid]

A compromised qube on the qrexec clipboard path controls when its copy runs. It stalls its own `qubes-guid` before the clipboard lock is taken. If the user copies from a higher-trust qube such as vault during the stall, the older copy runs when the stall ends. It replaces or clears the newer clipboard in dom0 or GuiVM and rewinds the recorded timestamp, which crosses the global clipboard integrity boundary that QSB-013 and QSB-127 closed for ordinary AppVM copies. A compiled test of the real clipboard code showed the stale copy replacing the newer clipboard.

The qrexec clipboard path is used by HVM qubes with emulated GUI and by qubes that run with `rpc-clipboard` enabled, such as Windows Qubes Tools qubes.

## Setup

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-gui-daemon` |
| Base | `origin/main` at `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6`, tree `24c9669c8d74fc048f854c2ee4455211f125ba22` |
| Commit 1 | `f61cb2498cbe3ecaf4d38d716866d2f6cc8540ff`, tree `a86326fcfcbee8055d99e62e2642411370808fb9` |
| Commit 2 | `29760786423d43d7f24ec0554b0bdda0105b6de5`, tree `635568fdb1f44e452a98e173a35b94e0b58f7212` |
| Branch | `fix/qrexec-clipboard-timestamp` |
| Issue | `QubesOS/qubes-issues#ISSUE_NUM` |
| PR | `QubesOS/qubes-gui-daemon#PR_NUM` |

Commit 1 touches only `gui-daemon/xside.c` (+33 lines). Commit 2 adds only `qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py` (195 lines).

## What breaks

The qrexec clipboard path is used when a qube copies through `qubes.ClipboardCopy`. On `main`, every ordinary AppVM copy checks the clipboard timestamp before writing it. The qrexec copy skips that check. On a copy keypress, `is_special_keypress()` calls `fetch_qubes_clipboard_using_qrexec()`. That function takes the clipboard lock, runs the copy RPC, and then either saves the source, timestamp, and metadata or clears the clipboard on failure:

https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/gui-daemon/xside.c#L1258-L1285

```c
static int fetch_qubes_clipboard_using_qrexec(Ghandles * g) {
    int ret;
    struct clipboard_metadata metadata = {0};

    strcpy(metadata.vmname, g->vmname);
    metadata.copy_action = true;
    metadata.qrexec_clipboard = true;
    metadata.xevent_timestamp = g->last_copy_xevent_time;
    metadata.buffer_size = g->clipboard_buffer_size;
    metadata.protocol_version_vmside = g->protocol_version;
    metadata.protocol_version_xside = PROTOCOL_VERSION(
        PROTOCOL_VERSION_MAJOR, PROTOCOL_VERSION_MINOR);

    inter_appviewer_lock(g, 1);
    ret = run_clipboard_rpc(g, CLIPBOARD_COPY);
    if (ret) {
        save_clipboard_source_vmname(g->vmname);
        save_clipboard_file_xevent_timestamp(g->last_copy_xevent_time);
        metadata.successful = true;
        save_clipboard_metadata(&metadata);
    } else {
        metadata.successful = false;
        clear_clipboard(&metadata);
    }

    inter_appviewer_lock(g, 0);
    return ret;
}
```

The attacker does not stall the `qubes.ClipboardCopy` reply: by then `qubes-guid` already holds the clipboard lock, so a newer copy from vault waits for it. On a qube that runs a guest GUI agent with `rpc-clipboard` enabled, such as a Windows Qubes Tools qube, the daemon connects its vchan directly to the guest. The `-Q` option forces clipboard operations onto the qrexec path. A guest that withholds one byte of a vchan GUI message leaves the single-threaded daemon blocked in its read loop. That loop waits only on the vchan and never on X11, while the clipboard lock is free. The X11 copy keypress at time T1 stays queued while the user copies from vault at the newer time T2. When the guest resumes vchan traffic, `qubes-guid` processes the older keypress and calls `fetch_qubes_clipboard_using_qrexec()` under the lock. An HVM qube whose vchan terminates in the GUI stubdomain needs either that stubdomain to be compromised, a non-default `events_max_delay`, or a lock race to queue T1 this way.

The timestamp helper the other clipboard paths call is `get_clipboard_xevent_timestamp()`, which `handle_clipboard_data()` uses under the same lock with a wraparound-safe comparison:

https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/gui-daemon/xside.c#L1397-L1414

```c
    inter_appviewer_lock(g, 1);
    switch (get_clipboard_xevent_timestamp(g->log_level > 0, &clipboard_file_xevent_time)) {
        case METADATA_NO_FILE:
            /* no other operation happened yet */
            break;
        case METADATA_ERROR:
            /* error already logged */
            goto error;
        case METADATA_OKAY:
            /* X11 time is just 32-bit miliseconds counter, which make it wrap
             * every ~50 days - something that is realistic. Handle that
             * wrapping too. */
            if (clipboard_file_xevent_time - g->last_copy_xevent_time < (1U<<31)) {
                fprintf(stderr,
                    "received clipboard data after some other clipboard op, discarding\n");
                goto error;
            }
    }
```

## What the fix does

Commit 1 adds the same wraparound-safe timestamp check that ordinary AppVM copies use. The check runs inside the clipboard lock before the qrexec copy starts, because that call opens the clipboard file with `O_TRUNC`. A stale, equal, or unreadable timestamp returns without touching the clipboard or metadata. On success the commit truncates the image file and records the real copied size. The ordinary AppVM copy path stays unchanged. The stale image file (`QUBES_CLIPBOARD_IMAGE_FILENAME`) exists on `main` only, so the image truncation applies there. `fetch_qubes_clipboard_using_qrexec()` is otherwise identical on `release4.3`. Commit 2 adds the test, which compiles the real `gui-daemon/xside.c` into a small driver with a mocked qrexec client and points the clipboard files at a temporary directory.

## What was verified

The C builds and the clipboard unittest ran in a Fedora 41 based Qubes OS 4.3.2 container with gcc 14.3.1 and Python 3.13.9, as uid 1000:1000. Formatting, lint, and test discovery ran in a Fedora 45 CI container with Python 3.15.2, black 26.12.0, and pylint 4.2.0. The clipboard unittest runs and the Fedora 45 CI checks mounted the repository read-only. The C build, the Python package build, and the patch replay ran on writable scratch copies.

- Unittest runs as uid 1000:1000. Run 1 is the base commit with the Commit 2 test, run 2 is Commit 1 alone with the test, and run 3 is HEAD. Run 1 fails 9 of 10 cases, run 2 passes all 10, and run 3 passes all 10.
- `make all BACKEND_VMM=xen` builds with 0 warnings under `-Wall -Wextra -Werror`. The Python package build ships only the two existing modules.
- `black -l80 --check --diff --extend-exclude artifacts/ qubesguidaemon` leaves 5 files unchanged. `pylint` scores 10.00/10 on the new test.
- `unittest discover` runs 9 existing tests with the clipboard test skipped, because `vchan-xen` development files are not installed in that container.
- Applying the two patches with `git am` onto `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` reproduces the same trees as Commit 1 and Commit 2.

Earlier in review, ASan and UBSan ran on the same fixed code with 13 cases plus a sparse file over `INT_MAX`, and reported no sanitizer error. That run was not repeated on the final test revision because the sanitizer shared libraries are not installed in the Fedora 41 container.

Not run: a live Qubes OS run of the queued-copy scenario on a Qubes OS 4.3.2 dom0 or GuiVM. The PR is a draft until one passes.

## Observed output

Run 1: base commit with the Commit 2 test, in the Fedora 41 container as uid 1000:1000.

```text
$ cd /w && PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest -v qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py
test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp)
Check timestamp, truncation and error handling for copies. ... 
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 10000, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 20000, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 10000, 'HVM', 1, 'none'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(100, 4294967040, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(4294967040, 100, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'bad_image'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'bad_metadata'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'unlink'))
Check timestamp, truncation and error handling for copies. ... FAIL
  test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'no_metadata'))
Check timestamp, truncation and error handling for copies. ... FAIL

======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 10000, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'HVM|PIXELS|hvm|10000|10000|0|1|0|ret=1 unlocked=1' != 'VAULT|PIXELS|vault|20000|20000|5|1|0|ret=0 unlocked=1'
- HVM|PIXELS|hvm|10000|10000|0|1|0|ret=1 unlocked=1
? - ^        - ^ ^     ^     ^         ^
+ VAULT|PIXELS|vault|20000|20000|5|1|0|ret=0 unlocked=1
?  ^^^^         ^^^^ ^     ^     ^         ^


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 20000, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'HVM|PIXELS|hvm|20000|20000|0|1|0|ret=1 unlocked=1' != 'VAULT|PIXELS|vault|20000|20000|5|1|0|ret=0 unlocked=1'
- HVM|PIXELS|hvm|20000|20000|0|1|0|ret=1 unlocked=1
? - ^        - ^             ^         ^
+ VAULT|PIXELS|vault|20000|20000|5|1|0|ret=0 unlocked=1
?  ^^^^         ^^^^             ^         ^


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 10000, 'HVM', 1, 'none'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: '|||20000|10000|0|0|1|ret=0 unlocked=1' != 'VAULT|PIXELS|vault|20000|20000|5|1|0|ret=0 unlocked=1'
- |||20000|10000|0|0|1|ret=0 unlocked=1
+ VAULT|PIXELS|vault|20000|20000|5|1|0|ret=0 unlocked=1


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(100, 4294967040, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'HVM|PIXELS|hvm|4294967040|4294967040|0|1|0|ret=1 unlocked=1' != 'VAULT|PIXELS|vault|100|100|5|1|0|ret=0 unlocked=1'
- HVM|PIXELS|hvm|4294967040|4294967040|0|1|0|ret=1 unlocked=1
+ VAULT|PIXELS|vault|100|100|5|1|0|ret=0 unlocked=1


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(4294967040, 100, 'HVM', 0, 'none'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'HVM|PIXELS|hvm|100|100|0|1|0|ret=1 unlocked=1' != 'HVM||hvm|100|100|3|1|0|ret=1 unlocked=1'
- HVM|PIXELS|hvm|100|100|0|1|0|ret=1 unlocked=1
?     ------             ^
+ HVM||hvm|100|100|3|1|0|ret=1 unlocked=1
?                  ^


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'bad_image'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'FRESH||hvm|30000|30000|0|1|0|ret=1 unlocked=1' != '|||20000|30000|0|0|1|ret=0 unlocked=1'
- FRESH||hvm|30000|30000|0|1|0|ret=1 unlocked=1
? -----  --- ^              --     ^
+ |||20000|30000|0|0|1|ret=0 unlocked=1
?    ^             ++      ^


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'bad_metadata'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'FRESH|PIXELS|hvm|30000|30000|0|1|0|ret=1 unlocked=1' != 'VAULT|PIXELS|vault|20000|-1|-1|-1|-1|ret=0 unlocked=1'
- FRESH|PIXELS|hvm|30000|30000|0|1|0|ret=1 unlocked=1
+ VAULT|PIXELS|vault|20000|-1|-1|-1|-1|ret=0 unlocked=1


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'unlink'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: '|PIXELS|hvm|30000|30000|0|1|0|ret=1 unlocked=1' != '|||20000|30000|0|0|1|ret=0 unlocked=1'
- |PIXELS|hvm|30000|30000|0|1|0|ret=1 unlocked=1
?  ------ --- ^              --     ^
+ |||20000|30000|0|0|1|ret=0 unlocked=1
?    ^             ++      ^


======================================================================
FAIL: test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp) (args=(20000, 30000, 'FRESH', 0, 'no_metadata'))
Check timestamp, truncation and error handling for copies.
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/w/qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py", line 191, in test_000_clipboard_copy_timestamp
    self.assertEqual(self.fetch(*args), expected)
    ~~~~~~~~~~~~~~~~^^^^^^^^^^^^^^^^^^^^^^^^^^^^^
AssertionError: 'FRESH|PIXELS|hvm|30000|30000|0|1|0|ret=1 unlocked=1' != 'FRESH||hvm|30000|30000|5|1|0|ret=1 unlocked=1'
- FRESH|PIXELS|hvm|30000|30000|0|1|0|ret=1 unlocked=1
?       ------                 ^
+ FRESH||hvm|30000|30000|5|1|0|ret=1 unlocked=1
?                        ^


----------------------------------------------------------------------
Ran 1 test in 1.183s

FAILED (failures=9)
rc=1
```

Run 2: Commit 1 alone with the Commit 2 test, in the Fedora 41 container as uid 1000:1000.

```text
$ cd /w && PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest -v qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py
test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp)
Check timestamp, truncation and error handling for copies. ... ok

----------------------------------------------------------------------
Ran 1 test in 0.878s

OK
rc=0
```

Run 3: HEAD with the new test, in the Fedora 41 container as uid 1000:1000.

```text
$ cd /w && PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest -v qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py
test_000_clipboard_copy_timestamp (qubesguidaemon.tests.test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp.test_000_clipboard_copy_timestamp)
Check timestamp, truncation and error handling for copies. ... ok

----------------------------------------------------------------------
Ran 1 test in 0.949s

OK
rc=0
```

Build: `make all BACKEND_VMM=xen` in the Fedora 41 container as uid 1000:1000.

```text
$ cd /w && make all BACKEND_VMM=xen > /tmp/make.log 2>&1; echo make_rc=$?; tail -4 /tmp/make.log; grep -ci warning /tmp/make.log || true
make_rc=0
make -C screen-layout-handler watch-screen-layout-changes
make[1]: Entering directory '/w/screen-layout-handler'
cc     watch-screen-layout-changes.c  -lX11 -lXrandr -o watch-screen-layout-changes
make[1]: Leaving directory '/w/screen-layout-handler'
0
```

Python package build: `setup.py build` in the Fedora 41 container as uid 1000:1000.

```text
$ cd /w && PYTHONDONTWRITEBYTECODE=1 python3 -B setup.py build > /tmp/setup.log 2>&1; echo setup_rc=$?; find build -name "*.py" | sort
setup_rc=0
build/lib/qubesguidaemon/__init__.py
build/lib/qubesguidaemon/mic.py
```

Formatting: `black` in the Fedora 45 CI container.

```text
$ cd /w && black -l80 --check --diff --extend-exclude artifacts/ qubesguidaemon; echo rc=$?
All done! ✨ 🍰 ✨
5 files would be left unchanged.
rc=0
```

Lint: `pylint` in the Fedora 45 CI container.

```text
$ cd /w && pylint qubesguidaemon/tests/test_qrexec_clipboard_timestamp.py; echo rc=$?

------------------------------------
Your code has been rated at 10.00/10

rc=0
```

Test discovery: `unittest discover` in the Fedora 45 CI container.

```text
$ cd /w && PYTHONDONTWRITEBYTECODE=1 PYTHONPATH=/ca:/w python3 -B -m unittest discover -s qubesguidaemon/tests -v; echo rc=$?
test_000_not_attached (test_mic.TestAudioInputRequest.test_000_not_attached) ... ok
test_001_attached (test_mic.TestAudioInputRequest.test_001_attached) ... ok
test_002_detached (test_mic.TestAudioInputRequest.test_002_detached) ... ok
test_003_stop (test_mic.TestAudioInputRequest.test_003_stop) ... ok
test_004_unknown_vm (test_mic.TestAudioInputRequest.test_004_unknown_vm) ... ok
test_005_other_audiovm (test_mic.TestAudioInputRequest.test_005_other_audiovm) ... ok
test_006_rate_limit (test_mic.TestAudioInputRequest.test_006_rate_limit) ... ok
test_007_no_qdb (test_mic.TestAudioInputRequest.test_007_no_qdb) ... ok
test_010_watch (test_mic.TestAudioInputRequest.test_010_watch) ... ok
setUpClass (test_qrexec_clipboard_timestamp.TestQrexecClipboardTimestamp) ... skipped 'vchan-xen development files not installed'

----------------------------------------------------------------------
Ran 9 tests in 0.078s

OK (skipped=1)
rc=0
```

Patch replay: `git am` onto the base commit in a scratch clone.

```text
$ git am 0001-xside-check-timestamp-before-qrexec-clipboard-copy.patch 0002-xside-test-qrexec-clipboard-timestamp-check.patch; echo am_rc=$?; git rev-parse 'HEAD~1^{tree}' 'HEAD^{tree}'
Applying: xside: check timestamp before qrexec clipboard copy
Applying: xside: test qrexec clipboard timestamp check
am_rc=0
a86326fcfcbee8055d99e62e2642411370808fb9
635568fdb1f44e452a98e173a35b94e0b58f7212
```

Patch checksums: `sha256sum` in the directory that holds the patches and this page.

```text
$ sha256sum 0001-xside-check-timestamp-before-qrexec-clipboard-copy.patch 0002-xside-test-qrexec-clipboard-timestamp-check.patch
609a6484c7ad8f6528ab939ae7a5cdf9c0cc68950e67b9403957be9e24043f93  0001-xside-check-timestamp-before-qrexec-clipboard-copy.patch
7a5f7b328daa019fc59882e50420617c9da5df5c0d8fb8664bfb70129ed5a543  0002-xside-test-qrexec-clipboard-timestamp-check.patch
```

<details><summary>Files</summary>

- `0001-xside-check-timestamp-before-qrexec-clipboard-copy.patch`: Commit 1, the fix.
- `0002-xside-test-qrexec-clipboard-timestamp-check.patch`: Commit 2, the tests.
- `review-r4-gemini-neon.md`: independent cross-family code review.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Neon |
| Adversarial QSB triage | Gemini 4 Carbon |
| Fix and test code (rounds 1 to 4) | Claude Sonnet 5.6 |
| Independent code review (rounds 1 to 4) | Gemini 4 Neon |
| Issue, PR, and proof prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Claude Sonnet 5.6 wrote the code, tests, and this proof page, Gemini 4 Neon reviewed them, and no step was checked by hand.
