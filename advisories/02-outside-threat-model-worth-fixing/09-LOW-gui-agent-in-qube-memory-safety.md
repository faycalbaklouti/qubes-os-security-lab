# GUI agent: an app inside a qube can corrupt memory in that qube's root-owned display helper

An ordinary app inside a Linux qube can make that qube's GUI agent, which runs as root, read or write outside its buffers. The memory bugs matter mainly if you removed passwordless root from a qube and rely on the difference between a normal user and root inside it. One further bug lets an app bypass the automatic clipboard wipe, if you switched that wipe on.

These bugs are not security vulnerabilities under the Qubes threat model, because everything stays inside one qube. Qubes OS treats a qube as a single security domain, and in standard templates any app can already become root without a password. The bugs are still worth fixing because the agent runs as root on input from ordinary apps.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW |
| Threat model | Outside. The effects stay inside one qube. |
| Shown by | AddressSanitizer and UBSan test harnesses around the real source, plus pytest. Not reproduced on a live Qubes OS system. |
| Upstream | Not sent |
| Fix | A patch in this repository. Review points are still open. |

## Plain-English summary

In Linux qubes that run the Qubes GUI agent, a helper called `qubes-gui` runs as root and forwards windows to dom0. The helper reads window properties that any app in the same qube can set, and it trusts their size and format too much. An ordinary app in the qube can make this root helper read or write outside its buffers. A qube cannot use these bugs to attack dom0 or another qube.

## Am I affected?

Every Linux qube with the GUI agent runs this helper, so you don't need to check anything for the memory bugs.

The clipboard-wipe bug only applies if you switched the wipe on. In the qube:

```bash
test -e /run/qubes-service/gui-agent-clipboard-wipe && echo "clipboard wipe is enabled"
```

## <a name="who-is-affected"></a>Affected versions

The audit found the bugs in upstream `main` at commit `2ff799a`, version 4.4.2. That was still the latest commit of `main` on 15 December 2026. The updated test template has `qubes-gui-agent-4.3.21-1.fc44` installed. Its source tag has the same code, as the second review pass found, but the package binary itself was not tested.

## What goes wrong

### Stack overflow when the helper reads a window's state list

A property declared with 8-bit items yields up to 40 entries, and the helper copies them into space for 12. The review confirmed it. The bytes written come from neighboring heap memory and are not chosen by the attacker. Templates built with stack protection abort instead. Nobody showed privilege escalation, and the overflow stays inside one qube. Rating: LOW.

### Property format not checked at four other places

The review confirmed out-of-bounds reads. Only one of them can crash the helper, and the crash stays inside the qube. Rating: LOW.

### The automatic clipboard wipe can be bypassed

An app that asks for the clipboard with a zero timestamp bypasses the wipe. The review confirmed it. The wipe is an opt-in feature (the `gui-agent-clipboard-wipe` service), not a default.

### Crash if the clipboard is requested before the first paste

The review confirmed it. The helper crashes inside the affected qube only. Rating: LOW.

### Length wrap in an incoming clipboard message

The review downgraded this one. The sender is the trusted GUI daemon in dom0, so the fix is hardening only.

### Use-after-free in the PipeWire module when it unloads

The review confirmed it, but no attacker can trigger the unload. Rating: LOW.

## Fix and how it was tested

The fix is [`patches/qubes-gui-agent-linux.patch`](../../patches/qubes-gui-agent-linux.patch) (commit `2b814c9`, 14 files). It checks type and format before using a property and sizes the state list correctly. It also guards the empty clipboard, uses a monotonic clock for the wipe timer, and cleans up the PipeWire module on unload.

The first version of the fix is commit `bda9677`. It passes 49 C checks under the sanitizers, and its pytest cases go from 9 failing to 11 passing ([`patches/gui-agent-evidence.md`](../../patches/gui-agent-evidence.md)). The published patch is a later revision. No test run of that revision, `2b814c9`, is recorded: the third review and a cross-component review read it from source.

The patch was not sent upstream. Everything stays inside one qube, where apps can already become root, and the patch is a 14-file commit with open review points. The only pull request of this audit in that repository is a performance change, [qubes-gui-agent-linux#280](https://github.com/QubesOS/qubes-gui-agent-linux/pull/280). The reasons for every unsent patch are in [unsent patches, 12 Dec](../../docs/not-sent-accounting-2026-12-12.md#3-f-per-patch-status-for-advisories-that-share-a-repository-with-a-submission).

### Open review points

The third review left four points open.

The patch also changes two unrelated behaviors. The helper now advertises one more window state (`_NET_WM_STATE_HIDDEN`), and a code branch that was dead before is switched on.

An oversized clipboard message now makes the helper exit. The review recommends reading and ignoring it instead, because the sender has no size cap.

One new check is stricter than it needs to be. For the list of clipboard formats the patch also requires a specific property type, where checking the item size is enough.

One 71 KB commit with more than 15 fixes is not minimal.

## Technical details

| Item | Location |
|---|---|
| State list overflow | `gui-agent/vmside.c:2684-2711`, `handle_window_flags()`, `Atom[12]` |
| Clipboard wipe | `gui-agent/vmside.c:1500-1503, 1579`, opt-in check at line 3013 |
| PipeWire module | `pipewire/qubes-pw-module.c` |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether any of these bugs lets a qube take over the instruction pointer (`RIP`) of a program on the other side of a qube boundary. It observed no such control for the Fedora builds that Qubes OS 4.3.2 ships, before the fix, and none in any test case with the fix (`PC_CONTROLLED = 0`). The check covers the bugs on this page together with related GUI-daemon, audio and notification bugs. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check found for each bug, the proof files and the command to re-run it</summary>

`qubes-guid -p` (`#11330a`) is a local command-line flag only (`Class B`, `0` guest reachability).

`#11330b` crosses the qube boundary. `handle_clipboard_data(0xFFFFFFFF)` faults on an unmapped `+4 GiB` data store in `.text` (`PC_CONTROLLED = 0`). `handle_window_flags` writes at most one X11 `Atom` integer into 16-byte stack alignment padding, 8 bytes below `%fs:0x28` (`PC_CONTROLLED = 0`).

The state-list overflow on this page stays inside one qube (`09-LOW`, `act_fmt == 8`). The `-fstack-protector-strong` option of Fedora builds stops it in `__stack_chk_fail` before `leave` or `ret` (`SIGABRT`, `PC_CONTROLLED = 0`). That includes two-frame `RBP`-pivot attempts (`M1`, [Proof 17a](../../verification/pc-control-proofs/proofs/lane-17-obscure-m1-m3-m4a-m7-userspace-abi.md)).

`pacat-simple-vchan` (`#11330c`) hits a deterministic `pa_assert` (`SIGABRT`). `qubes-notification-proxy` is Rust with `#![forbid(unsafe_code)]`, and it unwinds. The `pipewire-qubes` use-after-free of `qdb_watch_source` on unload is local teardown inside one qube only (`Class B`).

The proof index files this result as Class A1 / B / C. Before the fix there is `0` cross-boundary `PC` control under `-fstack-protector-strong -fcf-protection=full`, the options of Fedora builds. With the fix compiled in (`-DFIX_APPLIED`), all subtests exit `0`, even under `-fno-stack-protector`, and `PC_CONTROLLED = 0` across all cases.

The proof is [`lane-10-11330-gui-agent-pacat-pw.md`](../../verification/pc-control-proofs/proofs/lane-10-11330-gui-agent-pacat-pw.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-10-11330-gui-agent-pacat-pw.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-10-11330-gui-agent-pacat-pw/tests/run_test.py
```

</details>

## Corrections to this page

Earlier versions of this page carried HIGH and MEDIUM labels. Review reduced them to LOW.

An earlier claim that Qubes OS R4.2 is affected was never checked and has been removed.

An earlier claim was wrong: that the PipeWire bug means "audio sent to the wrong qube". The unset value means dom0, which is the safe default.

On 12 December 2026 the upstream status of the patch was added.

## Review records

<details>
<summary>The reviews and the first-pass audit notes (links)</summary>

The third review covers this page: [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md), section 1 and section 4 item 5. The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked every item under "Advisory 02" against tag `v4.3.21`. It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes, written before the review: [`audit/phase1/gui-agent.md`](../../audit/phase1/gui-agent.md).

</details>

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and GPT 6.2 Astra, text by Claude Fable 5.2 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
