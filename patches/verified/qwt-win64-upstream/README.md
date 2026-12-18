# Qubes Windows Tools and Windows PV drivers: upstream diffs (10 December 2026)

These diffs fix the opt-in Qubes Windows Tools and two Windows PV drivers. URLs and files sent to a Windows qube can start programs, any local Windows user can run commands as SYSTEM through the qrexec pipe, and the GUI agent and the PV drivers miss bounds checks. Diffs `01` to `06` are single-concern upstream pull requests. Diffs `08` and `09` are unsigned `CC0-1.0` reference diffs for the Xen Project's Windows PV drivers. All support [`40-MEDIUM-OPTIN`](../../../advisories/02-outside-threat-model-worth-fixing/40-MEDIUM-OPTIN-qubes-windows-tools-system-privesc-openurl-and-pvdrivers.md).

## Upstream status

State on 18 December 2026, from advisory 40 and [`docs/submissions.md`](../../../docs/submissions.md):

| Diff | Fix, target and upstream status |
|---|---|
| [01](01-qubes-core-agent-windows-open-url-web-only.diff) | `qubes.OpenURL` opens only `http(s)` and `ftp` URLs, with a bounded line length. Target: `QubesOS/qubes-core-agent-windows` `main` (`02d51a1`).<br><br>[qubes-issues#11363](https://github.com/QubesOS/qubes-issues/issues/11363) and pull request [qubes-core-agent-windows#20](https://github.com/QubesOS/qubes-core-agent-windows/pull/20), both open. omeg approved the fix on 10 December 2026. Also reported to `security@qubes-os.org` on 10 December 2026. |
| [02](02-qubes-core-agent-windows-vm-file-editor-no-programs.diff) | `qubes.OpenInVM` saves the file in its temporary directory without starting programs. Target: `QubesOS/qubes-core-agent-windows` `main` (`02d51a1`).<br><br>[qubes-issues#11364](https://github.com/QubesOS/qubes-issues/issues/11364) and pull request [qubes-core-agent-windows#21](https://github.com/QubesOS/qubes-core-agent-windows/pull/21), both open. On 10 December omeg accepted the temp-path fix but asked to drop the extension blocklist and use an explicit editor. On 14 December he proposed storing a list of approved file handlers. On 16 December this audit sent test results for two storage options. His choice is pending. Also reported to `security@qubes-os.org` on 10 December 2026. |
| [03](03-qubes-windows-utils-pipe-server-client-token.diff) | The pipe server identifies its clients. Target: `QubesOS/qubes-windows-utils` `main` (`4bc6beb`).<br><br>[qubes-issues#11362](https://github.com/QubesOS/qubes-issues/issues/11362), labelled `P: minor`, and pull request [qubes-windows-utils#11](https://github.com/QubesOS/qubes-windows-utils/pull/11), both open |
| [04](04-qubes-core-agent-windows-qrexec-agent-client-user.diff) | Local users can no longer choose which account runs the service handler. Target: `QubesOS/qubes-core-agent-windows` `main` (`02d51a1`).<br><br>[qubes-issues#11362](https://github.com/QubesOS/qubes-issues/issues/11362) and pull request [qubes-core-agent-windows#19](https://github.com/QubesOS/qubes-core-agent-windows/pull/19), both open |
| [05](05-qubes-gui-agent-windows-screen-grants-size.diff) | Screen grants match the captured size. Target: `QubesOS/qubes-gui-agent-windows` `master` (`e32cf3a`).<br><br>Pull request [qubes-gui-agent-windows#15](https://github.com/QubesOS/qubes-gui-agent-windows/pull/15), open. omeg approved it on 10 December 2026. |
| [06](06-qubes-gui-agent-windows-keycode-bounds.diff) | Keycodes outside the keymap are ignored. Target: `QubesOS/qubes-gui-agent-windows` `master` (`e32cf3a`).<br><br>Pull request [qubes-gui-agent-windows#16](https://github.com/QubesOS/qubes-gui-agent-windows/pull/16), open. omeg approved it on 10 December 2026. |
| [08](08-xenproject-xenvif-ring-response-bounds.diff) | Ring response bounds in `xenvif`. Target: `pvdrivers/win/xenvif.git` `master` (`c042e3b5beb1`).<br><br>Reported to `security@xenproject.org` on 10 December 2026 (source review only, not built with the WDK). On 16 December 2026 Tu Dinh (Vates) answered on win-pv-devel: "This is being fixed via a separate series." |
| [09](09-xenproject-xeniface-wmi-bounds.diff) | WMI bounds checks in `xeniface`. Target: `pvdrivers/win/xeniface.git` `master` (`858d09157c70`).<br><br>Only Admin and SYSTEM can reach this interface. This is a hardening diff (source review only, not built with the WDK). No submission is recorded. |

For the `xenbus` and `xenvbd` submodule pins of `qubes-vmm-xen-windows-pvdrivers`, see [qubes-issues#11361](https://github.com/QubesOS/qubes-issues/issues/11361). marmarek closed it on 11 December 2026: "Batch hypercall series is in process of upstreaming, we'll update once it's fully there".

## Testing

Diffs `01` to `06` were compiled as Win64 PE binaries with `x86_64-w64-mingw32-gcc`. Under Wine 10.0 each test failed before the fix and passed after ([Trace 49](../../../traces/49-wine10-win64-qwt-openurl-openinvm-pipe-and-gui.txt)). Diffs `08` and `09` were reviewed against the source of `xenbits.xenproject.org` `pvdrivers/win/{xenvif,xeniface}.git` `master` only.

The unchanged [original saturation bundle](../saturation/s7-windows-tools-pvdrivers/) keeps `pc-control-proofs` reproducible. Using `.diff` avoids counting `.patch` files twice.

## Checksums

Run `sha256sum -c SHA256SUMS.txt`.

Written with AI assistance: Claude Opus 5.5 rewrote this page from its earlier version, GPT 6.3 Astra reviewed the text and suggested cuts, and no person checked it by hand.
