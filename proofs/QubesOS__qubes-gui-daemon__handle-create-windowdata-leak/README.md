# GUI daemon: a rejected window-creation message leaks its 88-byte window record

`handle_create()` allocates the window record before reading the message and checking its dimensions. When the check fails and the dom0 user answers the verification dialog with "Ignore", the handler returns without freeing the record. Nothing else is affected: the leak is per ignored dialog, the default answer of that dialog kills the qube, and the daemon's other handlers already validate before they allocate. It stays in this repository as `bug:low` ([audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md)), with a 4-line fix.

| | |
|---|---|
| Component | `qubes-gui-daemon`, `gui-daemon/xside.c`, `handle_create()` |
| Versions | `main` at `4d8c2519ec70` and the shipped `qubes-gui-daemon-4.3.20-1.fc41` source |
| Configuration | default; needs a dom0 user who clicks "Ignore" on the verification dialog |
| Found by | the leak tracker of the [13 December GUI fuzzing](../QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/README.md): the only allocation left behind on normal message completion in 11,053,858 daemon executions, every recorded site inside `handle_create()` |

## Fix

[`patch/`](patch/), one patch each for `main` and 4.3.20: read the message and run the check first, then allocate, as every other handler in the file does. Drop the `Co-authored-by` trailer added by the export tool.

## Results

The daemon was built with Clang and `-Wall -Wextra -Werror -fsanitize=address,undefined` and run against `Xvfb` with the shipped `shmoverride.so` in a Fedora 41 container, with the harness's allocation tracker on ([`poc/verify_f03.sh`](poc/verify_f03.sh), [`poc/before-after.log`](poc/before-after.log); the input as a hex dump in [`poc/`](poc/)). The harness answers the verification dialog with "Ignore".

| Case | stock | with the fix |
|---|---|---|
| 5 rejected `MSG_CREATE` messages, then one valid window created and destroyed | 5 leaked blocks of 88 bytes at `handle_create`, on `main` and 4.3.20 | 0 leaked blocks; the valid window is created and destroyed |
| the 23 protocol seed inputs, tracker on | n/a | all pass, 0 leaked blocks, on both versions |

`main`:

```text
[stock-main] verify_failed=5 valid_created=1 leaked_blocks=5
leak size=88 site=0x5469a8
[fix-main] verify_failed=5 valid_created=1 leaked_blocks=0
```

## Duplicate check

No tracker advisory, tracker `qubes-gui-daemon` patch or open PR #190 to #201 touches this allocation.

## Limits

Nothing ran on a live dom0. Only the audit tested the fix. No independent review.

## Files

| Path | What |
|---|---|
| `patch/` | the fix for `main` and for 4.3.20 |
| `poc/` | the verification script, its log, and the input as a hex dump |

In the scripts, `/srv/audit/gui-fuzz` replaces the internal work path. Nothing else was changed.

Models used: fuzzing and the leak tracker by Claude Fable 5.2, patch files by Gemini 4 Carbon, verification by Gemini 4 Carbon, text by Claude Fable 5.1.

Written with AI assistance.
