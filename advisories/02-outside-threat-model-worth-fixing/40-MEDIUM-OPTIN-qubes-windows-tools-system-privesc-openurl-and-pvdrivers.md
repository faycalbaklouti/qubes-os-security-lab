# <a name="opt-in-qubes-windows-tools-qwt-local-system-escalation-openurlopeninvm-execution-filtering-and-windows-pv-driver-ringgrant-fixes-non-qsb"></a>Qubes Windows Tools: URLs and files sent to a Windows qube can start programs, any local user can get SYSTEM, and PV-driver fixes

With the optional Qubes Windows Tools, a qube allowed to open URLs or files in a Windows qube can start programs there instead. Any standard Windows user there can also get commands run as `SYSTEM`. A compromised net qube or block backend can trigger bugs in the bundled Windows PV drivers. Until fixed tools are released, set the `qubes.OpenURL` and `qubes.OpenInVM` policies for Windows qubes to `deny` or `ask`, and treat each Windows qube as a single trust level ([Workaround](#workaround)).

This audit reports the URL and file bugs upstream as security issues: [qubes-issues#11363][i11363] and [#11364][i11364] carry the tag `[sec:mid]`. A compromised qube can cross into a Windows qube if qrexec policy allows it to call `qubes.OpenURL` or `qubes.OpenInVM` there.  The default policy asks first, and the prompt shows neither the URL nor the file name. Calls to disposable Windows qubes need no confirmation (`90-default.policy` lines 48 and 52). On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0-1 in Windows 11, live tests showed that both services can start programs.

These findings fall outside the QSB bar because the tools are opt-in and the PV-driver bugs weren't tested in a running Windows qube. Two of those cross into the Windows qube's kernel: a compromised net qube can make it read out of bounds and crash, and a block backend can keep access to its memory. The `SYSTEM` escalation stays inside one Windows qube, which the Qubes threat model doesn't count as a boundary, and the other driver items are hardening. All of them are still worth fixing: a user who installs the tools to work with Windows doesn't expect a URL or a file from another qube to start a program.

| Status | 18 December 2026 |
|---|---|
| Severity | HIGH for opt-in users of the tools (URLs, files and two PV-driver bugs), HIGH inside one Windows qube (`SYSTEM`), and MEDIUM and LOW PV-driver hardening |
| Tag of this audit | `[sec:mid]` for the URL and file bugs, `[bug:low]` for the `SYSTEM` escalation |
| Threat model | The URL and file bugs and two PV-driver bugs cross into the Windows qube, but the tools are opt-in. The `SYSTEM` escalation stays inside one qube. |
| Shown by | The URL, file, `SYSTEM` and GUI-agent fixes live in a Windows 11 qube on Qubes OS 4.3.2; the rest with Wine and sanitizer harnesses |
| Upstream | Issues and pull requests open; three pull requests approved. PV-driver issue closed pending upstream fixes. |
| Fix | Patches in this repository and the open pull requests |
| Workaround | `deny` or `ask` for `qubes.OpenURL` and `qubes.OpenInVM` to Windows qubes |

## <a name="summary-of-verified-defects--fixes"></a>What goes wrong

### URLs and files from another qube start programs (`F2`, `F8`)

When `qubes.OpenURL` or `qubes.OpenInVM` targets a Windows qube with the tools, the sending qube can pass arbitrary schemes, paths or executable files straight to `ShellExecuteExW("open")`.  In the check's model, chaining it with the `SYSTEM` escalation below gives that code `NT AUTHORITY\SYSTEM`, with access to `xeniface` and XenStore/vchan.

The live test used stock Qubes Windows Tools 4.3.0-1 on Windows 11 and Qubes OS 4.3.2. NUL-terminated `qubes.OpenURL` requests naming `calc.exe` and `cmd.exe` started Calculator and a command prompt whose title starts with `Administrator:`. The patched `open-url.exe` rejected local paths and `file:///` URLs but still opened `https` URLs in Edge ([core-agent-windows#20][pr20]). A `payload.bat` sent with `qvm-open-in-vm` wrote a marker file and started Calculator. With the pull request's fix, `vm-file-editor.exe` opened it in Notepad ([core-agent-windows#21][pr21]).

In this repository's patch, `open-url` accepts only `http://`, `https://` or `ftp://` with safe ASCII characters (`0x21..0x7e` minus `"` and `\`), and NUL-terminates inputs of 4096 bytes. `vm-file-editor` (`OpenInVM`) adds the missing `\` path separators, allows safe files without an extension (`README`), and refuses executable, script and handler extensions (`.exe`, `.lnk`, `.bat`, `.cmd`, `.hta`, `.msi`, `.ps1`, `.vbs`, `.msix`, `.rdp`, `.iso`/`.vhdx` and more) before `ShellExecuteExW`. At the maintainer's request, the `OpenInVM` pull request replaces the blocklist with an explicit editor ([Upstream](#upstream)).

### Any Windows user can get commands run as SYSTEM through the `qrexec-client-vm` pipe (`F1`)

`PipeClientThread` trusted the username and command fields that a client sent over an everyone-writable named pipe, which is reachable through the default-allowed `qubes.NotifyTools`. When the client passed an empty or `SYSTEM` user, it spawned `qrexec-wrapper.exe` with a `SYSTEM` token. On Qubes OS 4.3.2, in a Windows 11 qube with stock Qubes Windows Tools 4.3.0, the logged-on admin and a standard user got a `SYSTEM` handler by asking for `(null)` through `qubes.NotifyTools` to dom0 ([core-agent-windows#19][pr19]).

The fix impersonates the named-pipe client (`ImpersonateLoggedOnUser` with `GetUserNameW`, and `LookupAccountSidW` with `MAX_PATH`, which supports Microsoft Accounts, compared with the case-insensitive `_wcsicmp`). It runs post-processing under the caller's own token.

### Bugs in the Windows PV drivers

These were found by source review and checked with harnesses built from the source; none of them ran in a Windows qube.

`xenvif` (`PV-F1` and `PV-F8`) doesn't check `rsp->offset` (`0..65535`) and `rsp->status` (`0..32767`) on 4 KiB single-page RX MDLs. A compromised net qube (`sys-firewall` or `sys-net`) can cause **Ring-0 System PTE out-of-bounds reads and a deterministic BSOD**, and a Release-build NULL `Fragment` dereference BSOD. `PV-F1` is HIGH for users of the tools and unfixed in upstream `xenvif` `master`. The fix bounds-checks `rsp->offset`, `rsp->status <= PAGE_SIZE` and `RING_SIZE` in `ReceiverRingPoll` and `TransmitterRingPoll`.

`xenbus` and `xenvbd` (`PV-F2` and `PV-F6`) can leave a backend with access to freed memory. `PV-F2` is HIGH for users of the tools, in the class of XSA-396 and XSA-424. `while (Attempt++ < 100)` followed by `if (Attempt == 100)`, where `Attempt` was `101`, zeroed the grant slot and falsely returned `STATUS_SUCCESS` when revocation failed. The pages went back to the NT Memory Manager while an untrusted `qvm-block` backend still had **read-write access to Windows physical RAM**. `pvdrivers-xenbus.patch` fixes `xenbus` (`b1ca5cab`) and rolls back a valid grant handle `0` (`PV-F6`). **`PV-F2` also requires upstream commits `4c4192bc` and `21196dd5` in Qubes's pinned `xenvbd` (`db1af4de`)**, which defer releasing SRB and ring pages when grant revocation fails.

`xeniface` (`PV-F3`) gets fixes for a `USHORT` `strsize`/`bytecount` wraparound (a `64 KiB` `NonPagedPool` overflow), a `DataBlockOffset` underflow, and a `WmiRegInfo` NULL dereference in `wmi.c`.

<details>
<summary>Pinned PV-driver submodules that need upstream updates (<code>PV-F4</code>, <code>PV-F5</code>, <code>PV-F7</code>)</summary>

The hostile review verified these and the `xenvbd` part of `PV-F2` in `qubes-vmm-xen-windows-pvdrivers` `e81f45fda982`.

**`PV-F4` (MEDIUM, HVCI, Admin to Ring-0 kernel).** The pinned `xeniface` (`7b8732cb`) misses upstream Ring-0 fixes of 12 October 2026:

| Commit | What it fixes |
|---|---|
| `bef7beb7` | V1 foreign-page mapping ioctl: a `NonPagedPool` heap buffer overflow into the 24-byte `sizeof(*In)` |
| `31a014c7` | `NULL + NotifyOffset` Ring-0 write BSOD |
| `b7e39452` | `NonPagedPool` double free |
| `fe6eac7d` | Linked-list use-after-free |
| `14a09fc5` | Cross-process `CsqPeekNextIrp` grant and map teardown |
| `a8e3f731` | Grant revocation and unmap wrapped in `ASSERT`, so skipped in Release builds |

The ioctl of `bef7beb7` is `IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES`.

**`PV-F5` (LOW, standard user to WMI inside the qube).** `xeniface.inf` protects `XenStoreNodes`, `Session` and `Base` with a `SYSTEM`+`Admin` SDDL, but leaves out `XenStoreWatchEvent` and `XenStoreUnsuspendedEvent`. So unprivileged Windows users can subscribe to WMI watch events and read privileged `EventId` XenStore paths.

**`PV-F7` (LOW, unpulled `xenvif`/`xenbus`/`xenvbd` commits).** These include `d2fa6d9b` (`__PdoParseAddress` out-of-bounds write), `f35970ca` (`__MacGetSpeed` Ring-0 use-after-free), `78834ccb` (`LogDebugPrint` buffer overrun), and `9a2ea0fb`/`f92dc24d` (`StoreReceiveResponse` Release bounds).

</details>

### Smaller fixes in the tools (`F3`–`F7`, `F9`)

| ID | Fix |
|---|---|
| `F3` | The logger handles `%` in peer file names (format string) |
| `F4` | `wait-for-logon` NUL-terminates its input |
| `F5` | `gui-agent-windows` bounds-checks keycodes |
| `F6` | The `qrexec-agent` daemon checks message sizes |
| `F7` | `qrexec-wrapper` NUL-terminates stderr |
| `F9` | `QpsConnect` reads the full pipe buffer, and a `'\0'` typo is fixed |

## <a name="am-i-affected--safe-workaround-read-only-check-in-dom0"></a>Am I affected?

Run this read-only check in dom0:

```bash
rpm -q qubes-windows-tools 2>/dev/null || echo "Qubes Windows Tools not installed"
qrexec-policy-exec --just-evaluate anyvm windows-vm qubes.OpenURL 2>/dev/null || true
```

Qubes Windows Tools (`qubes-windows-tools`) is an **opt-in** package for Windows HVM qubes. The first command checks for the installer package in dom0, not the tools inside Windows. Replace `windows-vm` with your Windows qube's name and repeat the `qubes.OpenURL` check for `qubes.OpenInVM`.

## Workaround

Until you install the patched tools, don't rely on separation between standard users and Administrator in the same Windows qube. Set the `qubes.OpenURL` and `qubes.OpenInVM` policies that target Windows qubes to `deny` in `/etc/qubes/policy.d/30-user.policy`. An `ask` rule helps only if you refuse every request you didn't start yourself, because the prompt shows neither the URL nor the file name.

## Fix and how it was tested

The patches are in [`patches/verified/qwt-win64-upstream/`](../../patches/verified/qwt-win64-upstream/README.md), [`patches/verified/saturation/s7-windows-tools-pvdrivers/`](../../patches/verified/saturation/s7-windows-tools-pvdrivers/) and [`qubes-gui-agent-windows-gw1.patch`](../../patches/verified/expansion/v3-windows-gui/README.md). The audit covered all 5 repositories of the tools for R4.3 and all 576 files (`140,929` lines) of the `qubes-vmm-xen-windows-pvdrivers` submodules ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md)).

The first tests built and ran the real Win64 PE binaries (`open-url.exe`, `vm-file-editor.exe`, `qrexec-client-vm.exe`, `windows-utils.dll`) and the real-function `qrexec-agent`/`gui-agent-windows` drivers with `x86_64-w64-mingw32-gcc` under Wine 10.0 ([Trace 49](../../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt)). `llvm-mingw` `x86_64-w64-mingw32-clang -Wall -Wextra -Werror` gave `0` errors, and `15/15` source-bound ASan/UBSan harnesses passed. These cover Microsoft Account domains over 15 characters and extensionless `README` files. Wine runs as one user and stubs `AssocIsDangerous()`. These tests used neither a live Windows HVM nor a WDK build of the PV drivers.

The pull requests report live tests on Qubes OS 4.3.2 in a Windows 11 qube with Qubes Windows Tools 4.3.0: `qubes.OpenURL` ([#20][pr20]), `qubes.OpenInVM` ([#21][pr21]), the `SYSTEM` escalation ([#19][pr19] with [windows-utils#11][wu11]), and the GUI agent ([gui-agent-windows#15][gw15] and [#16][gw16]). The PV-driver fixes were not run in a Windows qube.

## Upstream

| Finding | State on 17 December 2026 |
|---|---|
| URLs | [qubes-issues#11363][i11363] and [core-agent-windows#20][pr20] are open. omeg approved the fix on 10 December 2026. |
| Files | [qubes-issues#11364][i11364] and [core-agent-windows#21][pr21] are open. On 10 December 2026 omeg accepted the temp-path fix but asked to drop the extension blocklist and use an explicit editor. On 14 December he proposed keeping a stored list of approved file handlers. This audit answered on 16 December with test results for two ways to store it, and his choice is pending. |
| `SYSTEM` escalation | [qubes-issues#11362][i11362] is open, and maintainers labelled it `P: minor`. Its fixes are [core-agent-windows#19][pr19] and [windows-utils#11][wu11], both open. |
| GUI agent | [gui-agent-windows#15][gw15] and [#16][gw16] are open. omeg approved both on 10 December 2026. |
| `xenvif` (`PV-F1`) | Tu Dinh (Vates) answered on win-pv-devel on 16 December 2026: "This is being fixed via a separate series." His `xenvif` series of 11 December includes "receiver: Validate GSO packets before segmenting them", and it is not applied yet ([series][tudinh]). |
| `xenbus` and `xenvbd` (`PV-F2`) | marmarek closed [qubes-issues#11361][i11361] on 11 December 2026: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there". He also closed [pvdrivers#9][pv9], pointing to that comment. |
| `xencrsh` | An [RFC][xencrsh1] went to win-pv-devel on 11 December 2026, and [v2 patch 1][xencrsh2] on 12 December. |

The findings were also reported to `security@qubes-os.org` and `security@xenproject.org` on 10 December 2026.

## <a name="program-counter-pc--rip-control-proof--verification"></a>Control-flow check

Before the fixes, two modeled chains gave control of an instruction pointer across a qube boundary (Class D): `OpenURL` or `OpenInVM` followed by the `SYSTEM` pipe, and the `PV-F2` grant revocation followed by reuse of the freed page. Both models returned `PC_CONTROLLED = 0` after the fixes. Neither ran in a Windows qube.

<details>
<summary>Results, proof files and reproduction command</summary>

Single-step tests returned `PC_CONTROLLED = 0` for `gnttab.c` (`PV-F2`), `PV-F1`, `PV-F3`/`PV-F4`, `PV-F6`, the handler CFG of `F1` inside the qube, and the modeled `F3` (`log.c` `fwprintf`). `F4`–`F7` and `F9` of the tools, and the PV items `PV-F5`, `PV-F7` and `PV-F8`, were not modeled in standalone C harnesses.  `PV-F5` is a WMI ACL item. The handle-0 grant rollback of `PV-F6` is modeled in Lane 17e subtest 4.

A Linux UTF-16 C harness built from the source (`harness_qwt_open.c`) recorded calls to a **non-executing mock `ShellExecuteExW("open")`**. Before the fix, `qubes.OpenURL` (`F2`) and `qubes.OpenInVM` (`F8`) passed `21/21` cross-qube `.exe`/`.bat`/`.lnk`/`file://`/UNC test vectors to `ShellExecuteExW`. With the `s7` `qubes-core-agent-windows.patch` (`-DFIX_APPLIED`), **`0/21` dangerous vectors reach `ShellExecuteExW` (`PC_CONTROLLED = 0`)**, while benign `https://` and `.txt` inputs succeed.

For `F3` (`qubes-windows-utils` `src/log.c` `fwprintf(stderr, g_Buffer)`), `harness_qwt_log_f3.c` models the default `%n` disablement of Windows UCRT (`_get_printf_count_output() == 0`, which the tools never override). Before the fix, `%n` aborts with `canary_hits = 0, PC_CONTROLLED = 0`. After it, `%x` and `%n` are formatted literally through `L"%s"` (`exit = 0, PC_CONTROLLED = 0`). In single-step function isolation, the modeled PV-driver routines (`PV-F1` `xenvif`, `PV-F2` `gnttab.c`, `PV-F3`/`PV-F4` `xeniface`) contain `0` dynamic indirect calls ([Proof 17e](../../verification/pc-control-proofs/proofs/lane-17-obscure-m6-m12-dma-iommu-xen-emul.md) `M6`).

 [`lane-24-chain-windows-qwt-and-restore-wyng.md`](../../verification/pc-control-proofs/proofs/lane-24-chain-windows-qwt-and-restore-wyng.md) models the 2-step `F2`/`F8` → `F1` chain from another qube to `NT AUTHORITY\SYSTEM`. It verifies that the `F1` pipe `SDDL` blocks the escalation to `SYSTEM`, while a program launch at user level remains until the `F2`/`F8` URI and extension filtering is applied too. [`lane-21-chain-grant-p2m-dma-cross-qube.md`](../../verification/pc-control-proofs/proofs/lane-21-chain-grant-p2m-dma-cross-qube.md) models how `PV-F2` (`Attempt == 101` false `STATUS_SUCCESS`, `0` indirect branches in single-step `gnttab.c`) becomes a 2-step `Class D` callback overwrite across VMs when Windows recycles the unrevoked page. After the fix, `STATUS_UNSUCCESSFUL` quarantines the page, `1 -> 0` ([Trace 47](../../traces/47-multi-step-cross-boundary-pc-chain-proofs.txt)).

The proof is [`lane-12-qwt-splitgpg-c.md`](../../verification/pc-control-proofs/proofs/lane-12-qwt-splitgpg-c.md), with its JSON verdict [`lane-12-qwt-splitgpg-c.json`](../../verification/pc-control-proofs/verdicts/lane-12-qwt-splitgpg-c.json). The mechanism matrix `M1`–`M12` is explained in [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md), and the recorded run is [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt).

To re-run it from a clone of this repository:

```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-12-qwt-splitgpg-c/tests/run_test.py
```

</details>

## Corrections to this page

Correction, 18 December 2026: This page previously said no live Windows qube was tested. The pull requests report subsequent Windows 11 tests on Qubes OS 4.3.2, excluding the PV-driver fixes.

On 12 December 2026 the upstream status added [core-agent-windows#21][pr21], with omeg's request of 10 December.

## Review records

<details>
<summary>Finding IDs and the hostile review (links)</summary>

The finding IDs are `F1`–`F9` (`core-agent-windows`, `windows-utils`, `gui-agent-windows`) and `PV-F1`..`PV-F8` (`vmm-xen-windows-pvdrivers`).

The hostile review is [`14-gemini-review-s7`](../../verification/verified-patches/saturation/reviews/14-gemini-review-s7-qwt-and-pvdrivers.md). It placed the findings outside the QSB bar, added the Microsoft Account and `README` regression checks, and verified the pinned submodule updates. A `claude-fable-5-2` review was unavailable.

The closest official Qubes bulletins are [QSB-091](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-091-2023.txt), about possibly compromised builds of the Windows PV drivers shipped with the tools, [QSB-078](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-078-2022.txt) (XSA-396) and [QSB-082](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-082-2022.txt) (XSA-403/405), about a backend keeping or reading a frontend's memory, the class of `PV-F2`/`PV-F1`, and [QSB-119](https://github.com/QubesOS/qubes-secpack/blob/main/QSBs/qsb-119-2026.txt), about code execution through `qvm-open-in-vm`, for `F2`/`F8`.

</details>

[i11361]: https://github.com/QubesOS/qubes-issues/issues/11361
[i11362]: https://github.com/QubesOS/qubes-issues/issues/11362
[i11363]: https://github.com/QubesOS/qubes-issues/issues/11363
[i11364]: https://github.com/QubesOS/qubes-issues/issues/11364
[pr19]: https://github.com/QubesOS/qubes-core-agent-windows/pull/19
[pr20]: https://github.com/QubesOS/qubes-core-agent-windows/pull/20
[pr21]: https://github.com/QubesOS/qubes-core-agent-windows/pull/21
[wu11]: https://github.com/QubesOS/qubes-windows-utils/pull/11
[gw15]: https://github.com/QubesOS/qubes-gui-agent-windows/pull/15
[gw16]: https://github.com/QubesOS/qubes-gui-agent-windows/pull/16
[pv9]: https://github.com/QubesOS/qubes-vmm-xen-windows-pvdrivers/pull/9
[tudinh]: https://lists.xenproject.org/archives/html/win-pv-devel/2026-12/msg00046.html
[xencrsh1]: https://lore.kernel.org/all/179702190446.2145440.3171886955490879524@proton.me/
[xencrsh2]: https://lore.kernel.org/all/179704140820.2454559.17502035548623105154@proton.me/

Models used: finding and patches by models the records don't name, review by Gemini 4 Carbon, text by Claude Opus 5.5, text review by GPT 6.3 Astra.