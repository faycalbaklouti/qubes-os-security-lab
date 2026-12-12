# GUI agent: an app inside a qube can corrupt memory in that qube's root-owned display helper

| | |
|---|---|
| **Severity** | LOW. Earlier HIGH and MEDIUM labels were reduced by review. |
| **Why this is not a security bulletin** | Everything here stays inside one qube. Qubes treats a qube as a single security domain, and in standard templates any app can already become root without a password. |
| **How it was proven** | AddressSanitizer and UBSan test harnesses around the real source, plus pytest. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by the third review ([`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md), section 1 and section 4 item 5). |
| **Fix** | [`patches/qubes-gui-agent-linux.patch`](../../patches/qubes-gui-agent-linux.patch). Review points are still open. |

> **Corrected 12 Dec: upstream status per patch.** Which fixes on this page went upstream, which are in end-to-end tests, and why the others were not sent: [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

## Plain-English summary

Inside every Linux qube, a helper called `qubes-gui` runs as root and forwards windows to dom0. It reads window properties that any app in the same qube can set, and it trusts their size and format too much. An ordinary app in the qube can make this root helper read or write outside its buffers.

This matters mainly if you have removed passwordless root from a qube and rely on the difference between a normal user and root inside it. It does not let a qube attack dom0 or another qube.

## What goes wrong

| What | Result of review |
|---|---|
| **Stack overflow when reading a window's state list.** A property declared with 8-bit items yields up to 40 entries, which are copied into space for 12. | Real. The bytes written come from neighbouring heap memory and are not chosen by the attacker. Templates built with stack protection abort instead. Nobody showed privilege escalation. It stays inside one qube. LOW. |
| **Property format not checked at four other places.** | Real out-of-bounds reads. Only one of them can crash the helper. The qube only hurts itself. LOW. |
| **The automatic clipboard wipe can be bypassed** by an app that asks for the clipboard with a zero timestamp. | Real, but the wipe is an opt-in feature (the `gui-agent-clipboard-wipe` service), not a default. |
| **Crash if the clipboard is requested before the first paste.** | Real. The qube only hurts itself. LOW. |
| **Length wrap in an incoming clipboard message.** | Downgraded. The sender is the trusted GUI daemon in dom0. Hardening only. |
| **Use-after-free in the PipeWire module when it unloads.** | Real, but no attacker can trigger the unload. LOW. An earlier claim of "audio sent to the wrong qube" was wrong: the unset value means dom0, which is the safe default. |

## Who is affected

Found in upstream `main` (commit `2ff799a`, version 4.4.2). The updated lab template has `qubes-gui-agent-4.3.21-1.fc44` installed; that package was not tested. An earlier claim that Qubes R4.2 is affected was never checked and has been removed.

## Am I affected?

The clipboard-wipe item only applies if you switched the wipe on. In the qube:

```bash
test -e /run/qubes-service/gui-agent-clipboard-wipe && echo "clipboard wipe is enabled"
```

For the other items there is nothing to check: every Linux qube runs this helper.

## Fix and how it was tested

[`patches/qubes-gui-agent-linux.patch`](../../patches/qubes-gui-agent-linux.patch) (commit `2b814c9`, 14 files) checks type and format before using a property, sizes the state list correctly, guards the empty clipboard, uses a monotonic clock for the wipe timer, and cleans up the PipeWire module on unload.

[`patches/gui-agent-evidence.md`](../../patches/gui-agent-evidence.md) records the first version of the fix (commit `bda9677`): 49 C checks pass under the sanitizers, and the pytest cases go from 9 failing to 11 passing. The published patch is a later revision.

Open points from the third review:

- Two unrelated behaviour changes ride along: the helper now advertises one more window state (`_NET_WM_STATE_HIDDEN`), and a code branch that was dead before is switched on.
- An oversized clipboard message now makes the helper exit. The review recommends reading and ignoring it instead, because the sender has no size cap.
- One new check is stricter than it needs to be: for the list of clipboard formats it also requires a specific property type, where checking the item size is enough.
- One 71 KB commit with more than 15 fixes is not minimal.

## Technical details

| Item | Location |
|---|---|
| State list overflow | `gui-agent/vmside.c:2684-2711`, `handle_window_flags()`, `Atom[12]` |
| Clipboard wipe | `gui-agent/vmside.c:1500-1503, 1579`; opt-in check at line 3013 |
| PipeWire module | `pipewire/qubes-pw-module.c` |

Original first-pass audit notes: [`audit/phase1/gui-agent.md`](../../audit/phase1/gui-agent.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / B / C (`0` cross-boundary `PC` control pre-fix under Fedora `-fstack-protector-strong -fcf-protection=full`; `PC_CONTROLLED = 0` across all cases post-fix)
- **What the proof shows:** In plain English: none of these GUI-agent, audio, or notification bugs gives cross-qube `PC` control on Qubes OS 4.3.2, and all memory defects are closed post-fix. Specifically: `#11330a` (`qubes-guid -p`) is a local CLI flag only (`Class B`, `0` guest reachability); `#11330b` cross-boundary `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`), and `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding 8 bytes *below* `%fs:0x28` (`PC_CONTROLLED = 0`), while intra-qube `09-LOW` (`act_fmt == 8`) is intercepted before `leave`/`ret` (including two-frame `RBP`-pivot attempts, [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md) `M1`) by Fedora's `-fstack-protector-strong` `__stack_chk_fail` (`SIGABRT`, `PC_CONTROLLED = 0`); `#11330c` (`pacat-simple-vchan`) hits deterministic `pa_assert` `SIGABRT`; `qubes-notification-proxy` uses `#![forbid(unsafe_code)]` Rust unwind; and `pipewire-qubes` `qdb_watch_source` unload UAF is local intra-qube teardown only (`Class B`). Post-fix (`-DFIX_APPLIED`), all subtests exit `0` (even under `-fno-stack-protector`) with `PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md) (JSON verdict: [`lane-10-11330-gui-agent-pacat-pw.json`](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
  ```

