# EXP-U37-05: sdw_updater crashes on malformed progress and netcheck output

The dom0 updater (`sdw-updater`) crashes on four kinds of input:

- a progress value of `inf` (OverflowError) or `nan` (ValueError) in the `qubes-vm-update` progress stream
- a progress line for a qube it is not updating (KeyError)
- non-UTF-8 bytes from the network check (UnicodeDecodeError)

## Attacker and impact

There's no realistic security attacker. The progress stream comes from updates of SecureDrop's own templates, and the network check runs in sys-net. The effect is that the updater stops with a traceback and updates don't finish until it is rerun. Reliability bug, suggested tag `[bug:low]`.

## Evidence and patch verification (live, nested lab u37, dom0 function level against the installed module)

`poc/verify-finding-05.log`:

| Input | before | patched | reverted |
|---|---|---|---|
| `inf` progress | OverflowError | handled, "Non-finite progress value" logged | OverflowError |
| `nan` progress | ValueError | handled | ValueError |
| line for unknown qube | KeyError 'other-vm' | ignored, logged | KeyError |
| normal progress | UPDATES_OK | UPDATES_OK | UPDATES_OK |
| non-UTF-8 netcheck | UnicodeDecodeError | returns False | UnicodeDecodeError |
| normal netcheck | True | True | True |

`patch/05-sdw-updater-defensive-parsing.patch` (written in this lane by Gemini 4 Neon and Claude Opus 5.5, not Fable; no unit test added) guards the parser and decodes the netcheck output with `errors="replace"` and a timeout.

## Reporting

Reliability, tracker-only.
