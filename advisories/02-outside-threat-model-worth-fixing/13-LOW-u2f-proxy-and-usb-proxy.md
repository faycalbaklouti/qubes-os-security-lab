# U2F proxy and USB proxy: a "disable" switch that is ignored, and several robustness bugs

| | |
|---|---|
| **Severity** | LOW. An earlier MEDIUM label was reduced by review. |
| **Why this is not a security bulletin** | The memory bug needs an attacker already running in the same qube. The ignored switch only matters in an undocumented setup, and dom0 policy remains the real control. |
| **How it was proven** | pytest: 14 tests fail before the U2F fix and 92 pass after. Not reproduced on the live Qubes lab. |
| **Hostile review** | Covered by all three reviews. The two reviewers disagree slightly on the ignored switch: one places it inside the threat model at LOW to MEDIUM, the other at LOW outside it. |
| **Fix** | [`qubes-app-u2f.patch`](../../patches/qubes-app-u2f.patch), [`qubes-app-linux-usb-proxy.patch`](../../patches/qubes-app-linux-usb-proxy.patch). **5 December 2026:** the USB-proxy commit is commit 1/2 of the self-contained, strict-`git am`-verified [`p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-main.patch) (identical `git patch-id`; for `release4.3` use [`s6 …usb-proxy-r43.patch`](../../patches/verified/saturation/s6-ipc-unpacker-usb-auth/qubes-app-linux-usb-proxy-r43.patch) + [`p5 …usb-proxy-r43.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-linux-usb-proxy-r43.patch)). For U2F, [`p5-ipc-userspace/qubes-app-u2f-main.patch`](../../patches/verified/post-saturation/p5-ipc-userspace/qubes-app-u2f-main.patch) (on top of `h07` + `s6`; Fable + Gemini reviewed) covers the CTAPHID channel handling, but the fix for the ignored `ctap2-disable` switch exists **only** in the older `qubes-app-u2f.patch` (no `ctap*-disable` hunk in `h07`, `s6` or `p5`), which has not been re-verified on top of that stack. |

## Plain-English summary

Qubes can forward a USB security key from `sys-usb` to other qubes without giving them the whole USB device. Two small things are wrong in that proxy, and the USB device list in dom0 shows the wrong text for device names.

## What goes wrong

| What | Result of review |
|---|---|
| **Disabling both key protocols only disables one.** If you create both `ctap1-disable` and `ctap2-disable` in `sys-usb` to switch the proxy off completely, the newer protocol (CTAP2) stays on. | Confirmed. Having both files is not a documented setup. dom0 policy is what really decides who may use the key. LOW. |
| **Out-of-bounds read in the proxy inside the client qube.** A report shorter than 64 bytes makes the proxy read memory before its buffer. | The attacker must already be a process in the same qube with access to the key device. What reliably leaks is 4 bytes. An earlier claim that more could be echoed back was overstated. LOW. |
| **A malformed first packet can block a channel**, and the list of channels had no limit. | Confirmed, LOW, same qube only. |
| **Malformed replies from `sys-usb` raise unhandled errors** in the client. | Confirmed from the patch context. LOW. |
| **dom0 shows a USB device's serial number where its name should be.** | Confirmed. `sys-usb` controls both strings anyway, so nothing new can be spoofed. |
| **Two shell scripts ignore a failed lookup.** | Confirmed, LOW. |

## Am I affected?

For the ignored switch, in `sys-usb`:

```bash
ls /etc/qubes/ctap[12]-disable /usr/local/etc/qubes/ctap[12]-disable 2>/dev/null
```

If files for both protocols are listed, you are affected: CTAP2 is still enabled.

## Immediate workaround

To switch the key proxy off for a qube, do it in dom0 policy rather than with the files: add `deny` rules for the `u2f.*` and `ctap.*` services for that qube. That is the control Qubes actually enforces.

## Who is affected

Found in `qubes-app-u2f` at `c3e581b` and `qubes-app-linux-usb-proxy` at `e15ab90`. The updated lab dom0 has `qubes-usb-proxy-dom0-4.3.6-1.fc41` installed. An earlier claim about Qubes R4.2 was never checked and has been removed.

## Fix and how it was tested

| Patch | Commit | Recorded testing ([`patches/u2f-usb-evidence.md`](../../patches/u2f-usb-evidence.md)) |
|---|---|---|
| [`qubes-app-u2f.patch`](../../patches/qubes-app-u2f.patch) | `6199b24` | 14 new tests fail before; the full suite of 92 passes after |
| [`qubes-app-linux-usb-proxy.patch`](../../patches/qubes-app-linux-usb-proxy.patch) | `0f20afc` | Recorded for the first version (`01acd24`): 18 unit tests pass |

Open points from the reviews:

- The second review found that the first version of the USB patch made the "wait until attached" loop finish too early. The published patch is the reworked version, and the third review found no regression in it.
- U2F: when the new limit of 128 channels is reached, the oldest channel is dropped even if it is in use. The review recommends dropping the least recently used one.
- U2F: a first packet that announces more data and is never followed up still blocks its channel, and some checks on data from `sys-usb` are still plain assertions.
- USB: one line in `usb-export` that was listed in the audit is not patched.

## Technical details

| Item | Location |
|---|---|
| Ignored switch | `qubesctap/protocol.py:157-163` (`elif` instead of `if`) |
| Out-of-bounds read | `qubesctap/client/hidemu.py:178-180` |
| Name and serial | `qubesusbproxy/core3ext.py:311-312` |

Original first-pass audit notes: [`audit/phase2/usb-u2f.md`](../../audit/phase2/usb-u2f.md).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class A2 (`0` indirect calls across 11 C boundary functions, `0` `eval` across 24 shell scripts, `0` dynamic-code sinks across 249 Python files / 91,373 LOC; `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: across `qrexec` policy, U2F/CTAP, USB proxy, Split-GPG2/`gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, PDF/image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`), and Salt/Ansible/AEM, untrusted cross-qube inputs cannot hijack `RIP` or trigger hidden shell/delegate code execution. `elf_cfg_check.py --assert-zero-indirect-calls` verified **`0` dynamic indirect calls/jumps** across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`); `py_ast_boundary_check.py` scanned **249 Python files (`91,373` LOC)** (`0` `eval`/`exec`/`pickle`, `0` `CFUNCTYPE` callbacks); all **24 shell scripts** have **`0` `eval` calls**; and obscure-mechanism suite [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`) proved immunity to Shellshock/`LD_PRELOAD`, GraphicsMagick `msl:`/`ephemeral:`/`-write`, `-oProxyCommand=`, `--checkpoint-action=`, and Qt/GTK markup links (`22/22` `pytest` + `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`).
- **Proof artifacts & recorded trace:** [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md) (JSON verdict: [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
  ```

