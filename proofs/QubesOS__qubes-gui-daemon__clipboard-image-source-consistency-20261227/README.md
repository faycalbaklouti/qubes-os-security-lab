# Check clipboard image source against metadata

When a dom0 writer copies text by replacing only the clipboard source file, the previous qube's image and its metadata stay on disk. `qubes-guid` then treats the clipboard as an image whose source is `dom0`. It evaluates the paste as a dom0 copy and can send the previous qube's image to a target qube whose policy denies that qube.

This folder holds the patch, logs and review for `QubesOS/qubes-gui-daemon`. The dom0 writers that leave the stale image behind are fixed separately in QubesOS/qubes-desktop-linux-manager#365 and QubesOS/qubes-manager#484.

| Item | Value |
|---|---|
| Repository | `QubesOS/qubes-gui-daemon` |
| Base commit | `04fa479dd3b6aa5e76117cc73a5cbdb287743fc6` |
| Fix commit | `12360aac38f2b145339c1041aaae11035ddaa366` |
| Commit subject | `xside: check clipboard image source against metadata` |
| `HEAD^{tree}` | `1f609b04e294cbfec59df004d348f41bd30d7b0f` |
| OpenPGP signing key | `C639016166787AC6` |

The exported patch is one commit of +33/-13 in `gui-daemon/xside.c` by faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, with no Co-authored-by trailer. The signed PR commit with key C639016166787AC6 keeps the tree listed above.

## What changes

- `clipboard_holds_image()` receives the source value read once and rejects an image whose source differs in length or bytes from the metadata owner name. A mismatch falls back to the text path.
- `read_clipboard_source_vm()` is the single reader of the source file under the paste lock. `is_special_keypress()` passes the same source and length to the image check and the policy check.
- A missing or empty source still releases the lock and rejects the paste.

## Verification

The shipped Qubes OS 4.3.2 has no clipboard image support, so this change was not run on a booted Qubes OS R4.4 dom0. It is opened as a draft until that run is done, live or in openQA.

| Check | Result |
|---|---|
| `gcc -fsyntax-only` with the Makefile flags (`-Wall -Wextra -Werror`) | `RC=0` |
| Sanitizer harness, 9 cases at `-O0` | 0 failures |
| Sanitizer harness, 9 cases at `-O2` | 0 failures |
| Paste-path harness, 7 scenarios after the fix | mismatch falls back to text, valid image still sent |
| Paste-path harness on the unmodified base | previous qube image leaked (`vault_image_leaked: true`) |

The sanitizer harness includes the patched `gui-daemon/xside.c` and calls `clipboard_holds_image()` directly. The saved logs cover these nine cases:

| Case | Expected | Result |
|---|---|---|
| `T1_text_copy` | not an image | 0 |
| `T2_valid_image` | image, 4x4 | 1 |
| `T3_missing_source` | not an image | 0 |
| `T4_empty_source` | not an image | 0 |
| `T5_newline_short` | not an image | 0 |
| `T6_exact_31char` | image, 4x4 | 1 |
| `T7_overlong_31_plus_nl` (32 bytes) | not an image | 0 |
| `T8_overlong_31_plus_bbbb` (35 bytes) | not an image | 0 |
| `T9_missing_vmname` | not an image | 0 |

Logs: [guid-r2-gcc-syntax.log](guid-r2-gcc-syntax.log), [guid-r2-t1t9-o0.log](guid-r2-t1t9-o0.log), [guid-r2-t1t9-o2.log](guid-r2-t1t9-o2.log), [e2e-before.log](e2e-before.log) and [e2e-after.log](e2e-after.log).

<details><summary>Compiler check</summary>

```text
RC=0
```

</details>

<details><summary>Sanitizer harness at -O0</summary>

```text
T1_text_copy: res=0 expect=0 width=0 height=0 -> PASS
T2_valid_image: res=1 expect=1 width=4 height=4 -> PASS
T3_missing_source: res=0 expect=0 width=0 height=0 -> PASS
T4_empty_source: res=0 expect=0 width=0 height=0 -> PASS
T5_newline_short: res=0 expect=0 width=0 height=0 -> PASS
T6_exact_31char: res=1 expect=1 width=4 height=4 -> PASS
T7_overlong_31_plus_nl: res=0 expect=0 width=0 height=0 -> PASS
T8_overlong_31_plus_bbbb: res=0 expect=0 width=0 height=0 -> PASS
T9_missing_vmname: res=0 expect=0 width=0 height=0 -> PASS
SUMMARY: 9 cases, 0 failures
```

</details>

<details><summary>Before the fix: unmodified base leaks the previous qube image</summary>

```text
=== END-TO-END VERIFICATION LOG: BEFORE THE FIX (unmodified base 04fa479dd3b6) ===
Policy:
qubes.ClipboardPaste * vault untrusted deny
qubes.ClipboardPaste * dom0 untrusted allow

================ scenario_2_gtk_utils_bypass ================
  "step2_dom0_call": "qubes_config.widgets.gtk_utils.copy_to_global_clipboard('benign dom0 text')",
    "qubes-clipboard.bin.source": {
      "size": 4,
      "preview": "dom0",
    "stdout": "HARNESS_STEP=paste dst_vm=untrusted xevent_time=2000 handled=1 tx_total_bytes=84\nTX_MSG type=150(MSG_CLIPBOARD_DATA_IMAGE) window=0x1234 untrusted_len=72\nTX_IMAGE width=4 height=4 payload_bytes=64\n",
    "stderr": "secure paste: image 4x4\n"
  "policy_queries": [
      "service_and_arg": "qubes.ClipboardPaste+image",
      "source": "dom0",
      "intended_target": "untrusted",
      "assume_yes_for_ask": true,
      "just_evaluate": true,
      "result": "result=allow"
  "untrusted_received_bytes": 64,
  "untrusted_received_utf8": "VAULT_SECRET_PIXVAULT_SECRET_PIXVAULT_SECRET_PIXVAULT_SECRET_PIX",
  "vault_image_leaked": true
```

</details>

<details><summary>After the fix: mismatch falls back to text, legitimate image still sent</summary>

```text
=== scenario_6_c_defense_in_depth_mismatch ===
  policy_queries: [{'service_and_arg': 'qubes.ClipboardPaste+text', 'source': 'dom0', 'intended_target': 'untrusted', 'assume_yes_for_ask': True, 'just_evaluate': True, 'result': 'result=allow'}]
  paste stdout: HARNESS_STEP=paste dst_vm=untrusted xevent_time=2000 handled=1 tx_total_bytes=28 | TX_MSG type=140(MSG_CLIPBOARD_DATA) window=0x1234 untrusted_len=16 | TX_TEXT payload_bytes=16 text='benign dom0 text'
  paste stderr: Clipboard image source 'dom0' does not match metadata vmname 'vault' | secure paste
  received_bytes: 16 vault_image_leaked: False vault_image_received: None dom0_text_received: True

=== scenario_7_legit_vault_image_to_trusted ===
  policy_queries: [{'service_and_arg': 'qubes.ClipboardPaste+image', 'source': 'vault', 'intended_target': 'trusted', 'assume_yes_for_ask': True, 'just_evaluate': True, 'result': 'result=allow'}]
  paste stdout: HARNESS_STEP=paste dst_vm=trusted xevent_time=2000 handled=1 tx_total_bytes=84 | TX_MSG type=150(MSG_CLIPBOARD_DATA_IMAGE) window=0x1234 untrusted_len=72 | TX_IMAGE width=4 height=4 payload_bytes=64
  paste stderr: secure paste: image 4x4
  received_bytes: 64 vault_image_leaked: None vault_image_received: True dom0_text_received: None
```

</details>

## Not covered

- A booted Qubes OS R4.4 dom0 or GuiVM, including a real dom0 text copy followed by a paste.
- A real window manager and GUI agent in the target qube.
- A source value longer than 254 bytes, which `read_clipboard_source_vm()` truncates to its buffer limit. The length check still rejects it because `metadata.vmname` holds at most 31 characters.

## Files

| File | What it is |
|---|---|
| Patch file | The single commit against `04fa479dd3b6` |
| [guid-r2-gcc-syntax.log](guid-r2-gcc-syntax.log) | Compiler syntax check |
| [guid-r2-t1t9-o0.log](guid-r2-t1t9-o0.log) | Sanitizer harness at `-O0` |
| [guid-r2-t1t9-o2.log](guid-r2-t1t9-o2.log) | Sanitizer harness at `-O2` |
| [e2e-before.log](e2e-before.log) | Paste-path scenarios on the unmodified base |
| [e2e-after.log](e2e-after.log) | Paste-path scenarios after the fix |
| [code-review-r2.md](code-review-r2.md) | Independent cross-family review |

The patch is [0001-xside-check-clipboard-image-source-against-metadata.patch](0001-xside-check-clipboard-image-source-against-metadata.patch).

<details><summary>Models used</summary>

| Step | Model |
|---|---|
| Code | Claude Sonnet 5.6 |
| Verification | Claude Sonnet 5.6 |
| Code review | Gemini 4 Neon |
| Prose review | Gemini 4 Neon |
| Text | Claude Sonnet 5.6 and Claude Sonnet 5.5 |

</details>

Written with AI assistance: code written by Claude Sonnet 5.6, text written by Claude Sonnet 5.6 and Claude Sonnet 5.5, reviewed by Gemini 4 Neon, without manual checks by hand.
