# Opt-in Qubes Windows Tools (QWT): local `SYSTEM` escalation, `OpenURL`/`OpenInVM` execution filtering, and Windows PV-driver ring/grant fixes (non-QSB)

> **Non-QSB scope & verification summary:** Qubes Windows Tools (`qubes-windows-tools`) is an **opt-in** package for Windows HVM qubes and is not installed by default. Under the Qubes threat model, local standard-user -> `SYSTEM` escalation inside a single Windows qube (`F1`) does not cross a qube boundary, `F2`/`F8` require an allowed/approved `qubes.OpenURL` or `qubes.OpenInVM` qrexec call into the Windows qube, and `PV-F1`/`PV-F2` harden the Windows guest kernel against a compromised NetVM or `qvm-block` backend (`14-gemini-review-s7`). Verified by cross-compiling against Windows SDK headers under `llvm-mingw` `-Wall -Wextra -Werror` and `15/15` source-bound ASan/UBSan pre-fix FAIL -> post-fix PASS harnesses *(no live Windows HVM was run in the lab)*.

In plain English: inside an opt-in Windows qube with Qubes Windows Tools installed, (1) any standard unprivileged Windows account can ask the local Qubes pipe server to run arbitrary commands as `NT AUTHORITY\SYSTEM`, (2) `qubes.OpenURL` and `qubes.OpenInVM` pass arbitrary schemes, paths, or `.exe`/`.lnk`/`.bat`/`.msi` files to Windows `ShellExecuteExW("open")`, and (3) the pinned Windows Xen PV network/block/WMI drivers omit backend ring/grant-revocation checks (`Attempt == 101` off-by-one in `GnttabRevokeForeignAccess` and unchecked `rsp->offset`/`status` in `xenvif`).

| | |
|---|---|
| **Finding IDs** | `F1`–`F9` (`core-agent-windows`, `windows-utils`, `gui-agent-windows`), `PV-F1`..`PV-F3`, `PV-F6`, `PV-F8` (`vmm-xen-windows-pvdrivers`) |
| **Classification** | **Outside QSB bar (`02-outside-threat-model-worth-fixing`, HIGH intra-Windows-VM / MEDIUM opt-in QWT inter-VM & PV frontend hardening)** |
| **Repositories audited** | All 5 QWT R4.3 repos + all 576 files (`140,929` LoC) of `qubes-vmm-xen-windows-pvdrivers` submodules ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s7-windows-tools-pvdrivers-coverage.md)) |
| **Verification & review** | `llvm-mingw` `x86_64-w64-mingw32-clang -Wall -Wextra -Werror` (`0` errors) + `15/15` ASan/UBSan harnesses (including Windows Microsoft Account `>15`-char domain & extensionless `README` regression checks from [`14-gemini-review-s7`](../../verification/verified-patches/saturation/reviews/14-gemini-review-s7-qwt-and-pvdrivers.md); `claude-fable-5-2` review unavailable) |
| **Verified patches** | [`patches/verified/saturation/s7-windows-tools-pvdrivers/`](../../patches/verified/saturation/s7-windows-tools-pvdrivers/) (`qubes-windows-utils.patch`, `qubes-core-agent-windows.patch`, `qubes-gui-agent-windows.patch`, `pvdrivers-xenbus.patch`, `pvdrivers-xenvif.patch`, `pvdrivers-xeniface.patch`) |

## Summary of verified defects & fixes

1. **Local `SYSTEM` privilege escalation via `qrexec-client-vm` pipe (`F1`):** `PipeClientThread` trusted the client-supplied username/command fields over an everyone-writable named pipe (reachable via default-allowed `qubes.NotifyTools`) and spawned `qrexec-wrapper.exe` with a `SYSTEM` token when the client passed an empty/SYSTEM user. Fixed by impersonating the named-pipe client (`ImpersonateLoggedOnUser` + `GetUserNameW` / `MAX_PATH` `LookupAccountSidW` supporting Microsoft Accounts and case-insensitive `_wcsicmp`) and running post-processing under the caller's own token.
2. **`qubes.OpenURL` (`F2`) & `qubes.OpenInVM` (`F8`):** `open-url` now enforces `http://`, `https://`, or `ftp://` with safe ASCII characters (`0x21..0x7e` minus `"` and `\`) and NUL-terminates 4096-byte inputs; `vm-file-editor` (`OpenInVM`) fixes missing `\` path separators, allows safe extensionless files (`README`), and refuses executable/script/handler extensions (`.exe`, `.lnk`, `.bat`, `.cmd`, `.hta`, `.msi`, `.ps1`, `.vbs`, `.msix`, `.rdp`, `.iso`/`.vhdx`, etc.) before `ShellExecuteExW`.
3. **Additional QWT userspace fixes (`F3`–`F7`, `F9`):** Logger format-string `%` fix on peer filenames (`F3`), `wait-for-logon` NUL-termination (`F4`), `gui-agent-windows` keycode bounds (`F5`), `qrexec-agent` daemon message size checks (`F6`), `qrexec-wrapper` stderr NUL-termination (`F7`), and `QpsConnect` full-buffer pipe reads + `'\0'` typo fix (`F9`).
4. **Windows Xen PV Drivers (`PV-F1`, `PV-F2`, `PV-F3`, `PV-F6`, `PV-F8`):**
   - `xenvif` (`PV-F1`, `PV-F8`): Bounds-checks `rsp->offset`, `rsp->status <= PAGE_SIZE`, and `RING_SIZE` in `ReceiverRingPoll` and `TransmitterRingPoll` against malformed NetVM ring responses.
   - `xenbus` (`PV-F2`, `PV-F6`): Fixes `while (Attempt++ < 100)` followed by `if (Attempt == 100)` (`Attempt` was `101`, falsely returning `STATUS_SUCCESS` when foreign grant revocation failed!) and rolls back valid grant handle `0` on partial batch map failure.
   - `xeniface` (`PV-F3`): Fixes `USHORT` `strsize`/`bytecount` integer wraparound (`64 KiB` `NonPagedPool` overflow), `DataBlockOffset` underflow, and `WmiRegInfo` NULL dereference in `wmi.c`.

## Am I affected? & Safe workaround (Read-only check in `dom0`)

```bash
rpm -q qubes-windows-tools 2>/dev/null || echo "Qubes Windows Tools not installed"
qrexec-policy-exec --just-evaluate anyvm windows-vm qubes.OpenURL 2>/dev/null || true
```

Until patched QWT packages are installed inside Windows qubes, treat every Windows qube as a single-trust-level environment (do not rely on Windows standard-user vs Administrator separation inside the same qube) and set `qubes.OpenURL` / `qubes.OpenInVM` policies targeting Windows qubes to `deny` or `ask` in `/etc/qubes/policy.d/30-user.policy`.
