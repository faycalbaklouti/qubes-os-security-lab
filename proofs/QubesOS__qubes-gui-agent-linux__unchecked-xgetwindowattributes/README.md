# GUI agent: a window destroyed right after mapping makes `qubes-gui` send 4 uninitialized stack bytes

When a program inside a qube maps a window and destroys it before the qube's GUI agent has processed the map event, the agent asks the X server for the window's attributes, gets an error it ignores, and goes on with an attribute structure it never initialized. It sends 4 stack bytes to the GUI daemon as the `override_redirect` field of `MSG_MAP` and branches on them. With verbose logging, the same unchecked call logs stack garbage as the window's previous geometry on configure messages from the daemon.

This stays inside one qube: the sender is an ordinary program in the qube, the agent runs in the same qube, and the receiving GUI daemon treats every byte of the message as untrusted anyway. The 4 bytes are the agent's own stack, not anything of another qube. Nobody has reported it, so it stays in this repository as `bug:low` ([audit notes](../../docs/audits/fuzzing-qemu-qrexec-gui-2026-12-13.md)), with a 9-line fix.

| | |
|---|---|
| Component | `qubes-gui-agent-linux`, `gui-agent/vmside.c`: `process_xevent_map()` and `handle_configure()` |
| Versions | `main` at `2ff799ab8542` and `v4.3.21`, the version in the Qubes OS 4.3.2 templates |
| Configuration | default, every Linux qube with the GUI agent |
| Found by | the uninitialized-output oracle of the [13 December GUI fuzzing](../QubesOS__qubes-gui-daemon__gui-protocol-fuzzing-2026-12-13/README.md) on the agent's first smoke run; the fuzzer then masked it so the campaign could go on |

## Why it happens

Two of the nine `XGetWindowAttributes()` calls in the file ignore the return value and don't initialize the attribute structure first. When the window is already gone, the call fails with `BadWindow`, which the agent's error handler swallows. `process_xevent_map()` then copies the stale `override_redirect` field into the message and branches on it; `handle_configure()` prints the stale geometry when `log_level` is above 0.

## Fix

[`patch/`](patch/), one patch each for `main` and 4.3.21: `process_xevent_map()` returns at once when the attributes can't be read, before it marks the window mapped or sends anything (the window's destroy event follows next), and `handle_configure()` prints the previous geometry only when the call succeeded. Drop the `Co-authored-by` trailer added by the export tool.

## Results

The agent was built with Clang and `-Wall -Wextra -Werror -fsanitize=address,undefined -ftrivial-auto-var-init=pattern`, which fills uninitialized stack memory with `0xaa`, and run against `Xvfb` in a Fedora 41 container ([`poc/verify_f02.sh`](poc/verify_f02.sh), [`poc/before-after.log`](poc/before-after.log); the inputs as hex dumps in [`poc/`](poc/)). The harness prints every outbound message as `U22-OUT` and aborts when a body carries the pattern.

| Case | stock | with the fix |
|---|---|---|
| map and immediately destroy a window | `MSG_MAP` sent with body `00000000aaaaaaaa`, oracle abort (exit 77), on `main` and 4.3.21 | no `MSG_MAP`; a clean unmap and destroy (exit 0) |
| configure message for a destroyed window and for a live one, verbose | logs `was -1431655766 -1431655766` (that is `0xaaaaaaaa`) for the destroyed window | skips the destroyed window; logs `was 50 40, w/h 220 160 (was 120 90)` for the live one |
| the agent's protocol seed inputs | n/a | all pass on both versions |

Stock `main`:

```text
U22-OUT type=132 window=0x400001 len=8 body=00000000aaaaaaaa
U22-UNINIT-OUT: body type=132 window=0x400001 len=8: 4 bytes of 0xaa ending at offset 7
SUMMARY: libFuzzer: deadly signal
```

Stock 4.3.21, configure case:

```text
configure msg, x/y 50 60 (was -1431655766 -1431655766), w/h 200 150 (was -1431655766 -1431655766)
```

## Duplicate check

[Advisory 09](../../advisories/02-outside-threat-model-worth-fixing/09-LOW-gui-agent-in-qube-memory-safety.md) and advisory 29 and the tracker's `qubes-gui-agent-linux` patch don't touch these two functions, nor do the open PRs #278, #279 and #280 of that repository. Advisory 23's H03-03 is the opposite direction: an uninitialized field in a message the daemon sends.

## Limits

Nothing ran in a live qube. The X server was `Xvfb` and the vchan was the harness. Without the pattern initialization, the bytes sent are whatever the stack held, which wasn't characterized. Only the audit tested the fix. No independent review.

## Files

| Path | What |
|---|---|
| `patch/` | the fix for `main` and for 4.3.21 |
| `poc/` | the verification script, its log, and the four inputs as hex dumps |

In the scripts, `/srv/audit/gui-fuzz` replaces the internal work path. Nothing else was changed.

Models used: fuzzing and the oracle that caught it by Claude Fable 5.2, patch files by Gemini 4 Carbon, verification by Gemini 4 Carbon, text by Claude Fable 5.1.

Written with AI assistance.
