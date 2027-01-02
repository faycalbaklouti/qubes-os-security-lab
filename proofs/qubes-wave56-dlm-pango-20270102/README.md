# qubes-desktop-linux-manager: device dialogs render device descriptions as Pango markup [sec:low]

The Qubes device dialogs show a device's description as Pango markup instead of plain text. A description with an ampersand, a less-than sign or a markup tag can break the label or show styled text the user did not expect.

This page is tracker-only. No upstream pull request was opened, because the issue is low priority. We keep the patches here for any maintainer who wants them.

## Security grounds

The attacker is a malicious USB device, or a compromised `sys-usb` that reports a device. It controls the description strings that dom0 receives for the device. The boundary is the dom0 GUI, which draws those strings without escaping them in the attach confirmation dialog, the device attachment rows and the delete-rule prompt. The precondition is that the user opens one of those dialogs while the device is present. The threat model above is the reason for the rating, and it was not reproduced with a real USB device. What was demonstrated is narrower. Under Xvfb with the repository's test fixtures, the new tests fail on base and pass after the fix. An independent adversarial review graded this as low priority and outside the scope of a security bulletin, because the effect is limited to spoofed or broken label text.

## What changes

The dialogs now show descriptions as literal text. The attach confirmation dialog sets its label with plain `set_text()`. The attachment rows and the delete-rule prompt escape the description only where a Pango label really needs markup.

The unsaved-changes text and the plain string form of each row stay unescaped. A test description `Acme & Co` therefore appears exactly as typed and never with the ampersand turned into an escaped entity.

## Commits

Both commits are based on upstream `main` commit `29328b587ebcd80ad524d02ff3253600e35747ee`, whose tree is `e3b409a4ddf7e78f396267593a3802ba41e30f53`. They are unsigned and tracker-only.

| Commit | Tree | Subject |
|---|---|---|
| `4a57ceec12115359cd3a31a9c0d73bcac6ef0025` | `55d4782f762695d93ab09ef5986f903c5d5970af` | Show device descriptions as plain text in device dialogs |
| `477a0cb08c2860bf7fa2223b072f5aa0c47db614` | `ed55125ca1b1756547666fb9d2b3581de5cfa99a` | Test that device dialogs show descriptions as literal text |

The fix commit touches the device agent in `qui/tools/qubes_device_agent.py`, the confirmation window layout and the attachment and widget modules under `qubes_config/global_config`. The layout drops the markup flag on its device label.

The two description methods on `AssignmentWrapper` take a `markup=False` argument. They escape text with `GLib.markup_escape_text` only when the caller passes `True`, and the attachment row update does that.

The delete-rule prompt now asks the policy row for its markup text through a `description_markup()` hook. Plain block rows return their normal string, and attachment rows override the hook with escaped markup.

The test commit covers the confirmation dialog, the identity branches, port-only display, the delete confirmation markup parsing with `Acme & Co`, and the plain-text `get_unsaved()` output.

## Testing and verification

<details><summary><strong>Testing and verification</strong></summary>

All runs used Xvfb and the repository's own test fixtures. Nothing was tested on a live Qubes OS system or with a physical USB device, so the dialogs have not been seen on a real dom0 screen.

Before and after, on the two changed test modules:

| Tree | Result |
|---|---|
| Base `29328b58` with the new tests | 11 failed, 38 passed |
| Head, same two modules | 49 passed |
| Head, full `qubes_config/tests qui` suite | 462 passed, 1 skipped |
| Fix commit alone, full suite | 448 passed, 1 skipped |

`test_screenshots.py` passed separately with `SCREENSHOT_DIR` set.

A GTK probe under Xvfb built the real widgets with the description `Acme & Co` and literal Pango tags. Four checks passed: the attachment rows, the delete prompt, the confirmation window, and `get_unsaved()` with the unsaved-changes dialog. All of them show the text literally and none show an escaped ampersand entity. The independent review also opened the real modal dialogs through a GTK idle callback.

Static checks: `black -l88 --check` left all 123 files unchanged, and `mypy` found no issues in 32 source files. `pylint` on the three changed production modules reports the same 8 existing `no-member` errors on base and on head. Applying the exported patches with `git am` reproduces the exact tree `ed55125ca1b1756547666fb9d2b3581de5cfa99a`.

Known limitation: `get_unsaved()` still shows the literal `<b>` wrappers that `device_description()` adds. `main` does the same before this change.

</details>

<details><summary>Base plus new tests, two changed modules</summary>

```
11 failed, 38 passed
```

</details>

<details><summary>Head, two changed modules</summary>

```
49 passed
```

</details>

<details><summary>Head, full suite</summary>

```
462 passed, 1 skipped
```

</details>

<details><summary>GTK dialog probe under Xvfb</summary>

```
4 passed
```

</details>

## Files

| File | SHA-256 |
|---|---|
| `patches/0001-Show-device-descriptions-as-plain-text-in-device-dia.patch` | `9fdab99b4cf8dd8a1a9683b060d1dd7aa73d38538dc8f1dcea985f84d1f25899` |
| `patches/0002-Test-that-device-dialogs-show-descriptions-as-litera.patch` | `67153e26b759f613ae94bf6fe6aa1db1337d6cc866bc3949268daf5007808519` |
| [Verification log](verification.log) | `320971bf45270797c2968dc73bba9dcdeaffd17bdc20f3c905364d8a82090696` |
| [GTK dialog probe script](probe_w56_dlm.py) | `de547a62bac3e532a2f720263a2f4361e8f0336cf0ce5c86a78c7a21f4d179df` |
| [Bundle manifest](MANIFEST.json) | generated with the bundle |

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Finding discovery | Gemini 4 Neon |
| Adversarial verification and `[sec:low]` grading | Gemini 4 Carbon |
| Patch and tests, rounds 1 and 2 | Claude Sonnet 5.5 and Claude Sonnet 5.6 |
| Code and tree review, rounds 1 and 2 | GPT 6.3 Astra |
| Proof README drafting | Claude Sonnet 5.6 and Claude Sonnet 5.5 (fallback during the run) |
| Proof README review | GPT 6.3 Astra |

</details>

Written with AI assistance: AI models found and verified the bug, wrote and reviewed the patches, tests, and this proof, and ran Xvfb checks, with no manual check.
