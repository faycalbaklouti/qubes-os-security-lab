# Switching audiovm copies the old AudioVM microphone state into dom0 [sec:mid]

A compromised dedicated AudioVM controls its own QubesDB entry. A live switch of that qube's `audiovm` property to dom0 then attaches the physical microphone of dom0 to the qube without user approval. The AudioVM can also spoof or hide attached microphones in `qvm-device mic ls`. Unit tests showed that both effects come from the untrusted entry. `sys-audio` is opt-in and not used on a default dom0-audio install.

## Setup

| Item | Value |
|---|---|
| Base | `QubesOS/qubes-gui-daemon` `origin/main` at `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` |
| Commit 1 (production fix) | `5687c37b8608668241b008d2ee3f52c17cf6767d`, tree `e0fd9dad64de8f91d95a1228340b11c179700976` |
| Commit 2 (tests) | `b5a44d75f0012ba47f924b20751efb92f71ec84c`, tree `969f8e43f89f1eac37d1bc5215ac98288afb67aa` |

Issue: [QubesOS/qubes-issues#11490](https://github.com/QubesOS/qubes-issues/issues/11490)

PR: [QubesOS/qubes-gui-daemon#207](https://github.com/QubesOS/qubes-gui-daemon/pull/207)

## What breaks

On `main`, the live switch handler reads the microphone state from the QubesDB of the old AudioVM and copies it into the new AudioVM. When the new AudioVM is dom0, that copy lands in the `/audio-input-config/<vm>` entry of dom0. `pacat-simple-vchan` in dom0 reads that entry to record the microphone:

https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/qubesguidaemon/mic.py#L217-L236

```python
        if oldvalue and oldvalue.is_running():
            mic_allowed = oldvalue.untrusted_qdb.read(
                f"/audio-input-config/{subject.name}"
            )
            if mic_allowed is None:
                return
            try:
                mic_allowed_value = mic_allowed.decode("ascii")
            except UnicodeError:
                # pylint: disable=raise-missing-from
                raise qubes.exc.QubesVMError(
                    subject,
                    f"Cannot decode ASCII value for "
                    f"'/audio-input-config/{subject.name}'",
                )
            if mic_allowed_value in ("0", "1"):
                newvalue.untrusted_qdb.write(
                    f"/audio-input-config/{subject.name}",
                    mic_allowed_value,
                )
```

The same handler misses a `return` when the new AudioVM is powered off. It logs a warning and then writes to the missing QubesDB:

https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/qubesguidaemon/mic.py#L205-L216

```python
    @qubes.ext.handler("property-set:audiovm")
    def on_property_set(self, subject, event, name, newvalue, oldvalue=None):
        # pylint: disable=too-many-arguments
        if not subject.is_running() or not newvalue:
            return
        if not newvalue.is_running():
            subject.log.warning(
                f"Cannot attach mic to {subject}: "
                f"AudioVM '{newvalue}' is powered off."
            )
        if newvalue == oldvalue:
            return
```

The attached-device list reads the AudioVM QubesDB too, so a compromised AudioVM controls what `qvm-device mic ls` shows:

https://github.com/QubesOS/qubes-gui-daemon/blob/04fa479dd3b6aa5e76117cc73a5cbdb287743fc6/qubesguidaemon/mic.py#L110-L120

```python
        audiovm = getattr(vm, "audiovm", None)

        if audiovm is None or not audiovm.is_running():
            return

        untrusted_audio_input = audiovm.untrusted_qdb.read(
            f"/audio-input-config/{vm.name}"
        )
        if untrusted_audio_input == b"1":
            # (device, options)
            yield self.get_device(vm.app), {}
```

The fix is in Commit 1. Dom0 records the attach or detach decision of the user under `/audio-input-allowed/<vm>`. That key is separate from the live `/audio-input-config/<vm>` entry that `pacat-simple-vchan` in dom0 reads.

`on_device_list_attached_mic()` reads the dom0 entry, including the live entry when dom0 itself is the AudioVM. `on_property_set()` reads the dom0 entry and propagates it to the new AudioVM only when both AudioVMs are running. It clears the authorization on a non-propagating switch and disarms the live entry in dom0 when dom0 stops serving the qube. A switch to a powered-off AudioVM logs the warning and clears the authorization in dom0. It also disarms the live entry in dom0 when dom0 was the old AudioVM, and it skips the write to the missing QubesDB of the powered-off AudioVM. `on_property_reset()` forwards the reset handler to the same code, and `on_domain_qdb_create()` clears the dom0 entries when an AudioVM or client qube restarts.

## What was verified

- Unit tests ran with `PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v` on Linux 6.8.0 x86_64 with Python 3.12.3. On the base `mic.py` with the new tests, 5 tests fail and 4 error. At HEAD, all 18 pass. A revert of Commit 1 on HEAD fails the same 9. Base `mic.py` alone passes the 9 existing tests. The 9 new tests cover a forged AudioVM entry, attach and detach across live switches, dom0 as AudioVM with exact call counts, the attached list, an empty AudioVM, and a halted old or new AudioVM. The rest cover cleanup on qube start and a property reset.
- The switch was checked against the lifecycle of `test_260_audio_mic_enabled_switch_audiovm` in `qubes-core-admin/qubes/tests/integ/audio.py` by replaying its handler call sequence in Python against mocked QubesDB objects. Attaching on `sys-audio` then switching to dom0 arms the recording in dom0. Detaching clears both keys, and switching back writes `0` to `sys-audio`. A forged entry gives nothing on the switch to dom0.
- `black -l80 --check --extend-exclude artifacts/ qubesguidaemon` leaves 4 files unchanged on black 26.12.0.
- `PYTHONPATH=/path/to/qubes-core-admin:. pylint --disable=missing-function-docstring,missing-class-docstring qubesguidaemon/mic.py qubesguidaemon/tests/test_mic.py` rates 10.00/10.
- Replaying both patches on a fresh checkout of the base produces tree `e0fd9dad64de8f91d95a1228340b11c179700976` for Commit 1 and tree `969f8e43f89f1eac37d1bc5215ac98288afb67aa` for HEAD.
- The independent cross-family code review returned `SHIP` for tree `969f8e43f89f1eac37d1bc5215ac98288afb67aa`.

Not run: a live Qubes OS 4.3.2 dom0 and `sys-audio` switch test. The PR is a draft until a live dom0 or openQA run passes.

## Observed output

```text
$ PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v
=== Base mic.py + new tests ===
test_000_forged_entry_not_copied (test_mic.TestAudioVMSwitch.test_000_forged_entry_not_copied) ... FAIL
test_001_attach_follows_switch (test_mic.TestAudioVMSwitch.test_001_attach_follows_switch) ... FAIL
test_002_dom0_audiovm (test_mic.TestAudioVMSwitch.test_002_dom0_audiovm) ... FAIL
test_003_audiovm_cannot_change_listing (test_mic.TestAudioVMSwitch.test_003_audiovm_cannot_change_listing) ... FAIL
test_004_no_audiovm_forgets_mic (test_mic.TestAudioVMSwitch.test_004_no_audiovm_forgets_mic) ... ERROR
test_005_halted_new_audiovm_forgets_mic (test_mic.TestAudioVMSwitch.test_005_halted_new_audiovm_forgets_mic) ... ERROR
test_006_halted_old_audiovm_forgets_mic (test_mic.TestAudioVMSwitch.test_006_halted_old_audiovm_forgets_mic) ... ERROR
test_007_domain_qdb_create_clears_dom0_state (test_mic.TestAudioVMSwitch.test_007_domain_qdb_create_clears_dom0_state) ... FAIL
test_008_reset_audiovm_like_set (test_mic.TestAudioVMSwitch.test_008_reset_audiovm_like_set) ... ERROR
Ran 18 tests in 0.013s
FAILED (failures=5, errors=4)

$ PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v
=== HEAD ===
Ran 18 tests in 0.010s
OK

$ PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v
=== HEAD with Commit 1 reverted ===
Ran 18 tests in 0.017s
FAILED (failures=5, errors=4)

$ PYTHONPATH=/path/to/qubes-core-admin:. python3 -m unittest discover -s qubesguidaemon/tests -v
=== Base mic.py alone ===
Ran 9 tests in 0.003s
OK

$ black --version
black, 26.12.0 (compiled: yes)
Python (CPython) 3.12.3
$ black -l80 --check --extend-exclude artifacts/ qubesguidaemon
4 files would be left unchanged.
$ PYTHONPATH=/path/to/qubes-core-admin:. pylint --disable=missing-function-docstring,missing-class-docstring qubesguidaemon/mic.py qubesguidaemon/tests/test_mic.py
Your code has been rated at 10.00/10
```

<details><summary>Files</summary>

- `0001-mic-do-not-trust-AudioVM-QubesDB-on-audiovm-switch.patch`: Commit 1, the production fix.
- `0002-Add-tests-for-audiovm-switch-mic-authorization.patch`: Commit 2, the unit tests.
- `review-r2-gemini-neon.md`: Independent cross-family code review that returned `SHIP`.

</details>

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Discovery | Gemini 4 Neon |
| Triage | Gemini 4 Carbon and Gemini 4 Neon |
| Fix and tests | Claude Sonnet 5.6 and Claude Sonnet 5.5 |
| Code reviews | Gemini 4 Neon |
| Prose | Claude Sonnet 5.6 |
| Prose review | Gemini 4 Neon |

</details>

Written with AI assistance: Gemini 4 Neon found the issue. Gemini 4 Carbon and Gemini 4 Neon triaged it. Claude Sonnet 5.6 and 5.5 wrote the fix and tests, and Claude Sonnet 5.6 wrote this text. Gemini 4 Neon reviewed the code and text. No step was checked by hand.

