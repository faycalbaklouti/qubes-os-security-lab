# U2F proxy and USB proxy: a "disable" switch that is ignored, and several robustness bugs

Creating both "disable" files for the security-key proxy switches off only one of its two protocols, and malformed requests can interrupt the proxy. To switch the key proxy off for a qube, use dom0 policy instead of the files, as [Immediate workaround](#immediate-workaround) describes.

These bugs are not security vulnerabilities under the Qubes threat model. The memory bug needs an attacker already running in the same qube. The ignored switch only matters in an undocumented setup, and dom0 policy remains the real control. One of the two reviewers placed the ignored switch inside the threat model, at LOW to MEDIUM, and the other outside it at LOW. The bugs are still worth fixing because a switch named "disable" should disable, and a proxy for security keys should handle malformed input cleanly.

| Status | 15 December 2026 |
|---|---|
| Severity | LOW |
| Threat model | Outside. The reviewers disagree slightly on the ignored switch. |
| Shown by | pytest: 14 tests fail before the U2F fix and 92 pass after. Not reproduced on a live Qubes OS system. |
| Upstream | Not sent |
| Fix | Two patches in this repository. The fix for the ignored switch has not been re-verified. |
| Workaround | Use dom0 policy to switch the proxy off |

## Plain-English summary

Qubes OS can forward a USB security key from `sys-usb` to other qubes without giving them the whole USB device. Four things are wrong in that key proxy. Two more are in the USB proxy: one of them makes the USB device list in dom0 show the wrong text for device names.

## Am I affected?

For the ignored switch, in `sys-usb`:

```bash
ls /etc/qubes/ctap[12]-disable /usr/local/etc/qubes/ctap[12]-disable 2>/dev/null
```

If files for both protocols are listed, you are affected: CTAP2 is still enabled.

## Immediate workaround

To switch the key proxy off for a qube, do it in dom0 policy rather than with the files. That is the control Qubes OS enforces. qrexec policy has no wildcard inside a service name, so write one `deny` rule for each of the four services below. Put them in a file that comes before the other policy files, for example `/etc/qubes/policy.d/30-user.policy`, with `<QUBE>` replaced by the name of the qube:

```text
u2f.Register * <QUBE> @anyvm deny
u2f.Authenticate * <QUBE> @anyvm deny
ctap.GetInfo * <QUBE> @anyvm deny
ctap.ClientPin * <QUBE> @anyvm deny
```

These four rules were checked with the real qrexec policy parser: they refused the named qube and left the access of the other test qubes unchanged. A rule for `u2f.*` is a syntax error, and the parser rejects the whole file.

## Who is affected

The audit found the bugs at these commits:

| Component | Audited commit |
|---|---|
| `qubes-app-u2f` | `c3e581b` |
| `qubes-app-linux-usb-proxy` | `e15ab90` |

The dom0 of the updated test system had `qubes-usb-proxy-dom0-4.3.6-1.fc41` installed.

## What goes wrong

### Disabling both key protocols only disables one

If you create both `ctap1-disable` and `ctap2-disable` in the USB qube to switch the proxy off completely, the newer protocol (CTAP2) stays on. The review confirmed it. Having both files is not a documented setup, and dom0 policy is what really decides who may use the key. Rating: LOW.

### Out-of-bounds read in the proxy inside the client qube

A report shorter than 64 bytes makes the proxy read memory before its buffer. The attacker must already be a process in the same qube with access to the key device. The test consistently exposed 4 bytes. Rating: LOW.

### A malformed first packet can block a channel

The list of channels also had no limit. The review confirmed both. They affect the same qube only. Rating: LOW.

### Malformed replies from `sys-usb` raise unhandled errors in the client

The review confirmed this from the patch context. Rating: LOW.

### dom0 shows the serial number of a USB device where its name should be

The review confirmed it. `sys-usb` controls both strings anyway, so nothing new can be spoofed.

### Two shell scripts ignore a failed lookup

The review confirmed it. Rating: LOW.

## Fix and how it was tested

The recorded testing is in [`patches/u2f-usb-evidence.md`](../../patches/u2f-usb-evidence.md).

[`qubes-app-u2f.patch`](../../patches/qubes-app-u2f.patch) is commit `6199b24`. 14 new tests fail before it, and the full suite of 92 passes after.

[`qubes-app-linux-usb-proxy.patch`](../../patches/qubes-app-linux-usb-proxy.patch) is commit `0f20afc`. The recorded testing is for its first version (`01acd24`): 18 unit tests pass.

Neither patch was sent upstream.

### Verified successors (5 December 2026)

The USB-proxy commit is commit 1/2 of [`p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch). That file is self-contained and verified with strict `git am`, and the commit has an identical `git patch-id`. For `release4.3`, use the [`s6` patch](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43.patch) and then the [`p5` patch](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43.patch) for that branch.

For U2F, [`p5-ipc-userspace/qubes-app-u2f-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-u2f-main.patch) covers the CTAPHID channel handling. It sits on top of two other verified U2F patch sets, and its reviews are listed under Review records.

The fix for the ignored `ctap2-disable` switch exists **only** in the older `qubes-app-u2f.patch`. None of the newer verified U2F patches has a `ctap*-disable` hunk, and the older patch has not been re-verified on top of them.

### Open review points

The second review found that the first version of the USB patch made the "wait until attached" loop finish too early. The published patch is the reworked version, and the third review found no regression in it.

U2F: when the new limit of 128 channels is reached, the oldest channel is dropped even if it is in use. The review recommends dropping the least recently used one.

U2F: a first packet that announces more data and is never followed up still blocks its channel. Some checks on data from `sys-usb` are still plain assertions.

USB: one line in `usb-export` that was listed in the audit is not patched.

## Technical details

The ignored switch is at `qubesctap/protocol.py:157-163` (`elif` instead of `if`).

The out-of-bounds read is at `qubesctap/client/hidemu.py:178-180`.

The name and serial mix-up is at `qubesusbproxy/core3ext.py:311-312`.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

A separate check asked whether untrusted input from another qube could take over the instruction pointer (`RIP`) of a program, or reach hidden shell or delegate code execution. No tested case did, before or after the fix (`PC_CONTROLLED = 0`). The fold lists the components it covered. Findings in other components were not part of it. The check consists of standalone test harnesses and static analysis of the code and binaries. No live Qubes OS test was run for it.

<details>
<summary>What the check covered, the proof files and the command to re-run it</summary>

The check covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM.

`elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC). It found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. All 24 shell scripts have `0` `eval` calls.

In the mechanism suite `M9`/`M10` ([Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md)), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect. Neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs.

`22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proof index files this result as Class A1 / Class A2. It counts `0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts and `0` dynamic-code sinks across 249 Python files / 91,373 LOC, with `PC_CONTROLLED = 0` before and after the fix.

The proof is [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with its [JSON verdict](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The classes and the mechanism matrix `M1` to `M12` are explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [Trace 46](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

An earlier MEDIUM label was reduced to LOW by review.

An earlier claim that the out-of-bounds read could echo back more than 4 bytes was overstated.

An earlier claim about Qubes OS R4.2 was never checked and has been removed.

On 15 December 2026 the workaround was corrected. It told you to add `deny` rules for `u2f.*` and `ctap.*`, which qrexec policy cannot express: such a rule is a syntax error. The workaround now names each service.

## Review records

<details>
<summary>The three reviews and the first-pass audit notes (links)</summary>

The three reviews, by two reviewers, all cover this page: [`verification/01`](../../verification/01-fable-5-2-adversarial-qsb-review.md), [`verification/02`](../../verification/02-gemini-4-carbon-c-boundary-review.md) and [`verification/03`](../../verification/03-fable-5-2-adversarial-did-and-vpn-review.md).

The newer U2F patch was reviewed by Fable and Gemini. It sits on top of the `h07` and `s6` patch sets; none of `h07`, `s6` or `p5` has a `ctap*-disable` hunk.

The second-pass sweep of this folder, [`k9-fable.md`](../../verification/adversarial-review/second-pass/k9-fable.md), re-checked this page under "Advisory 06". It ran on Claude Opus 5.5 after Claude Fable 5.2 refused.

Original first-pass audit notes: [`audit/phase2/usb-u2f.md`](../../audit/phase2/usb-u2f.md).

</details>

Models used: review by Claude Fable 5.2, Claude Opus 5.5 and Gemini 4 Carbon, text by Claude Fable 5.2, Claude Fable 5.1 and Claude Opus 5.5, text review by GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon and Claude Opus 5.5.
