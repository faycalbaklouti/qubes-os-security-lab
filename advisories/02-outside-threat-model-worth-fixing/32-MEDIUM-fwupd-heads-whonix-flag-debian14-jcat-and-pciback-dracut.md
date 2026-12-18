# <a name="fwupd-qubes---whonix-flag-drop--debian-14-jcat-sync-early-boot-qubes-pcibacksh-multi-arg-drop-and-qubes-input-proxy-hardening-non-qsb"></a>Heads downloads that skipped Tor, PCI devices left in dom0 by a repeated boot option, and input-proxy fixes

The Heads updater ignored your request to use Tor for the archive. Repeating the PCI boot option leaves all but the last group of devices attached to dom0. The Tor fix is merged upstream. Combine repeated `rd.qubes.hide_pci=` options into [one comma-separated list](#am-i-affected--immediate-workarounds).

None of these is a security vulnerability under the Qubes threat model as shown, and none was shown to be triggered from a qube. The Heads leak needs a Heads release on LVFS, and today's production stable and testing feeds (`4,526` and `938` components) contain no `heads.*` entries.  The input-proxy items need a non-default option, concern the fuzzer, or concern locale-dependent filtering in two helper scripts.

They are still worth fixing. The Heads leak overrides the user's anonymity choice. Maintainers labelled it `privacy` and `P: major`. The PCI item silently leaves devices in dom0 that the user meant to keep out of it.

| Status | 18 December 2026 |
|---|---|
| Severity | MEDIUM and LOW, defence in depth and correctness |
| Threat model | Outside the QSB bar. |
| Shown by | A lab-assisted live test for the Heads leak, a dom0 reboot in a KVM virtual machine and dom0's shipped script on a synthetic sysfs for the PCI item, and container and sanitizer tests |
| Upstream | Heads leak fixed and merged. PCI item: issue and pull request open. The rest not sent. |
| Fix | Patches in this repository, two of them merged upstream |
| Workaround | One comma-separated `rd.qubes.hide_pci=` option |

## <a name="verified-findings--explicit-retractions"></a>What goes wrong

### Heads firmware downloads bypassed Tor

When you ran `qubes-fwupdmgr update-heads --whonix`, the tool got the metadata over Tor but downloaded the Heads firmware `.cab` archive through dom0's default update qube, `sys-firewall`. Its second step never received `--whonix`.

A lab-assisted live test on Qubes OS 4.3.2 saw `10` clearnet packets on `sys-net` before the fix and `0` after ([Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt)). The test stubbed `_download_metadata`, `_get_hwids` and `_copy_heads_firmware` to point the real download code at a lab HTTP URL.

### Debian builds omit ten VM patches

Debian builds (`bookworm`, `trixie`, `forky`) list only `0001` in `debian-pkg/debian/patches/series`, omitting `0002`–`0011`. Debian 12, Debian 13 and Whonix (`jcat` `0.2.3`) did **not** crash in Qubes VM and Debian 12/13 container tests against live LVFS. See [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt).

Qubes 4.3 ships no Debian 14 template. In container tests, only a user-upgraded Debian 14 update qube with `jcat` `0.2.5` crashed with `FileNotFoundError` before the fix and passed afterwards.

### More fwupd hardening

The same patch adds:

- swapped RSA/PQ PKCS#7 (`Kind == 3`) signature verification
- `0755` permissions for dom0's cache and `/boot/updates` (`umask(0o022)`)
- mandatory SHA-256 verification of cached archives
- validation of the `version` in the `FwupdHeads` XML
- support for `cdn.fwupd.org` and `fwupd.org` as `--url=` prefixes
- validation of the update qube name against Qubes naming rules

### A repeated `rd.qubes.hide_pci=` option leaves devices in dom0

At boot, `qubes-pciback.sh` reads the option with dracut's single-value `getarg`. With `rd.qubes.hide_pci=00:14.0 rd.qubes.hide_pci=02:00.0` on the kernel command line, the script silently skips `00:14.0` ([Trace 37](../../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt) part [1]). The device stays bound to dom0's driver instead of `pciback`, breaking isolation from dom0.

The unbind/bind loop disables `set -e`, silently ignoring failed writes on all but the last device.

### Input proxy and fuzzer bugs

With the non-default `--name` option, the input proxy receiver frees a string it never allocated. Its OSS-Fuzz harness never reset the `getopt` state, so every input after the first skipped the mouse, keyboard and tablet options. Uevent filtering in two helper scripts depended on the locale.

<details>
<summary>Files, functions and exact mechanisms</summary>

Heads download: `QubesFwupdmgr.heads_update()` (`qubes_fwupdmgr.py:576`) calls `self._download_firmware_updates(self.heads_update_url, self.heads_update_sha)` without `whonix=whonix`, overwriting `self.updatevm = "sys-whonix"` with the default dom0 `updatevm` (`sys-firewall`).  The live test used a `sed` equivalent of `0012`+`0013` and a stubbed `HEADS_XML`, and a live LVFS `refresh` passed on `debian-13-xfce` and `sys-whonix`.

PCI hiding: `dracut/modules.d/90qubes-pciback/qubes-pciback.sh:55,66,75-95`. `manual_pcidevs=$(getarg rd.qubes.hide_pci)` and `dom0_usb=$(getarg rd.qubes.dom0_usb)` call dracut's single-value `getarg` instead of `getargs`, so only the last of several options with the same name counts. Wrapping the unbind/bind loop in `( set -e ... ) || { ... die ... }` disables `set -e` throughout the subshell in POSIX sh and Bash.

Input proxy: `src/input-proxy-receiver.c:545,618` assigns `opt->name = optarg` without `strdup()` and calls `free(opt.name)` on exit (ASan invalid `free()` on `--name`, non-default). The OSS-Fuzz harness (`input-proxy-receiver_fuzzer.c`) omitted `optind = 0` before `getopt_long()`. That skipped `--mouse`/`--keyboard`/`--tablet` (`EV_REL`/`EV_ABS`) on every input after #1, and risked dangling-`argv` reads after clustered short options. The fix raised coverage from `110` to `304` edges on Fedora 41, and to `276` on Fedora 44. The uevent sanitization in `input-proxy-arg` and `qubes-input-sender` now uses `LC_ALL=C` `[A-Za-z0-9_.-]`.

</details>

## <a name="am-i-affected--immediate-workarounds"></a>Am I affected?

Run these read-only checks:

```bash
# 1. In dom0 (check for repeated rd.qubes.hide_pci= flags & unpatched heads_update):
tr ' ' '\n' < /proc/cmdline | grep '^rd\.qubes\.hide_pci='
grep -n '_download_firmware_updates(self.heads_update_url' /usr/lib/python3.*/site-packages/qubes_fwupdmgr.py 2>/dev/null || true

# 2. In a Debian UpdateVM (check whether upgraded to Debian 14 jcat 0.2.5 without patch 0009):
dpkg-query -W fwupd-qubes-vm jcat 2>/dev/null
grep -c 'paths_already_done' /usr/share/fwupd/qubes_fwupdmgr.py 2>/dev/null || true
```

Multiple lines from the first command mean the PCI bug affects you. If the second command prints a line, the installed tool still has the Heads leak: the fixed version splits that call over several lines and adds `whonix=whonix`. In a Debian update qube, `jcat` `0.2.5` and a count of `0` from the last command mean patch `0009` is missing.

## Workarounds

If several `rd.qubes.hide_pci=` lines appear:

1. Combine all PCI BDFs into a **single comma-separated** option in `/etc/default/grub`, such as `rd.qubes.hide_pci=00:14.0,02:00.0`.
2. Regenerate the GRUB configuration and the initramfs (`dracut -f`), then reboot.
3. In dom0, check with `lspci -k` that every hidden device lists `Kernel driver in use: pciback`.

Before the fix, if you use custom `--url=` Heads metadata over Tor:

1. Run `qubes-prefs updatevm sys-whonix` during the `qubes-fwupdmgr` run. Check that `qubes-prefs updatevm` prints `sys-whonix`.
2. Restore your previous `updatevm`.

## Fix and how it was tested

The patches are [`fwupd-contrib-qubes-2.0.16-3.patch`](../../patches/verified/frontiers/fwupd-contrib-qubes-2.0.16-3.patch) and [`qubes-fwupd-main.patch`](../../patches/verified/frontiers/qubes-fwupd-main.patch) for fwupd, [`qubes-core-admin-linux-pciback-main.patch`](../../patches/verified/frontiers/qubes-core-admin-linux-pciback-main.patch) with [`r43`](../../patches/verified/frontiers/qubes-core-admin-linux-pciback-r43.patch) for the PCI item, and [`qubes-app-linux-input-proxy-main.patch`](../../patches/verified/frontiers/qubes-app-linux-input-proxy-main.patch) for the input proxy.

Tests covered `fwupd-qubes-dom0-2.0.16-3.fc41` in dom0, and `fwupd-qubes-vm` as `2.0.16-3.fc44`, `2.0.16-3+deb13u1` live in `debian-13-xfce`, `2.0.16-2+deb13u1` live in `sys-whonix` and the Qubes apt `forky` `2.0.16-3+deb14u1` in a container. Also tested: `qubes-core-dom0-linux-4.3.26-1.fc41` and `qubes-input-proxy-1.0.47-1.fc41`.

 Lab-assisted live runs are [Trace 36](../../traces/36-live-fwupd-whonix-clearnet-leak-and-jcat.txt) for the Heads leak and [Trace 37](../../traces/37-live-dom0-qubes-pciback-multi-hide-pci-and-vmd.txt) part [1] for the PCI item, where dom0's shipped `qubes-pciback.sh` on a fake sysfs skips `00:14.0` when the option is repeated. The final patch superseded the inline prototype in Trace 37, parts [2] and [3]. On 12 December 2026 a Qubes OS 4.3.2 dom0 in a KVM virtual machine rebooted with `rd.qubes.hide_pci=00:1f.2 rd.qubes.hide_pci=00:1f.3`. With the stock package, `00:1f.2` stayed on `ahci`. With pull request #251 it was bound to `pciback` ([proof][proof251]).

Container and sanitizer tests are `45/45` Python fwupd tests with Debian 12, 13 and 14 live-LVFS container checks, `53/53` shell tests of `pciback` on `dracut` 103 and 108, and for the input proxy `12/12` GCC and Clang `-Wall -Wextra -Werror` ASan/UBSan/LSan C tests and `23/23` script tests ([build summary](../../verification/verified-patches/frontiers/build-fwupd-input-pciback-SUMMARY.md)).

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| Heads leak | Fixed. [qubes-fwupd#12][fwupd12] was merged on 10 December 2026 and [fwupd/fwupd#11575][fwupd11575] ("qubes: Download the Heads update over Tor with --whonix") on 11 December 2026. [qubes-issues#11360][i11360] is closed, and its labels show the fixed package in the R4.3 stable repositories. |
| PCI item | [qubes-issues#11359][i11359] and the PGP-signed pull request [qubes-core-admin-linux#251][pr251] are open. Maintainers labelled the issue `P: default`. The pull request covers the repeated option only. This repository's patch also checks every unbind and bind write, and parses device IDs strictly. |
| Debian patch series and other fwupd hardening | The [submission manifest][manifest] counts the fwupd patch as already reported through fwupd/fwupd#11575, which carries the Heads fix. It records no separate report of the Debian series or the other hardening. |
| Input proxy | Not sent: no gain beyond the documented design, and it overlaps `qubes-app-linux-input-proxy#43` |

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Before and after the fix, no tested input from an untrusted qube took over the instruction pointer (`RIP`) or triggered hidden shell or delegate code execution (`PC_CONTROLLED = 0`). Standalone harnesses and static analysis covered fwupd, jcat, `qubes-pciback.sh` and the input proxy, among others.

<details>
<summary>Results, proofs and rerun commands</summary>

The first proof, `lane-11-11322-qubesdb-unpacker-p5`, is Class A1 / Class B: `0` dynamic indirect calls across 13 compiled `.o` objects, and `72/72` runs with `PC_CONTROLLED = 0` before and after. In it, `#11322` only copied 35–45 unzeroed stack and padding bytes out of a fixed 72-byte `struct qdb_hdr`, a read-only disclosure with zero memory write. The unpacker, UTF-8, GPT, `parse_socket_ident`, `input-proxy` and `#![forbid(unsafe_code)]` `qubes-rpm-oxide` bugs never diverted `RIP` in the tests.

`elf_cfg_check.py` across `qubesdb-daemon`, `libqubesdb.so` and 15 compiled `.o` objects found `0` dynamic indirect calls in `qdb-client.o`, `db-cmds.o`, `unpack.o`, `qfile-unpacker.o`, `qfile-dom0-unpacker.o`, `unicode.o`, `gptfixer.o`, `input-proxy-{sender,receiver}.o` and `qrexec-agent.o`. The mechanism suites ([Proof 17c](../../verification/pc-control-proofs/proofs/lane-17-obscure-m2-m8-format-signext.md) `M2`/`M8`, [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) `M9`/`M11`) confirm `0` `%n` format strings, `AT_SECURE=1` `LD_PRELOAD` scrubbing, and `O_CREAT | O_EXCL | O_NOFOLLOW` rejection of `.bashrc` and `/proc/self/mem` symlinks (`72/72` `pc_guard` runs with `PC_CONTROLLED = 0`).

The second proof, `lane-15-qrexec-u2f-gpg2-frontiers`, is Class A1 / Class A2. It covers `qrexec` policy, U2F/CTAP, the USB proxy, Split-GPG2 and `gpg-sign`, `fwupd`/`jcat`, `qubes-pciback.sh`, `split-ssh`, the PDF and image converters, `qubes-manager`, opt-in YubiKey PAM (`bin/yk-auth`) and Salt/Ansible/AEM. `elf_cfg_check.py --assert-zero-indirect-calls` found `0` dynamic indirect calls or jumps across all 11 C boundary functions (`qubes-gpg-signer`, `libjcat`, `input-proxy`, `parse_socket_ident`, `qfile-dom0-unpacker`, `tpm_pcr_extend`).

`py_ast_boundary_check.py` scanned 249 Python files (`91,373` LOC) and found `0` `eval`/`exec`/`pickle` and `0` `CFUNCTYPE` callbacks. None of the 24 shell scripts calls `eval`. In [Proof 17d](../../verification/pc-control-proofs/proofs/lane-17-obscure-m9-m10-m11-env-delegates-fs.md) (`M9`/`M10`), none of the tested Shellshock, `LD_PRELOAD` or GraphicsMagick `msl:`, `ephemeral:` and `-write` inputs had an effect, and neither did the tested `-oProxyCommand=`, `--checkpoint-action=` and Qt/GTK markup-link inputs. `22/22` `pytest` and `8/8` C `pc_guard` suites pass with `PC_CONTROLLED = 0`.

The proofs are [`lane-11-11322-qubesdb-unpacker-p5.md`](../../verification/pc-control-proofs/proofs/lane-11-11322-qubesdb-unpacker-p5.md) and [`lane-15-qrexec-u2f-gpg2-frontiers.md`](../../verification/pc-control-proofs/proofs/lane-15-qrexec-u2f-gpg2-frontiers.md), with their JSON verdicts [`lane-11-11322-qubesdb-unpacker-p5.json`](../../verification/pc-control-proofs/verdicts/lane-11-11322-qubesdb-unpacker-p5.json) and [`lane-15-qrexec-u2f-gpg2-frontiers.json`](../../verification/pc-control-proofs/verdicts/lane-15-qrexec-u2f-gpg2-frontiers.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To rerun both checks from a clone:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```

</details>

## Corrections to this page

Only a user-upgraded Debian 14 update qube crashed in container tests. Debian 12, 13 and Whonix didn't.

**Retraction on 5-digit Intel VMD (`10000:`) segments:** Linux `drivers/xen/xen-pciback/pci_stub.c` caps PCI segments at `0xffff` on its own, as a 16-bit Xen PCI op. So parsing 5-digit segments, including the prototype in part [2] of Trace 37, has **no passthrough or security impact**.

## Review records

<details>
<summary>Finding IDs and hostile reviews</summary>

The finding IDs are `FWUPD-01`..`04` (the Heads leak, the Debian patches and the hardening), `DOM0-06` (the PCI item) and `INPUT-01`..`04` (the input proxy).

Three hostile reviews found that none of these defects meets the QSB bar for a default installation: [`01-opus`](../../verification/verified-patches/frontiers/01-opus-hostile-verdict-lanes-1-2-3.md), [`02-opus`](../../verification/verified-patches/frontiers/02-opus-hostile-verdict-lanes-5-6.md) and [`11-opus`](../../verification/verified-patches/frontiers/11-opus-hostile-review-qmgr-and-advisories-32-36.md). The patch reviews are [`06-gemini`](../../verification/verified-patches/frontiers/06-gemini-hostile-review-fwupd-input-pciback.md) (round 1) and [`09-gemini`](../../verification/verified-patches/frontiers/09-gemini-hostile-review-round2-v2.md), the round-2 `PASS` on all 5 patch series. The `claude-fable-5-2` review was unavailable.

</details>

[fwupd12]: https://github.com/QubesOS/qubes-fwupd/pull/12
[proof251]: ../../proofs/QubesOS__qubes-core-admin-linux__251-repeated-hide-pci/README.md
[fwupd11575]: https://github.com/fwupd/fwupd/pull/11575
[i11360]: https://github.com/QubesOS/qubes-issues/issues/11360
[i11359]: https://github.com/QubesOS/qubes-issues/issues/11359
[pr251]: https://github.com/QubesOS/qubes-core-admin-linux/pull/251
[manifest]: ../../docs/audit-completion-and-submission-manifest-2026-12-11.md

Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon and Claude Opus 5.5, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra.