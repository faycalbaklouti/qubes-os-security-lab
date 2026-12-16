# Opposite-Family Hostile Review of Lane S7 (QWT) & Windows PV-Driver Submodule Audit

- **Reviewer model:** `gemini/gemini-4-carbon` (opposite-family adversarial reviewer)
- **Date:** 2026-12-04
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s7/` on `aws` (`<aws-ec2-id>`)
- **Scope:**
  1. Hostile security, regression, compilation (`-Werror`), and `git am --keep-cr` review of Lane S7 findings `F1`–`F9` (10 patches across `qubes-core-agent-windows`, `qubes-windows-utils`, and `qubes-gui-agent-windows`).
  2. Source-level defensive security audit of the 5 previously unaudited submodules of `qubes-vmm-xen-windows-pvdrivers` (`e81f45fda982`): `xenbus` (`1647577a1f2e`), `xeniface` (`7b8732cba3e0`), `xennet` (`cea857289225`), `xenvbd` (`db1af4dede92`), and `xenvif` (`94853a036fb3`) — 576 files (140,929 lines of C/C++/ASM/header/INF/MOF source).
- **Evidence boundary:** Source-level code audit, deterministic Linux source-bound ASan/UBSan QA harnesses (`verify-gemini-s7/qa/`), and `llvm-mingw` (`clang 23.1.7`, x86_64 Windows SDK) `-Wall -Wextra -Werror` cross-compilation. No live Windows qube exists in the lab; nothing here is claimed as a live Windows execution trace, and no weaponized exploit payloads are included.

---

## Executive Summary

### Part 1 — Lane S7 (`F1`–`F9`, 10 Patches) Verdict Summary

**Zero findings are refuted** — all nine underlying bugs (`F1`–`F9`) in upstream Qubes Windows Tools (QWT 4.2.2) are genuine, accurately described, and properly placed outside the QSB bar (`advisories/02-outside-threat-model-worth-fixing/`). All 10 patches apply cleanly via `git am --keep-cr` onto fresh upstream clones and reproduce Lane S7's exact git tree SHAs (`qubes-windows-utils` `61835ecff1cf`, `qubes-core-agent-windows` `4dc4bfd4fd37`, `qubes-gui-agent-windows` `cee00c734aa9`).

However, hostile review and new QA harnesses (`verify-gemini-s7/qa/harnesses/`) uncovered **real desktop-user regressions and incomplete fixes in `F1` and `F8`**, plus **hardening/completeness gaps in `F2` and `F9`**:

| Item | Upstream Bug Valid? | Lane S7 Patch Verdict | Summary of Review & Required Surgical Fix |
|---|---|---|---|
| **F1** (`qrexec_trigger` SYSTEM escalation; `8fef02a` + `d70d43c`) | Yes (HIGH intra-VM, non-QSB) | **FIX REQUIRED (Session 1 desktop regression + pipe leak)** | 1. **Session 1 Microsoft Account / >15-char domain regression:** `SetRequestUser` uses `WCHAR domain[DNLEN + 1]` (`16` `WCHAR`s; `DNLEN == 15` in `<lmcons.h>`). For any Windows 10/11 user signed in with a Microsoft Account (`domain = L"MicrosoftAccount"`, requiring `17` `WCHAR`s) or a >15-char domain/host, `LookupAccountSidW` fails with `ERROR_INSUFFICIENT_BUFFER` (`122`), breaking all `qrexec-client-vm.exe` calls (including Explorer "Send To").<br>2. **Session 1 UPN & case-sensitivity mismatch with `exec.c`:** For Microsoft Accounts, `LookupAccountSidW` returns the UPN (`alice@outlook.com`) while `GetLoggedOnUserToken()` in `exec.c:75` uses `GetUserNameW()` (returning local SAM name `alice`) and compares with case-sensitive `wcscmp` (`exec.c:175`). Different logon casing (`Alice` vs `alice`) also fails `wcscmp`, falling into `LogonUser(..., L"userpass")` (`ERROR_LOGON_FAILURE`).<br>3. **`PIPE_CLIENT` leak:** `PipeClientThread` skips `QpsDisconnectClient()` when `malloc`, `QpsRead`, or `ReadClientString` fails (`ERROR_INVALID_DATA`), permanently leaking the client reference, buffers, token handle, and worker threads. |
| **F2** (`qubes.OpenURL`; `a8cdacc`) | Yes (MEDIUM non-QSB) | **PASS with hardening gap (surgical diff provided)** | `https://example.com/path?a=1&b=2#frag` works; `http:foo` relative URLs, `\r`/`\n`, `< 0x20`, `0x7f`, and `"` are blocked. **Gap:** `IsAllowedUrl` permits raw space `0x20`, `'\\'`, and bytes `>= 0x80`. Raw space `0x20` is invalid in RFC 3986 URIs and allows argument splitting in custom handlers with unquoted `%1`; trailing `'\\'` can escape a closing `"` in multi-arg templates; bytes `>= 0x80` can act as DBCS lead bytes swallowing an adjacent `"` in `ShellExecuteA` (`CP_ACP`). |
| **F8** (`qubes.OpenInVM`; `9e79356`) | Yes (MEDIUM non-QSB) | **FIX REQUIRED (extensionless file regression + missing `\` + modern shell types)** | `.exe`/`.lnk`/`.hta`/`.bat`/`.cmd`/`.vbs`/`.msi` (built-in high-risk table) and `.ps1` (`FTA_AlwaysUnsafe` on `Microsoft.PowerShellScript.1`) are blocked, while `.pdf`/`.txt`/`.png`/`.docx` work. **Issues found:**<br>1. **Extensionless file regression:** Real Windows `shlwapi!AssocIsDangerous(L"")` returns `TRUE` (`URLACTION_SHELL_EXECUTE_HIGHRISK`), so extensionless files (`README`, `Makefile`) are falsely refused (masked in Lane S7's harness because its mock returned `FALSE` for `L""`).<br>2. **Missing `\` separator + `"..."` bug:** `GetTempFilePath` formats `L"%s%s"` without `\` (`%TEMP%\<uuid>report.docx`), and stripping trailing dots turns `"..."` into `""`, making `filePath == tempDir` and calling `DeleteFile(tempDir)`.<br>3. **Modern Windows types:** `AssocIsDangerous` does not cover several modern Windows 10/11 dangerous shell extensions (`.settingcontent-ms`, `.appref-ms`, `.diagcab`, `.msix`/`.appx`/`.appinstaller`, `.library-ms`/`.search-ms`, `.xll`/`.wll`, `.py`/`.jar`). |
| **F3** (`log.c` format string; `a68d01c`) | Yes (LOW non-QSB) | **PASS** | All `fwprintf` call sites in `qubes-windows-utils/src/log.c` audited; `L"%s"` matches the existing no-logfile branch (`log.c:545-546`) with zero regressions. |
| **F4** (`wait-for-logon` off-by-one; `22fe5aa`) | Yes (INFO hardening) | **PASS** | `sizeof(pszExpectedUserUtf8) - 1` (`20` bytes) prevents the index-21 OOB NUL write while preserving 20-character SAM usernames (`"ABCDEFGHIJKLMNOPQRST\n"`). |
| **F5** (`gui-agent` keycode OOB; `a3353fb`) | Yes (INFO hardening) | **PASS** | Both `g_KeycodeToScancode[256]` and `g_KeycodeName[256]` match `ARRAYSIZE(g_KeycodeToScancode)`; `SynthesizeKeycode` is the sole unchecked index site. |
| **F6** (`qrexec-agent` daemon sizes; `347669d`) | Yes (INFO hardening) | **PASS** | Matches Linux `qrexec-agent.c:600-608, 721-728`; signed `bufferSize <= (int)sizeof(struct exec_params)` also rejects `header->len > INT_MAX` and aborts the daemon loop cleanly on malformed headers. |
| **F7** (`qrexec-wrapper` stderr NUL; `9d70896`) | Yes (LOW, no sec impact) | **PASS** | All paths into `HandleRemoteData` first pass `HandleDataMessage` (`header.len <= MAX_DATA_CHUNK` and `header.len > 0`); `MAX_DATA_CHUNK + 1` + NUL write is exact. |
| **F9** (`QpsConnect` pipe name NUL; `9d9bad2`) | Yes (INFO hardening) | **INCOMPLETE FIX (partial-read uninitialized stack + handle leak)** | Changing `L'0'` to `L'\0'` at `writePipeName[cbWritePipeName/2]` fixes the typo, but `QpsConnect` uses single `ReadFile` calls on a byte-mode pipe without checking `read == cbWritePipeName`, permits `cbWritePipeName == 0`, and leaks `*ReadPipe` when `cbWritePipeName` is out of range. A local pipe squatter sending `cbWritePipeName = 40` then closing after 18 bytes still causes `QpsConnect` to pass uninitialized stack bytes to `CreateFileW`. |

### Part 2 — `qubes-vmm-xen-windows-pvdrivers` Submodule Audit Summary

1. **Windows Device Object & WMI ACL Verification (`SDDL_DEVOBJ_SYS_ALL_ADM_ALL`):**
   - **Device objects are NOT world-accessible:** `xeniface.inf` (`[XenIface_Inst.HW.AddReg]`) sets `HKR,,Security,,"D:P(A;;GA;;;SY)(A;;GA;;;BA)"` (`SDDL_DEVOBJ_SYS_ALL_ADM_ALL`), and `FdoCreate` (`xeniface/src/xeniface/fdo.c:2356`) creates an unnamed FDO with `FILE_DEVICE_SECURE_OPEN` and no `\DosDevices` symbolic link. Only `SYSTEM` and `BUILTIN\Administrators` can open `GUID_INTERFACE_XENIFACE` (`xencontrol.dll` / `libxenvchan.dll`). None of `xenbus`, `xenvbd`, `xenvif`, or `xennet` expose user-accessible device interfaces.
   - **WMI event ACL omission (`PV-F5`, LOW):** `xeniface.inf` restricts `XenStoreNodes`, `XenStoreSession`, and `XenStoreBase` to `SYSTEM` + `Administrators`, **but omits** `XenStoreWatchEvent` (`{8C436757-56BA-4273-9E58-CA4E689260E5}`) and `XenStoreUnsuspendedEvent` (`{6456AAFA-4D71-497C-A34E-26AA995B14A4}`), leaving both event GUIDs under Windows' default WMI security descriptor (allowing standard users in the Windows qube to subscribe to watch events and observe `EventId` XenStore paths).
2. **High-Impact Cross-VM Frontend Findings (NetVM / Block-Backend -> Windows Kernel):**
   - **`PV-F1` (HIGH for QWT users — unfixed upstream `xenvif` `master` `c042e3b5`):** `ReceiverRingPoll` (`xenvif/src/xenvif/receiver.c:2085-2251`) accepts `rsp->offset` (`uint16_t`) and `rsp->status` (`int16_t`) from the untrusted NetVM (`sys-firewall` / `sys-net`) without checking `rsp->offset < PAGE_SIZE` or `(ULONG)rsp->offset + (ULONG)rsp->status <= PAGE_SIZE` on single-page (`4096`-byte) RX MDLs, causing Ring-0 System PTE out-of-bounds reads / BSOD in `ReceiverRingPullup` (`receiver.c:677`). It also lacks Release-build checks for `(RING_IDX)(rsp_prod - rsp_cons) <= RING_SIZE` / `Fragment != NULL` (`receiver.c:2103-2108`, Ring-0 NULL dereference BSOD) and ignores `RevokeForeignAccess` return values on read-write RX/ring grants (`receiver.c:1932, 2111`, `transmitter.c:3810, 4085`).
   - **`PV-F2` (HIGH for QWT users — unpulled upstream fixes in `xenbus` `b1ca5ca` + `xenvbd` `4c4192b` / `21196dd`):** In Qubes's pinned `xenbus` (`1647577`), `GnttabRevokeForeignAccess` (`gnttab.c:575-592`) loops `while (Attempt++ < 100)` and checks `if (Attempt == 100)` — when all 100 revocation attempts fail, `Attempt` is **`101`**, so `GnttabRevokeForeignAccess` **falsely returns `STATUS_SUCCESS`** and zeroes/recycles the active grant entry while the foreign domain still holds the mapping! Combined with pinned `xenvbd` (`db1af4de`) not deferring SRB/ring completion when `blkback` retains grants, an untrusted `qvm-block` backend qube retains read-write access to Windows physical RAM pages after they are freed back to the NT Memory Manager (XSA-396 / XSA-424 class grant-retention UAF).
3. **Kernel Memory Corruption Bugs Reachable by Guest Admin/SYSTEM (HVCI / Kernel Boundary):**
   - **`PV-F3` (MEDIUM — unfixed upstream `xeniface` `master` `858d0915`):** Four Ring-0 bugs in `xeniface/src/xeniface/wmi.c`: (a) 16-bit `USHORT strsize += sizeof(USHORT)` integer overflow in `AccessWmiBuffer` (`wmi.c:716-719, 769-772`) bypassing `endbuffer` checks; (b) 16-bit `USHORT bytecount` wraparound in `GetUTF8String` / `CountBytesUtf16FromUtf8` / `WriteCountedUTF8String` (`wmi.c:298-312, 351-383, 459-488`) causing a deterministic **64 KiB `NonPagedPool` heap buffer overflow** plus OOB reads on trailing UTF-16 surrogates / truncated UTF-8; (c) unchecked `Method->DataBlockOffset` & `Method->SizeDataBlock` in `SessionExecuteMethod` / `BaseExecuteMethod` (`wmi.c:2464-2584, 2614-2631`) underflowing `BufferSize - Method->DataBlockOffset` to ~4 GiB; (d) `WmiRegInfo` (`wmi.c:3970`) NULL dereference when `BufferSize < sizeof(WMIREGINFO)`.
   - **`PV-F4` (MEDIUM — 12 Oct 2026 upstream `xeniface` fixes missing in pinned `7b8732cb`):** Includes `bef7beb` (V1 `IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES` `NonPagedPool` heap buffer overflow copying `NumberPages * 4` bytes into 24-byte `sizeof(*In)` before bounding `NumberPages`), `31a014c` (`GnttabFreeGrant` NULL + `NotifyOffset` Ring-0 write BSOD on user-supplied `Address`), `541621b` (`IoctlStoreSetPermissions` `ULONG` truncation), `b7e3945` (`IoctlStoreAddWatch` double-free), `fe6eac7` (`RemoveWatch`/`SuspendDeregister` linked-list UAF), `29269b8` (`DISPATCH_LEVEL` `IoAllocateWorkItem` + NULL BSOD), `c6e2cc8` (invalid `MmUnlockPages`), `a8e3f73` (`ASSERT`-only cleanup skipped in Release), `24d57e4` (missing `EPROCESS` ref), `14a09fc` (`CsqPeekNextIrp` missing `Process`/`UseRequestId` check), `3a92ea2` (unaligned `Address`), and `999a6cd` (V1 `In->NumberPages` self-assignment).
   - **`PV-F6` (LOW — Qubes custom `omeg/xenbus` `1647577` bug):** `GrantTableMapForeignPages` (`grant_table.c:239, 314`) treats `Handles[i] == 0` as unmapped during error rollback, but `0` is a valid Xen `maptrack` handle, leaking the grant mapping and physical hole PFN if page 0 received handle `0` and a later page in the batch failed.
   - **`PV-F7` (LOW — unpulled `xenvif` / `xenbus` / `xenvbd` local XenStore & log fixes):** Missing `d2fa6d9` (`xenvif` `__PdoParseAddress` OOB write), `f35970c` (`xenvif` `__MacGetSpeed` UAF), `2ce0f0f`/`5dac47b` (`xenvif` OOB stats index), `78834cc` (`xenbus` `LogDebugPrint` buffer overrun), `9a2ea0f`/`f92dc24` (`xenbus` XenStore bounds/NULL), `1427b9b` (`xenbus` `(UCHAR)` length truncation), and `ac00c1b` (`xencrsh` `StoreDirectory` 1-byte OOB read).

---

## Part 1: Hostile Security & Regression Review of Lane S7 (`F1`–`F9`)

### Build, Patch Hygiene & `-Werror` Cross-Compile Verification

1. **`git am --keep-cr` cleanliness on fresh clones (`verify-gemini-s7/git-am-check/`):**
   - Applied `patches/qubes-windows-utils.patch` (3 commits), `patches/qubes-core-agent-windows.patch` (6 commits), and `patches/qubes-gui-agent-windows.patch` (1 commit) onto fresh clones of `/srv/qubes-lab/repos/*`.
   - All 10 commits applied cleanly with zero conflicts and reproduced Lane S7's `fix/security-hardening` git tree SHAs byte-for-byte:
     - `qubes-windows-utils`: `61835ecff1cf09287dcdf38222486e7b9a2f6ea0` (`match=YES`)
     - `qubes-core-agent-windows`: `4dc4bfd4fd37c5bf3f443c60d86d9a7328446a21` (`match=YES`)
     - `qubes-gui-agent-windows`: `cee00c734aa94ebaccc3628d0f725ad2c8123321` (`match=YES`)
   - Note: `0006-vm-file-editor-...patch` modifies CRLF file `vm-file-editor.vcxproj`, so `--keep-cr` is required (as documented by Lane S7).
2. **Strict `llvm-mingw` `-Wall -Wextra -Werror` check:**
   - Lane S7's `mingw-compile/compile.sh` did not pass `-Werror` because upstream MSVC code contains pre-existing clang warnings (`-Wpointer-to-int-cast`, `-Wformat` `0x%x` on `DWORD`, `-Wint-to-pointer-cast`, `-Wsizeof-pointer-memaccess`, `-Wincompatible-pointer-types`, `-Wunused-but-set-variable`).
   - Re-running `x86_64-w64-mingw32-clang -fsyntax-only -std=gnu17 -fms-extensions -Wall -Wextra -Werror` with **only** those pre-existing upstream warning flags exempted passed with **0 errors and 0 warnings** across all patched files, both before and after our surgical fixes.

---

### Per-Finding Verdicts, Regression Reproducers & Surgical Fix Diffs

#### `F1` (`qrexec-agent` / `pipe-server` / `qrexec-wrapper` `SYSTEM` Token Escalation) — **FIX REQUIRED**

- **Patches reviewed:** `qubes-windows-utils` `0001` (`8fef02a`) + `qubes-core-agent-windows` `0002` (`d70d43c`).
- **Named-pipe impersonation & Session 0 / Session 1 token flow check:**
  - In `pipe-server.c`, `QpsReaderThread` calls `ImpersonateNamedPipeClient(pipe)` under `client->Lock` immediately after the first `ReadFile` on the inbound pipe and before `CmqAddData` exposes bytes to `QpsRead`, then calls `OpenThreadToken(GetCurrentThread(), ..., TRUE /* OpenAsSelf */, &client->Token)` and `RevertToSelf()` (aborting the process if `RevertToSelf()` ever fails).
  - `qrexec-client-vm.exe` opens the pipe via `CreateFileW(..., dwFlagsAndAttributes = 0)` (`pipe-server.c:942`), which defaults to `SecurityImpersonation` SQOS on Windows; even though `qrexec-client-vm.exe` is fire-and-forget (closes its pipe handle and exits right after `QioWriteBuffer`), Windows `npfs.sys` retains the client's `SECURITY_CLIENT_CONTEXT` in the pipe CCB from the write operation, so `ImpersonateNamedPipeClient` succeeds when `QpsReaderThread` drains the kernel pipe buffer.
  - `SetRequestUser` (`qrexec-agent.c:1284`) properly rejects tokens with `level < SecurityImpersonation` (`ERROR_BAD_IMPERSONATION_LEVEL`), preventing pipe-squatting / identification-token spoofing, and allows only `WinLocalSystemSid` (`advertise-tools.exe`, agent internal calls) to specify arbitrary usernames or `"(null)"` (`SYSTEM`).
  - For Session 0 -> Session 1 launch: `qrexec-agent.exe` (Session 0 `SYSTEM`) launches `qrexec-wrapper.exe` in the active console session (`WTSGetActiveConsoleSessionId()`) as `SYSTEM` (`qrexec-agent.c:724`), and `qrexec-wrapper.exe` calls `CreatePipedProcessAsUser` (`exec.c:165`), which obtains the Session 1 user's primary token via `WTSQueryUserToken(consoleSessionId)` -> `DuplicateTokenEx(..., TokenPrimary)` -> `CreateProcessAsUserW`.
- **Three concrete bugs / desktop regressions found in Lane S7's patch:**
  1. **Session 1 Microsoft Account / >15-char domain regression (`qrexec-agent.c:1266, 1293`):**
     `SetRequestUser` declares `WCHAR domain[DNLEN + 1];`. In Windows SDK `<lmcons.h>`, `DNLEN` is **`15`** (LAN Manager 2.0 NetBIOS limit), so `domain` holds only `16` `WCHAR`s. On Windows 10/11, any user logged into Session 1 with a **Microsoft Account** resolves through `LookupAccountSidW` with referenced domain `L"MicrosoftAccount"` (`16` characters + NUL = **`17` `WCHAR`s**, or `L"MicrosoftAccounts"` = `18` `WCHAR`s); DNS domains or hostnames > 15 chars also exceed `DNLEN`. `LookupAccountSidW` fails with `ERROR_INSUFFICIENT_BUFFER` (`122`), breaking every `qrexec-client-vm.exe` call (including Explorer "Send To -> Copy to Other AppVM" and "Edit in DispVM") for Microsoft Account users.
  2. **Session 1 `LookupAccountSidW` vs `GetUserNameW()` UPN & case-sensitivity mismatch (`qrexec-agent.c:1293, 1306` + `exec.c:175`):**
     Even if `domain` is enlarged, for Microsoft Account users `LookupAccountSidW` returns the account's UPN/email (e.g., `L"alice@outlook.com"`), whereas `GetLoggedOnUserToken()` (`exec.c:75`) impersonates the console token and calls `GetUserNameW()`, which returns the local SAM username (e.g., `L"alice"`, matching `%USERNAME%`), and `CreatePipedProcessAsUser` (`exec.c:175`) compares them with **case-sensitive `wcscmp(loggedUserName, userName)`**! Similarly, if a local user's SAM record is `Alice` while they typed `alice` at logon, `SetRequestUser` overwrites `request->UserName` with `L"Alice"` and `wcscmp(L"alice", L"Alice")` in `exec.c:175` fails, discarding the console token and calling `LogonUser(..., L"userpass")`, which fails with `ERROR_LOGON_FAILURE`.
  3. **`PIPE_CLIENT` reference & thread leak on early error paths (`qrexec-agent.c:1330-1368`):**
     `QpsConnectClient` increments `client->RefCount` for `ClientConnectedCallback`, requiring `PipeClientThread` to call `QpsDisconnectClient(ctx->server, ctx->id)`. Patch `0002` added `QpsDisconnectClient` only inside `if (SetRequestUser(...) != ERROR_SUCCESS)`, leaving early failures (`!context`, `QpsRead`, and the new `ReadClientString` `ERROR_INVALID_DATA` checks) jumping to `cleanup:` without disconnecting — leaking `PIPE_CLIENT`, its two `CMQ_BUFFER`s, `client->Token`, and worker threads.
- **Deterministic QA Reproducer (`verify-gemini-s7/qa/harnesses/qa_f1.c`):**
  ```text
  [s7]     msa-user-session1: status=122 triggerSent=0 resolvedUser='' disconnects=1 -> FAIL
  [gemini] msa-user-session1: status=0 triggerSent=1 resolvedUser='alice' disconnects=1 -> PASS
  [s7]     invalid-string-disconnect-leak: status=13 disconnects=0 (expected 1) -> FAIL
  [gemini] invalid-string-disconnect-leak: status=13 disconnects=1 (expected 1) -> PASS
  ```
- **Surgical Fix Diff (on top of Lane S7 `fix/security-hardening`):**
  ```diff
  --- a/qubes-windows-utils/src/pipe-server.c
  +++ b/qubes-windows-utils/src/pipe-server.c
  @@ -344,7 +344,7 @@ static DWORD WINAPI QpsReaderThread(
           if (!client->Token && ImpersonateNamedPipeClient(pipe))
           {
  -            if (!OpenThreadToken(GetCurrentThread(), TOKEN_QUERY, TRUE, &client->Token))
  +            if (!OpenThreadToken(GetCurrentThread(), TOKEN_QUERY | TOKEN_IMPERSONATE, TRUE, &client->Token))
                   client->Token = NULL;
               if (!RevertToSelf())
                   exit(win_perror("RevertToSelf"));

  --- a/qubes-windows-utils/src/exec.c
  +++ b/qubes-windows-utils/src/exec.c
  @@ -173,7 +173,7 @@ DWORD CreatePipedProcessAsUser(
  -        if (!userToken || wcscmp(loggedUserName, userName))
  +        if (!userToken || _wcsicmp(loggedUserName, userName) != 0)

  --- a/qubes-core-agent-windows/src/qrexec-agent/qrexec-agent.c
  +++ b/qubes-core-agent-windows/src/qrexec-agent/qrexec-agent.c
  @@ -1263,11 +1263,12 @@ static DWORD SetRequestUser(IN PIPE_SERVER server, IN LONGLONG id, IN OUT PSERVI
       SECURITY_IMPERSONATION_LEVEL level;
       WCHAR name[UNLEN + 1];
  -    WCHAR domain[DNLEN + 1];
  +    WCHAR domain[MAX_PATH];
       DWORD cchName = ARRAYSIZE(name);
       DWORD cchDomain = ARRAYSIZE(domain);
       SID_NAME_USE sidType;
       DWORD size;
  +    BOOL gotName = FALSE;
  ...
       if (IsWellKnownSid(tokenUser.User.User.Sid, WinLocalSystemSid))
           goto end;
   
  -    if (!LookupAccountSidW(NULL, tokenUser.User.User.Sid, name, &cchName, domain, &cchDomain, &sidType))
  +    // Resolve the logon session's user name the same way GetLoggedOnUserToken() does in exec.c
  +    // so Microsoft Account / CloudAP sessions match GetUserNameW() rather than a UPN.
  +    if (ImpersonateLoggedOnUser(token))
       {
  -        status = GetLastError();
  -        goto end;
  +        gotName = GetUserNameW(name, &cchName);
  +        if (!RevertToSelf())
  +            exit(win_perror("RevertToSelf"));
  +    }
  +
  +    if (!gotName)
  +    {
  +        cchName = ARRAYSIZE(name);
  +        if (!LookupAccountSidW(NULL, tokenUser.User.User.Sid, name, &cchName, domain, &cchDomain, &sidType))
  +        {
  +            status = GetLastError();
  +            goto end;
  +        }
       }
   
       // qrexec-wrapper would run the handler as SYSTEM
  -    if (wcscmp(name, L"(null)") == 0)
  +    if (_wcsicmp(name, L"(null)") == 0)
       {
           status = ERROR_ACCESS_DENIED;
           goto end;
       }
   
  -    if (wcscmp(request->UserName, name) != 0)
  +    if (_wcsicmp(request->UserName, name) != 0)
  ...
   DWORD WINAPI PipeClientThread(PVOID param)
   {
       struct CLIENT_CONTEXT* ctx = (struct CLIENT_CONTEXT*)param;
       DWORD status = ERROR_OUTOFMEMORY;
       PSERVICE_REQUEST context;
  +    BOOL clientConnected = TRUE;
  ...
       status = SetRequestUser(ctx->server, ctx->id, context);
       if (ERROR_SUCCESS != status)
       {
           win_perror2(status, "checking client identity");
  -        QpsDisconnectClient(ctx->server, ctx->id);
           goto cleanup;
       }
  ...
       QpsDisconnectClient(ctx->server, ctx->id);
  +    clientConnected = FALSE;
  ...
   cleanup:
  +    if (clientConnected)
  +        QpsDisconnectClient(ctx->server, ctx->id);
  ```

---

#### `F2` (`qubes.OpenURL` Handler `open-url.c`) — **PASS (with Surgical Hardening Diff)**

- **Patch reviewed:** `qubes-core-agent-windows` `0001` (`a8cdacc`).
- **URL allowlist & edge-case checks:**
  - `https://example.com/path?a=1&b=2#frag`: **WORKS** (`_strnicmp` matches `"https://"`, all characters are printable ASCII without `"`, passed directly to `ShellExecuteA(NULL, "open", Url, ...)` without `cmd.exe` metacharacter expansion).
  - Relative URLs (`http:foo`, `https:foo`, `http:/foo`) and non-web schemes (`file:`, `ms-settings:`, `search-ms:`, UNC `\\...`, local paths): **BLOCKED** (`allowedPrefixes` requires `"http://"`, `"https://"`, or `"ftp://"`).
  - Leading whitespace, `\r`/`\n` line injection, NUL/control bytes `< 0x20`, `0x7f`, and `"`: **BLOCKED**.
- **Hardening gap identified:**
  `IsAllowedUrl` checks `if (*c == '"' || (unsigned char)*c < 0x20 || *c == 0x7f)` and passes `Url` to narrow `ShellExecuteA` (`CP_ACP`). This permits:
  1. **Raw ASCII space `0x20` (`' '`):** Never valid in an RFC 3986 URI (spaces are `%20`), and splits command-line arguments in any custom protocol handler registered with an unquoted `%1` (without `--single-argument`).
  2. **Backslash `'\\'`:** A trailing `'\\'` immediately before a closing quote in a multi-argument `"%1" --flag` command template escapes the closing `"` under `CommandLineToArgvW` rules.
  3. **High bytes `>= 0x80` in `ShellExecuteA` (`CP_ACP`):** On East Asian DBCS Windows locales (`CP932`, `CP936`, `CP949`, `CP950`), a trailing lead byte such as `0x81` before `"` in `"%1"` can pair with `0x22` (`"`) during ANSI-to-Unicode conversion, swallowing the closing quote.
- **Deterministic QA Trace (`verify-gemini-s7/qa/harnesses/qa_f2.c`):**
  ```text
  [s7]     query-and-fragment     ret=0 ShellExecuteA=1 -> PASS
  [gemini] query-and-fragment     ret=0 ShellExecuteA=1 -> PASS
  [s7]     relative-http-colon    ret=87 ShellExecuteA=0 -> PASS
  [gemini] relative-http-colon    ret=87 ShellExecuteA=0 -> PASS
  [s7]     space-arg-split        ret=0 ShellExecuteA=1 -> FAIL
  [gemini] space-arg-split        ret=87 ShellExecuteA=0 -> PASS
  [s7]     dbcs-lead-byte         ret=0 ShellExecuteA=1 -> FAIL
  [gemini] dbcs-lead-byte         ret=87 ShellExecuteA=0 -> PASS
  [s7]     trailing-backslash     ret=0 ShellExecuteA=1 -> FAIL
  [gemini] trailing-backslash     ret=87 ShellExecuteA=0 -> PASS
  ```
- **Surgical Hardening Diff:**
  ```diff
  --- a/qubes-core-agent-windows/src/qubes-rpc-services/open-url/open-url.c
  +++ b/qubes-core-agent-windows/src/qubes-rpc-services/open-url/open-url.c
  @@ -40,7 +40,7 @@ static BOOL IsAllowedUrl(IN const char *url)
       for (const char *c = url; allowed && *c; c++)
       {
  -        if (*c == '"' || (unsigned char)*c < 0x20 || *c == 0x7f)
  +        if (*c == '"' || *c == '\\' || (unsigned char)*c <= 0x20 || (unsigned char)*c >= 0x7f)
               allowed = FALSE;
       }
  ```

---

#### `F8` (`qubes.OpenInVM` Handler `vm-file-editor.c`) — **FIX REQUIRED**

- **Patch reviewed:** `qubes-core-agent-windows` `0006` (`9e79356`).
- **How `AssocIsDangerous` handles the queried extensions on Windows 10/11:**
  - `shlwapi!AssocIsDangerous(pszAssoc)` returns `TRUE` iff `AssocGetUrlAction(pszAssoc) == URLACTION_SHELL_EXECUTE_HIGHRISK` (`0x1806`).
  - `.exe`, `.lnk`, `.hta`, `.bat`, `.cmd`, `.vbs`, `.msi` (along with `.url`, `.scf`, `.sct`, `.chm`, `.reg`, `.cpl`, `.msc`, `.wsf`, `.wsh`, `.js`, `.jse`, `.vbe`, `.pif`, `.scr`, `.com`, `.inf`) are in `AssocGetUrlAction`'s built-in high-risk extension table and are unconditionally blocked.
  - `.ps1` maps to `HKCR\Microsoft.PowerShellScript.1`, which sets `EditFlags = 0x00020000` (`FTA_AlwaysUnsafe`) on default Windows 10/11 installations, causing `AssocIsDangerous(L".ps1")` to return `TRUE` (note: default `.ps1` `open` verb is `notepad.exe`; if a third-party editor overwrites the `.ps1` ProgID without `FTA_AlwaysUnsafe`, `open` opens that editor unless an interpreter was bound without `FTA_AlwaysUnsafe`).
  - `.pdf`, `.txt`, `.png`, `.docx` are neither in the high-risk table nor marked `FTA_AlwaysUnsafe` nor matched by `SaferiIsExecutableFileType`, so `AssocIsDangerous` returns `FALSE` and they open normally.
- **Three concrete bugs / regressions / gaps found in Patch `0006`:**
  1. **Extensionless file regression on real Windows (masked by Lane S7's mock):**
     In real Windows `shlwapi!AssocGetUrlAction`, passing an **empty string `L""`** or `L"."` returns `URLACTION_SHELL_EXECUTE_HIGHRISK`, so `AssocIsDangerous(L"")` returns **`TRUE`**. For any extensionless file (`README`, `Makefile`, `LICENSE`), `PathFindExtension(filePath)` returns a pointer to the terminating NUL (`L""`), causing `vm-file-editor` to refuse all extensionless files. Lane S7's harness missed this because its mock `is_unsafe(L"")` returned `FALSE`.
  2. **Missing `\` path separator in `GetTempFilePath` (`vm-file-editor.c:155`) + `"..."` dot-stripping interaction:**
     `GetTempDirectory` returns `%TEMP%\<uuid>` **without** a trailing `\`, and `GetTempFilePath` formats `StringCchPrintf(fullPath, cchFullPath, L"%s%s", *tempDirPath, fileName)` — creating `%TEMP%\<uuid>report.docx` in `%TEMP%` rather than inside the UUID directory. Worse, with Patch `0006`'s trailing-dot loop, a filename of `"."` or `"..."` becomes `""`, so `fullPath` equals `*tempDirPath` (the directory itself) and `cleanup:` calls `DeleteFile(tempDir)`.
  3. **Modern Windows 10/11 dangerous shell extensions not in legacy `AssocIsDangerous`:**
     `AssocGetUrlAction`'s hardcoded table dates from Windows XP SP2 / IE6, and Microsoft's own Windows 11 Smart App Control dangerous-extension list adds modern shell handlers whose ProgIDs may lack `FTA_AlwaysUnsafe`, including `.settingcontent-ms`, `.appref-ms` (ClickOnce), `.diagcab`, `.msix`/`.msixbundle`/`.appx`/`.appxbundle`/`.appinstaller`, `.library-ms`/`.search-ms`/`.searchconnector-ms`, `.xll`/`.wll` (Excel/Word native DLL add-ins), `.rdp`, `.website`, `.iso`/`.vhd`/`.vhdx`, and `.py`/`.pyw`/`.jar`.
- **Deterministic QA Reproducer (`verify-gemini-s7/qa/harnesses/qa_f8.c`):**
  ```text
  [s7]     readme-extensionless   ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> FAIL
  [gemini] readme-extensionless   ret=0 ShellExecuteEx=1 path="C:\Users\user\AppData\Local\Temp\11111111-1111-1111-1111-111111111111\README" sep=1 -> PASS
  [s7]     docx-regression        ret=0 ShellExecuteEx=1 path="C:\Users\user\AppData\Local\Temp\11111111-1111-1111-1111-111111111111report.docx" sep=0 -> FAIL
  [gemini] docx-regression        ret=0 ShellExecuteEx=1 path="C:\Users\user\AppData\Local\Temp\11111111-1111-1111-1111-111111111111\report.docx" sep=1 -> PASS
  [s7]     ps1-blocked            ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  [gemini] ps1-blocked            ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  [s7]     msi-blocked            ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  [gemini] msi-blocked            ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  [s7]     settingcontent-ms      ret=0 ShellExecuteEx=1 path="C:\Users\user\AppData\Local\Temp\11111111-1111-1111-1111-111111111111exploit.settingcontent-ms" sep=0 -> FAIL
  [gemini] settingcontent-ms      ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  [s7]     excel-xll-addin        ret=0 ShellExecuteEx=1 path="C:\Users\user\AppData\Local\Temp\11111111-1111-1111-1111-111111111111addin.xll" sep=0 -> FAIL
  [gemini] excel-xll-addin        ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  [s7]     only-dots              ret=5 ShellExecuteEx=0 path="(none)" sep=1 -> FAIL
  [gemini] only-dots              ret=1 ShellExecuteEx=0 path="(none)" sep=1 -> PASS
  ```
- **Surgical Fix Diff:**
  ```diff
  --- a/qubes-core-agent-windows/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
  +++ b/qubes-core-agent-windows/src/qubes-rpc-services/vm-file-editor/vm-file-editor.c
  @@ -132,6 +132,12 @@ WCHAR *GetTempFilePath(OUT WCHAR **tempDirPath)
       for (size_t len = strlen(fileNameUtf8); len > 0 && fileNameUtf8[len - 1] == '.'; len--)
           fileNameUtf8[len - 1] = '\0';
   
  +    if (fileNameUtf8[0] == '\0')
  +    {
  +        fprintf(stderr, "Empty file name\n");
  +        return NULL;
  +    }
  +
       WCHAR* fileName;
       size_t cchFileName;
  ...
  -    size_t cchFullPath = cchTempDirPath + cchFileName + 1;
  +    size_t cchFullPath = cchTempDirPath + 1 + cchFileName + 1;
       WCHAR* fullPath = malloc(sizeof(WCHAR) * cchFullPath);
       if (!fullPath)
           exit(ERROR_OUTOFMEMORY);
   
  -    StringCchPrintf(fullPath, cchFullPath, L"%s%s", *tempDirPath, fileName);
  +    StringCchPrintf(fullPath, cchFullPath, L"%s\\%s", *tempDirPath, fileName);
       return fullPath;
   }
  ...
  +static BOOL IsDangerousFileExtension(IN const WCHAR *filePath)
  +{
  +    static const WCHAR *const extraBlocked[] = {
  +        L".settingcontent-ms", L".appref-ms", L".diagcab",
  +        L".msix", L".msixbundle", L".appx", L".appxbundle", L".appinstaller",
  +        L".library-ms", L".search-ms", L".searchconnector-ms",
  +        L".rdp", L".website", L".xll", L".wll",
  +        L".iso", L".vhd", L".vhdx", L".py", L".pyw", L".jar"
  +    };
  +    const WCHAR *ext = PathFindExtension(filePath);
  +    if (!ext || *ext == L'\0')
  +        return FALSE;
  +    if (AssocIsDangerous(ext))
  +        return TRUE;
  +    for (size_t i = 0; i < ARRAYSIZE(extraBlocked); i++)
  +    {
  +        if (_wcsicmp(ext, extraBlocked[i]) == 0)
  +            return TRUE;
  +    }
  +    return FALSE;
  +}
  ...
  -    if (AssocIsDangerous(PathFindExtension(filePath)))
  +    if (IsDangerousFileExtension(filePath))
  ```

---

#### `F3` (`qubes-windows-utils` `log.c` Format String) — **PASS**

- **Patch reviewed:** `qubes-windows-utils` `0002` (`a68d01c`).
- **Verification:** Checked every `fwprintf`/`wprintf`/`fprintf` call across `qubes-windows-utils/src/`. Only `log.c:525` (`fwprintf(stderr, prefixBuffer)`) and `log.c:527` (`fwprintf(stderr, g_Buffer)`) passed formatted buffers as format strings; changing both to `fwprintf(stderr, L"%s", ...)` matches the existing no-logfile branch at `log.c:545-546` (under MSVC/UCRT wide printf semantics, `%s` in `fwprintf` takes `const wchar_t *`). Clean, minimal, zero regressions.

#### `F4` (`wait-for-logon.c` Off-by-One Stack Write) — **PASS**

- **Patch reviewed:** `qubes-core-agent-windows` `0003` (`22fe5aa`).
- **Verification:** `pszExpectedUserUtf8` is `char[USERNAME_LENGTH + 1]` (`21` bytes, `USERNAME_LENGTH == 20` in `<wtsapi32.h>`). Verified against `qubes-core-qrexec/agent/qrexec-agent.c:583-585` (which writes `username` + `"\n"`): even for a maximum-length 20-byte ASCII username `"ABCDEFGHIJKLMNOPQRST\n"`, reading `sizeof(pszExpectedUserUtf8) - 1` (`20` bytes) reads the full 20-byte username and writes `'\0'` at index `20` in bounds. Clean, zero regressions.

#### `F5` (`qubes-gui-agent-windows` `vchan-handlers.c` Keycode Bounds) — **PASS**

- **Patch reviewed:** `qubes-gui-agent-windows` `0001` (`a3353fb`).
- **Verification:** Confirmed in `gui-agent/xorg-keymap.h` that both `g_KeycodeToScancode[256]` and `g_KeycodeName[256]` are declared as 256-element arrays, and `SynthesizeKeycode` is the sole function indexing them with `keyMsg.keycode` (`UINT`). Ignoring `keycode >= ARRAYSIZE(g_KeycodeToScancode)` prevents OOB reads in both `g_KeycodeToScancode` (`:173`) and `g_KeycodeName` (`:186`) without affecting valid X11 keycodes (`8..255`). Clean, zero regressions.

#### `F6` (`qrexec-agent.c` Daemon Message Size & NUL Checks) — **PASS**

- **Patch reviewed:** `qubes-core-agent-windows` `0004` (`347669d`).
- **Verification:** Checked against Linux `qubes-core-qrexec/agent/qrexec-agent.c:600-608, 721-728`. In `ReceiveExecParams(int bufferSize)`, `bufferSize <= (int)sizeof(struct exec_params)` (`8`) rejects both truncated headers (`0..8`) and `uint32_t` lengths `> INT_MAX` (which convert to negative `int`), and `params->cmdline[bufferSize - sizeof(struct exec_params) - 1] = '\0'` overwrites the protocol's trailing NUL slot without truncating valid strings. `HandleServiceRefused` enforces `header->len == sizeof(serviceParams)` (`32`) before reading into the stack struct and NUL-terminates `serviceParams.ident[31]`. On error, `HandleDaemonMessage` returns non-zero and `WatchForEvents` (`:1164-1169`) exits the daemon loop rather than reading desynchronized vchan stream data. Clean, zero regressions.

#### `F7` (`qrexec-wrapper.c` Peer `MSG_DATA_STDERR` NUL Termination) — **PASS**

- **Patch reviewed:** `qubes-core-agent-windows` `0005` (`9d70896`).
- **Verification:** Confirmed `HandleRemoteData` is reachable only from `HandleDataMessage` (`:564, 568, 572`), which has already enforced `header.len <= MAX_DATA_CHUNK` (`4096`) at `:509` and handled `header.len == 0` at `:516`. Allocating `MAX_DATA_CHUNK + 1` (`4097` bytes) and writing `((char*)buffer)[header->len] = '\0'` before `LogInfo("STDERR from vchan: %S", buffer)` is always in bounds (`1..4096`). Clean, zero regressions.

#### `F9` (`qubes-windows-utils` `pipe-server.c` `QpsConnect` Pipe Name Terminator) — **INCOMPLETE FIX**

- **Patch reviewed:** `qubes-windows-utils` `0003` (`9d9bad2`).
- **What remains broken in `QpsConnect` (`pipe-server.c:918-936`):**
  1. **Partial `ReadFile` on byte-mode pipe leaves stack memory uninitialized:** As `pipe-server.c:275` itself notes, `ReadFile` on a synchronous byte-mode named pipe returns as soon as *any* single write completes (`read < cbWritePipeName`). If a local process squatting on a QWT pipe sends `cbWritePipeName = 40` and then writes 18 bytes without a NUL, `ReadFile` succeeds with `read = 18`, and `writePipeName[cbWritePipeName / 2] = L'\0'` terminates at index `20`, leaving `writePipeName[9..19]` as uninitialized stack memory passed to `CreateFileW` and `LogDebug`. Similarly, the first `ReadFile` does not check `read == sizeof(cbWritePipeName)`.
  2. **Handle leak + zero-size edge case:** When `cbWritePipeName > sizeof(writePipeName) - 2 || cbWritePipeName % 2 != 0`, `QpsConnect` returns `ERROR_INTERNAL_ERROR` **without** `CloseHandle(*ReadPipe)`, and `cbWritePipeName == 0` is accepted.
- **Deterministic QA Reproducer (`verify-gemini-s7/qa/harnesses/qa_f9.c`):**
  ```text
  [s7]     partial-read-uninit-stack: status=0 creates=2 opened_len=9 closed=0 -> FAIL
  [gemini] partial-read-uninit-stack: status=1 creates=1 opened_len=0 closed=1 -> PASS
  [s7]     oversized-name-handle-leak: status=1359 closed=0 (expected 1) -> FAIL
  [gemini] oversized-name-handle-leak: status=1359 closed=1 (expected 1) -> PASS
  ```
- **Surgical Fix Diff:**
  ```diff
  --- a/qubes-windows-utils/src/pipe-server.c
  +++ b/qubes-windows-utils/src/pipe-server.c
  @@ -882,7 +882,6 @@ DWORD QpsConnect(
       DWORD status;
       WCHAR writePipeName[256];
       DWORD cbWritePipeName;
  -    DWORD read;
  ...
       // Read the second pipe name from the server.
  -    if (!ReadFile(*ReadPipe, &cbWritePipeName, sizeof(cbWritePipeName), &read, NULL))
  +    if (!QioReadBuffer(*ReadPipe, &cbWritePipeName, sizeof(cbWritePipeName)))
       {
           CloseHandle(*ReadPipe);
           return win_perror("reading size of write pipe name");
       }
   
  -    if (cbWritePipeName > sizeof(writePipeName) - 2 || cbWritePipeName % 2 != 0)
  +    if (cbWritePipeName == 0 || cbWritePipeName > sizeof(writePipeName) - sizeof(WCHAR) || cbWritePipeName % sizeof(WCHAR) != 0)
       {
  +        CloseHandle(*ReadPipe);
           LogError("invalid pipe name size from server (%u)", cbWritePipeName);
           return ERROR_INTERNAL_ERROR;
       }
   
  -    if (!ReadFile(*ReadPipe, writePipeName, cbWritePipeName, &read, NULL))
  +    if (!QioReadBuffer(*ReadPipe, writePipeName, cbWritePipeName))
       {
           CloseHandle(*ReadPipe);
           return win_perror("reading write pipe name");
       }
  -    writePipeName[cbWritePipeName/2] = L'\0';
  +    writePipeName[cbWritePipeName / sizeof(WCHAR)] = L'\0';
  ```
- **Full Regression Check:** Re-ran all 9 original Lane S7 test harnesses (`f1`–`f9`) against the combined surgical fixes in `verify-gemini-s7/qa/orig/`: **all 9 suites pass (`pre` FAIL -> `post` PASS on every security case; `pre` PASS & `post` PASS on every regression case)**.

---

## Part 2: `qubes-vmm-xen-windows-pvdrivers` Submodule Security Audit

### 1. Submodule Pinning & Freshness vs. Upstream (`qubes-vmm-xen-windows-pvdrivers` `e81f45fda982`)

| Submodule | Upstream URL | Pinned Commit in Qubes (`e81f45fda982`) | Pinned Date | Upstream `master` HEAD (2026-12-04) | Commits Behind Upstream `master` |
|---|---|---|---|---|---|
| `xenbus` | `https://github.com/omeg/xenbus` (fork of `xenbits.../xenbus.git`) | `1647577a1f2efbbb65c14c62c09b457f5755d1b5` (`omeg/batch-gnttab-hypercalls`) | 2026-08-18 | `d3048f97be29` (`xenbits`) / `55ea01ca5883` (`omeg` v2) | 1 custom Qubes commit ahead; **27 commits behind `xenbits/master`** |
| `xeniface` | `https://xenbits.xen.org/git-http/pvdrivers/win/xeniface.git` | `7b8732cba3e06aec0e19498460a68e02ed04689f` | 2026-06-25 | `858d09157c70` | **42 commits behind** (incl. 12 Oct 2026 kernel memory-safety fixes) |
| `xennet` | `https://xenbits.xen.org/git-http/pvdrivers/win/xennet.git` | `cea857289225e747d0624a15af4305923a37a8a8` | 2026-05-20 | `8df80054cfb4` | **14 commits behind** |
| `xenvbd` | `https://xenbits.xen.org/git-http/pvdrivers/win/xenvbd.git` | `db1af4dede929dd990e1ba3d515f9fead526610b` | 2026-06-09 | `df4cd2c55715` | **40 commits behind** (incl. Nov 2026 grant-reclaim fixes) |
| `xenvif` | `https://xenbits.xen.org/git-http/pvdrivers/win/xenvif.git` | `94853a036fb318fb1eec481ac3fb9d01d0a90cdf` | 2026-07-29 | `c042e3b5beb1` | **38 commits behind** (incl. Sep–Oct 2026 OOB/UAF fixes) |

**Qubes custom code in `qubes-vmm-xen-windows-pvdrivers`:**
- The top-level repository contains no `.patch` files applied during build (`vs2022/pvdrivers/build.ps1` builds each submodule tree directly with EWDK).
- The sole Qubes-specific driver modification inside the submodules is `omeg/xenbus` commit `1647577a1f2e` (*"Use batched hypercalls for mapping foreign pages"*, Rafał Wojdyła), which replaces single-page `GrantTableMapForeignPage` / `GrantTableUnmapForeignPage` calls with 256-entry `GNTTABOP_map_grant_ref` / `GNTTABOP_unmap_grant_ref` batches in `xenbus/src/xen/grant_table.c` and `xenbus/src/xenbus/gnttab.c`.

---

### 2. Windows Device Object & WMI ACL Audit (`SDDL_DEVOBJ_SYS_ALL_ADM_ALL` Check)

Checked every `IoCreateDevice`, `IoRegisterDeviceInterface`, `IoCreateSymbolicLink`, `.inf`, and `.mof` across all 5 submodules:

1. **`xeniface.sys` usermode device interface (`GUID_INTERFACE_XENIFACE`):**
   - `FdoCreate` (`xeniface/src/xeniface/fdo.c:2356-2409`) calls `IoCreateDevice(..., DeviceName = NULL, FILE_DEVICE_UNKNOWN, FILE_DEVICE_SECURE_OPEN, FALSE, &FunctionDeviceObject)` and exposes `GUID_INTERFACE_XENIFACE` (`{b2cfb085-aa5e-47e1-8bf7-9793f3154565}`) via `IoRegisterDeviceInterface(PhysicalDeviceObject, ...)`.
   - `xeniface/src/xeniface.inf:87-90` sets:
     ```ini
     [XenIface_Inst.HW.AddReg]
     HKR,,Security,,"D:P(A;;GA;;;SY)(A;;GA;;;BA)"  ; SDDL_DEVOBJ_SYS_ALL_ADM_ALL
     ```
   - `XenIfaceIoctl` (`xeniface/src/xeniface/ioctls.c:258`) additionally enforces `WdmlibIoValidateDeviceIoControlAccess(Irp, FILE_READ_ACCESS | FILE_WRITE_ACCESS)`.
   - **Result:** `xeniface` is **NOT** world-accessible; opening `GUID_INTERFACE_XENIFACE` (and issuing any `IOCTL_XENIFACE_*`) requires **`NT AUTHORITY\SYSTEM` or `BUILTIN\Administrators`**. (In QWT, `qrexec-agent.exe`, `qrexec-wrapper.exe`, `gui-agent.exe`, and `qubesdb-daemon.exe` run as `SYSTEM` and open vchan/xeniface handles on behalf of user-session RPC helpers.)
2. **`xenbus.sys`, `xenfilt.sys`, `xenvbd.sys`, `xencrsh.sys`, `xenvif.sys`, `xennet.sys`:**
   - All `IoCreateDevice` calls (`xenbus/fdo.c:5812`, `xenbus/pdo.c:2018`, `xenfilt/fdo.c:1549`, `xenfilt/pdo.c:1649`, `xenvif/fdo.c:3236`, `xenvif/pdo.c:2710`) pass `DeviceName = NULL` with `FILE_DEVICE_SECURE_OPEN`, register no usermode `GUID_INTERFACE_*`, and create no `\DosDevices` symbolic links (`xenvbd`/`xennet` are StorPort/NDIS miniports).
3. **`xeniface.sys` WMI GUID ACL mismatch (see `PV-F5` below):**
   - `WmiRegInfo` (`xeniface/src/xeniface/wmi.c:3980-4012`) registers 4 WMI GUIDs: `XenStoreBase`, `XenStoreSession`, `XenStoreWatchEvent`, and `XenStoreUnsuspendedEvent`.
   - `xeniface/src/xeniface.inf:76-84` applies `Security="O:BAG:BAD:(A;;GA;;;BA)(A;;GA;;;SY)"` (`SYSTEM` + `Administrators`) to `XenStoreNodes`, `XenStoreSession`, and `XenStoreBase` — **protecting all WMI methods (`AddSession`, `GetValue`, `SetValue`, `RemoveValue`, etc.) from standard users**, but **omitting** `XenStoreWatchEvent` and `XenStoreUnsuspendedEvent`.

---

### 3. Ranked PV-Driver Findings Ledger (`PV-F1` – `PV-F7`)

> **QSB Threat-Model Note:** QWT (`qubes-windows-tools`) is an optional package not installed in default Qubes OS installations, and no live Windows qube was available in the lab to record a live kernel trace. Under the workspace rules, `PV-F1` and `PV-F2` cross genuine Qubes inter-VM boundaries (`NetVM -> Windows AppVM` and `untrusted qvm-block backend -> Windows AppVM`) and warrant upstream Xen/QWT security coordination, while `PV-F3`–`PV-F7` are intra-VM (`Admin/SYSTEM -> Ring-0 Kernel` under Secure Boot/HVCI, or standard-user WMI event observation).

#### `PV-F1` (HIGH for QWT users, Cross-VM: Untrusted NetVM -> Windows Kernel) — Unfixed Upstream `xenvif` RX Ring `offset`/`status` Out-of-Bounds Read, NULL Dereference & Grant-Retention UAF

- **Location:** `xenvif/src/xenvif/receiver.c:1741-1748, 1932-1941, 2085-2251` and `xenvif/src/xenvif/transmitter.c:3730-3737, 3810-3825, 4085-4097` (present in both Qubes's pinned `94853a036fb3` **and** upstream `xenbits.xen.org` `master` `c042e3b5beb1`).
- **Trust boundary:** In Qubes OS, a Windows HVM qube with PV drivers uses `xenvif.sys` + `xennet.sys` to communicate over Xen shared rings/grants with `FrontendGetBackendDomain(Frontend)` — its NetVM (`sys-firewall` or `sys-net`), which is **untrusted** in the Qubes OS threat model.
- **Vulnerability mechanics (three distinct flaws in `ReceiverRingPoll` / ring teardown):**
  1. **Unchecked `rsp->offset` and `rsp->status` on 1-page RX MDLs (`receiver.c:2179-2188`):**
     Each RX packet buffer (`Packet->SystemMdl`, `receiver.c:207`) is a single 4 KiB page (`__AllocatePage()`) mapped into Windows kernel System PTE virtual memory (`BaseVa = Mdl->MappedSystemVa`). When `netback` posts a `netif_rx_response_t`, `ReceiverRingPoll` executes:
     ```c
     Mdl->ByteOffset = rsp->offset;   // uint16_t (0..65535) - UNCHECKED
     BaseVa += rsp->offset;
     Mdl->MappedSystemVa = BaseVa;
     Mdl->ByteCount = rsp->status;    // int16_t (0..32767 when >= 0) - UNCHECKED
     if (rsp->status < 0)
         Error = TRUE;
     ```
     Neither `rsp->offset < PAGE_SIZE` nor `(ULONG)rsp->offset + (ULONG)rsp->status <= PAGE_SIZE` is ever checked! If `netback` sets e.g. `rsp->offset = 4096` and `rsp->status = 64` (`Error == FALSE`, `Packet->Length = 64 <= MaximumFrameSize`), `ReceiverRingProcessPacket` -> `ParsePacket` -> `ReceiverRingPullup` (`receiver.c:677`) immediately executes `RtlCopyMemory(DestinationVa, SourceVa, CopyLength)` from `BaseVa + 4096` — **reading past the 1-page System PTE mapping in Windows Ring 0** (triggering an immediate `PAGE_FAULT_IN_NONPAGED_AREA` BSOD if the adjacent System PTE is unmapped, or reading adjacent kernel System PTE pages and forwarding a corrupt `MDL` into NDIS).
  2. **Unchecked `rsp_prod - rsp_cons` / NULL `Fragment` dereference in Release builds (`receiver.c:2085-2109`):**
     In Release (`free`) builds (`#define ASSERT(_EXP) do { __analysis_assume(_EXP); } while (FALSE)` in `assert.h:122`), `ReceiverRingPoll` does not check `(RING_IDX)(rsp_prod - rsp_cons) <= RING_SIZE(&Ring->Front)` or `Fragment != NULL`. If `netback` advances `rsp_prod` past unposted slots (or wraps `RING_SIZE`), `Fragment = Ring->Pending[id]` is `NULL` and line `2108` (`Mdl = Fragment->Context`) dereferences `NULL` at `DISPATCH_LEVEL`. Also, if the final response in a batch sets `NETRXF_more_data` (`EOP == FALSE`), `ReceiverRingPoll` exits the loop leaking the multi-fragment `Packet`/`Mdl` chain.
  3. **Ignored `RevokeForeignAccess` on read-write RX & ring pages (`receiver.c:1747, 1932, 2111`; `transmitter.c:3736, 4085`; `controller.c:526`):**
     RX packet buffers and TX/RX/Ctrl shared ring pages are granted **read-write** (`ReadOnly = FALSE`) to `BackendDomain`. All `XENBUS_GNTTAB(RevokeForeignAccess, ...)` calls cast the return value to `(VOID)` and release the `MDL` / physical page (`__FreePage(Ring->Mdl)` -> `MmFreePagesFromMdl`), allowing a malicious NetVM that retains its grant mapping to keep read-write access to physical RAM pages after Windows recycles them (compounded by the `xenbus` `Attempt == 101` bug in `PV-F2`).
- **Recommended remediation:** Validate `rsp->status > 0 && rsp->offset < PAGE_SIZE && (ULONG)rsp->offset + (ULONG)rsp->status <= PAGE_SIZE` (marking `Error = TRUE` and clamping `ByteOffset`/`ByteCount` to `0` otherwise); enforce `(RING_IDX)(rsp_prod - rsp_cons) <= RING_SIZE(&Ring->Front)` and `if (Fragment == NULL) break;` in Release builds; clean up incomplete `Packet` chains if `!EOP || Extra` at loop exit; and defer page release (as `xenvbd` commits `4c4192b`/`21196dd` now do) when `RevokeForeignAccess` fails.

---

#### `PV-F2` (HIGH for QWT users, Cross-VM: Untrusted `qvm-block` Backend -> Windows Kernel) — Broken Grant Revocation Check in Pinned `xenbus` + Missing Grant-Deferral Fixes in Pinned `xenvbd`

- **Location:** `xenbus/src/xenbus/gnttab.c:574-595` (pinned `1647577a1f2e`, fixed upstream in `b1ca5cab`) and `xenvbd/src/xenvbd/granter.c:309-326` + `xenvbd/src/xenvbd/ring.c:295-335, 1203-1208` (pinned `db1af4dede92`, fixed upstream in `4c4192bc` & `21196dd5`).
- **Trust boundary:** Attaching a block device from an untrusted qube (`qvm-block attach <win-qube> <untrusted-qube>:<dev>`) exposes `xenvbd.sys` to an untrusted `blkback` domain.
- **Vulnerability mechanics:**
  1. In Qubes's pinned `xenbus` (`gnttab.c:574-595`), `GnttabRevokeForeignAccess` runs:
     ```c
     Attempt = 0;
     while (Attempt++ < 100) {
         ...
         if (InterlockedCompareExchange16(flags, New, Old) == Old)
             break;
         SchedYield();
     }
     status = STATUS_UNSUCCESSFUL;
     if (Attempt == 100)
         goto fail1;
     RtlZeroMemory(&Frame->Entry[Index], sizeof (grant_entry_v1_t));
     ```
     When a foreign backend holds a grant mapped (`GTF_reading | GTF_writing` set), all 100 CAS iterations fail and the post-increment on the terminating `Attempt++ < 100` check leaves **`Attempt == 101`**! Consequently, `if (Attempt == 100)` evaluates to **`FALSE`**, zeroing the guest grant-table slot, returning `Entry` to the slab cache for reuse, and **returning `STATUS_SUCCESS`** while Xen still maintains the backend's active host mapping to that physical page! (Conversely, if revocation succeeded on the 100th try, `Attempt == 100` falsely failed!)
  2. Even with `b1ca5ca` applied, pinned `xenvbd` (`db1af4de`) only checked `RevokeForeignAccess` inside a debug `ASSERT(NT_SUCCESS(status))` (`granter.c:323`) and immediately completed the SRB (`__BlkifRingCompleteSrb`), returning read-write physical pages (`BLKIF_OP_READ` buffers / bounce pages / ring pages) to Windows while `blkback` still mapped them.
- **Recommended remediation:** Update `xenbus` past `b1ca5cabe0a7` and `xenvbd` past `21196dd562fa` / `4c4192bc9244`.

---

#### `PV-F3` (MEDIUM, Intra-VM Admin/SYSTEM -> Ring-0 Kernel / HVCI Boundary) — Unfixed Upstream `xeniface` WMI `USHORT` Integer Overflows, Unchecked `DataBlockOffset`, and NULL Dereference

- **Location:** `xeniface/src/xeniface/wmi.c` (present in both pinned `7b8732cba3e0` **and** upstream `master` `858d09157c70`).
- **Reachability:** Reachable by `BUILTIN\Administrators` or `SYSTEM` inside the Windows qube (`XenStoreBase` / `XenStoreSession` WMI methods). Under Windows Secure Boot / Driver Signature Enforcement / HVCI, usermode Administrators are barred from executing arbitrary Ring-0 code, making signed PV-driver Ring-0 memory corruption a kernel boundary violation (and BYOVD candidate).
- **Four distinct Ring-0 bugs verified in `wmi.c`:**
  1. **`AccessWmiBuffer` 16-bit `USHORT` wraparound (`wmi.c:709-729, 762-784`):**
     In both `case WMI_STRING:` and `case WMI_STRINGOFFSET:`, `strsize` is a 16-bit `USHORT`:
     ```c
     strsize = *(USHORT*)position;   // e.g. 0xFFFE (65534) or 0xFFFF (65535)
     strsize += sizeof(USHORT);      // WRAPS in 16-bit USHORT to 0 or 1!
     if (position + strsize > endbuffer)
         overflow = TRUE;            // bypassed on a 4-byte input buffer!
     ```
     Subsequent `GetCountedUTF8String` / `GetCountedUnicodeString` reads `*(USHORT*)location` (`65,534` bytes) past the end of `InBuffer` in kernel `NonPagedPool`.
  2. **`GetUTF8String` / `CountBytesUtf16FromUtf8` / `WriteCountedUTF8String` 16-bit `USHORT bytecount` integer overflow + OOB UTF-16/UTF-8 reads (`wmi.c:138-189, 298-312, 351-383, 459-488`):**
     In `GetUTF8String` (`wmi.c:358-380`), `USHORT bytecount = 0;` accumulates up to 3 UTF-8 bytes per `WCHAR`. For a valid `43,692`-byte (`21,846`-`WCHAR`) input string of 3-byte codepoints (`U+0800..U+D7FF`), `21,846 * 3 = 65,538` wraps `USHORT bytecount` to **`2`**, allocating `WmiAllocate(2 + 2) = 4` bytes in `NonPagedPool` (`:368`) and then writing **`65,535` bytes past that 4-byte `NonPagedPool` allocation** in `:377-380`! The inverse overflow occurs in `CountBytesUtf16FromUtf8` (`:304, 311`) / `WriteCountedUTF8String` (`:471-481`) when a XenStore value is `>= 32,768` bytes (`32768 * sizeof(WCHAR) == 0` in `USHORT`). Additionally, `Utf32FromUtf16` (`:138-145`) reads `utf16[1]` past buffer end if the final `WCHAR` is a high surrogate (`0xD800..0xDBFF`), and `Utf32FromUtf8` (`:168-188`) reads up to 3 bytes past NUL on truncated UTF-8 lead bytes.
  3. **`SessionExecuteMethod` & `BaseExecuteMethod` unchecked `Method->DataBlockOffset` / `Method->SizeDataBlock` (`wmi.c:2464-2584, 2614-2631`):**
     Neither function checks `Method->DataBlockOffset <= BufferSize` or `Method->SizeDataBlock <= BufferSize - Method->DataBlockOffset`. Setting `Method->DataBlockOffset > BufferSize` points `InBuffer` and `OutBuffer` (`Buffer + Method->DataBlockOffset`) past the WMI `SystemBuffer` in `NonPagedPool` and underflows `OutBufferSize = BufferSize - Method->DataBlockOffset` (`ULONG`) to `~4 GiB`, enabling out-of-bounds Ring-0 reads and writes.
  4. **`WmiRegInfo` NULL pointer dereference (`wmi.c:3962-3972`):**
     If `Stack->Parameters.WMI.BufferSize < sizeof(WMIREGINFO)`, `AccessWmiBuffer` sets `reginfo = NULL` and line `3970` immediately writes `reginfo->BufferSize = RequiredSize;` (Ring-0 NULL dereference).
- **Recommended remediation:** Change `strsize` and `bytecount` to `ULONG` / `SIZE_T`, bounds-check UTF-16 surrogate pairs and UTF-8 continuation bytes against remaining buffer length, validate `Method->DataBlockOffset <= BufferSize` and `Method->SizeDataBlock <= BufferSize - Method->DataBlockOffset` before dispatching WMI methods, and guard `if (reginfo != NULL)` in `WmiRegInfo`.

---

#### `PV-F4` (MEDIUM, Intra-VM Admin/SYSTEM -> Ring-0 Kernel) — 12 Upstream Kernel Memory-Safety Fixes Missing in Pinned `xeniface` (`7b8732cba3e0`)

Qubes's pinned `xeniface` (`2026-06-25`) is missing 12 kernel bug fixes merged upstream in October 2026 (`xenbits.xen.org/pvdrivers/win/xeniface.git`):

1. **`bef7beb7` (`ioctl_gnttab.c:604-613` — Ring-0 `NonPagedPool` Heap Buffer Overflow):** Legacy `IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES` allocates only `sizeof(*In)` (`24` bytes) in `NonPagedPool` and, **before** checking `NumberPages <= 1024 * 1024`, executes `memcpy(&In->References, &In1->References, NumberPages * sizeof(ULONG))`, overflowing `NonPagedPool` by up to `(InLen - 28)` bytes.
2. **`31a014c7` (`ioctl_gnttab.c:495-497` — Ring-0 NULL + `NotifyOffset` Write BSOD):** `IOCTL_XENIFACE_GNTTAB_PERMIT_FOREIGN_ACCESS_V2` with caller-supplied `Address != NULL` sets `Context->KernelVa = NULL`; on revoke or process exit with `XENIFACE_GNTTAB_USE_NOTIFY_OFFSET`, `GnttabFreeGrant` writes `((PCHAR)Context->KernelVa)[Context->NotifyOffset] = 0` (`NULL + up to 4 GiB`).
3. **`541621b2` (`ioctl_store.c:340` — 64-to-32-bit `ULONG` Truncation):** `IoctlStoreSetPermissions` checks `InLen != (ULONG)FIELD_OFFSET(..., Permissions[In->NumberPermissions])` before capping `NumberPermissions <= 255`.
4. **`b7e39452` (`ioctl_store.c:559` — `NonPagedPool` Double-Free):** `IoctlStoreAddWatch` frees `Context->Path` at `fail8` and then frees the same buffer via `Path` at `fail4`.
5. **`fe6eac7d` (`ioctl_store.c:625`, `ioctl_suspend.c:175` — Linked-List Use-After-Free):** `IoctlStoreRemoveWatch` and `IoctlSuspendDeregister` leave loop variable `Context` pointing to the last list node; if its address matches `In->Context` on a different `FileObject`, it is freed without `RemoveEntryList`, corrupting `StoreWatchList` / `SuspendList`.
6. **`29269b81` (`irp_queue.c:166` — `DISPATCH_LEVEL` `IoAllocateWorkItem` + NULL BSOD):** `CsqCompleteCanceledIrp` calls PASSIVE_LEVEL-only `IoAllocateWorkItem` at `DISPATCH_LEVEL` and passes a potentially `NULL` `WorkItem` to `IoQueueWorkItem`.
7. **`c6e2cc80` (`ioctl_gnttab.c:256, 175` — Invalid `MmUnlockPages` BSOD):** When `MmProbeAndLockPages` throws an exception, `GnttabStopSharing` calls `MmUnlockPages` on an unlocked `MDL`.
8. **`a8e3f731` (`ioctl_gnttab.c:155, 752` — `ASSERT`-Wrapped Cleanup Skipped in Release Builds):** `RevokeForeignAccess` in `GnttabStopSharing` and `UnmapForeignPages` in `IoctlGnttabMapForeignPages` `fail10` are placed inside `ASSERT(...)`, becoming no-ops in `free` (Release) builds and leaking active foreign grants/mappings!
9. **`24d57e49` (`ioctl_gnttab.c:398, 591` — Missing `EPROCESS` Reference):** `Context->Process` is stored without `ObReferenceObject` and later passed to `KeStackAttachProcess` in `CompleteGnttabIrp`.
10. **`14a09fc5` (`irp_queue.c:103` — Cross-Process / V1-V2 Collision in `CsqPeekNextIrp`):** `CsqPeekNextIrp` fails to compare `Context->Process` and `Context->UseRequestId`, allowing one process's revoke/unmap IOCTL to match and tear down another process's pending grant/map IRP at the same virtual address or `RequestId`!
11. **`3a92ea2c` (`ioctl_gnttab.c:375` — Unaligned `Address` Grants Extra Page):** `GNTTAB_PERMIT_FOREIGN_ACCESS_V2` accepts non-page-aligned `Address`, causing `IoAllocateMdl` to span an extra page and share partial adjacent page data.
12. **`999a6cd8` (`ioctl_gnttab.c:366` — V1 Grant Always Fails):** Self-assignment `In->NumberPages = In->NumberPages` leaves `NumberPages == 0`.

---

#### `PV-F5` (LOW, Intra-VM Standard User -> WMI Event Observation) — Missing WMI Security Descriptors on `XenStoreWatchEvent` and `XenStoreUnsuspendedEvent`

- **Location:** `xeniface/src/xeniface.inf:76-84` vs. `xeniface/src/xeniface/wmi.c:3980-4012` and `xeniface/src/xeniface.mof:82-98, 118-130` (unfixed upstream).
- **Details:** `xeniface.inf` protects `{1D80EB99-A1D6-4492-B62F-8B4549FF0B5E}` (`XenStoreNodes`), `{12138A69-97B2-49DD-B9DE-54749AABC789}` (`XenStoreSession`), and `{AB8136BF-8EA7-420D-ADAD-89C83E587925}` (`XenStoreBase`) with `O:BAG:BAD:(A;;GA;;;BA)(A;;GA;;;SY)`, but omits `{8C436757-56BA-4273-9E58-CA4E689260E5}` (`XenStoreWatchEvent`) and `{6456AAFA-4D71-497C-A34E-26AA995B14A4}` (`XenStoreUnsuspendedEvent`). Standard users in the Windows qube can subscribe to those WMI events in `root\wmi` and read `XenStoreWatchEvent.EventId` (the watched XenStore path) whenever a privileged WMI session's watch fires.
- **Recommended remediation:** Add `WMIInterface={8C436757-56BA-4273-9E58-CA4E689260E5},,XenIface_Inst.WMI.Security` and `WMIInterface={6456AAFA-4D71-497C-A34E-26AA995B14A4},,XenIface_Inst.WMI.Security` to `[XenIface_Inst.WMI]` in `xeniface.inf`.

---

#### `PV-F6` (LOW, Qubes Custom `omeg/xenbus` `1647577` Bug) — Valid Xen Grant Handle `0` Skipped on Partial-Batch Map Rollback

- **Location:** `xenbus/src/xen/grant_table.c:239-240, 310-323` (`GrantTableMapForeignPages` in Qubes-pinned `omeg/xenbus` `1647577a1f2e`).
- **Details:** `GrantTableMapForeignPages` initializes `Handles[i] = 0` (`:240`) and, if any op in the batch fails (`fail2:`), skips unmapping entries where `Handles[i] == 0` (`:314`). In Xen (`xen/common/grant_table.c`), grant map handles are 0-based indices into the domain's `maptrack` table — **`0` is a valid map handle**! If `ops[0]` succeeds with `handle == 0` and a subsequent page in the batch fails, `fail2` leaks the foreign grant mapping and its `FdoHole` PFN. (Fixed on unmerged branch `omeg/batch-gnttab-hypercalls-v2` `55ea01c` using `XEN_GNTTAB_INVALID_HANDLE = 0xFFFFFFFF`.)

---

#### `PV-F7` (LOW, Hardening / Local Admin XenStore & Kernel Log Fixes Missing in Pinned `xenvif`, `xenbus`, `xenvbd`)

Pinned `xenvif` (`94853a036fb3`), `xenbus` (`1647577a1f2e`), and `xenvbd` (`db1af4dede92`) are also missing the following upstream hardening/memory-safety commits:
- `xenvif` `d2fa6d9b` (`src/xenvif/pdo.c:705`): `__PdoParseAddress` writes past the 6-byte `Address->Byte` buffer if `device/vif/<N>/mac` (guest-writable XenStore subtree, writable by local Admin/SYSTEM via `xeniface`) has `> 6` hex octets.
- `xenvif` `f35970ca` (`src/xenvif/mac.c:718-738`): `__MacGetSpeed` frees `Buffer` (`XENBUS_STORE(Free, ..., Buffer)`) and then dereferences `*(Unit + 1)` and logs `Buffer` (Ring-0 Use-After-Free when `device/vif/<N>/speed` is set in XenStore).
- `xenvif` `2ce0f0f7` & `5dac47bb` (`src/xenvif/frontend.c`, `vif.c`): unchecked negative/out-of-range enum index on statistics array in Release builds.
- `xenbus` `78834ccb` (`src/xen/log.c:575`): `LogDebugPrint` copies `Ansi->Length` into fixed `Slot->Buffer` (`LOG_BUFFER_SIZE`) without truncation on long `DbgPrint` lines prefixed with `"XEN"`.
- `xenbus` `9a2ea0fb` & `f92dc24d` (`src/xenbus/store.c:525, 625`): `StoreReceiveResponse` missing runtime `Response->Header.len > XENSTORE_PAYLOAD_MAX` check in Release builds; `StoreParseWatchEvent` missing `NULL`/zero-length guard.
- `xenbus` `1427b9bb` (`src/common/registry.c:1472`, also `xenvif` `0c61248`): `RegistryAnsiToSz` truncates `Unicode.MaximumLength = (UCHAR)Partial->DataLength` (corrupting registry strings `>= 128` `WCHAR`s).
- `xenvbd` `ac00c1bf` (`src/xencrsh/store.c:722`): `StoreDirectory` allocates `Length + 1` instead of `Length + 2`, causing a 1-byte OOB read on empty directory results in `fdo.c` `__Next`.
- `xenbus` `04fb21d` / `xeniface` `858d091` / `xenvbd` `e14b6ae` / `xenvif` `c042e3b` (`thread.c:175`): `ThreadCreate` `fail3` alerts thread and closes handle without `ZwWaitForSingleObject` if `ObReferenceObjectByHandle` fails.

---

### 4. Complete `qubes-vmm-xen-windows-pvdrivers` Submodule Coverage Ledger

All 5 submodules were checked out at the exact commits pinned by `qubes-vmm-xen-windows-pvdrivers` `e81f45fda982246ee8da057596bbb3399736c59a` inside `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s7/pvdrivers/`.

#### Summary by Submodule

| Submodule | Pinned Commit | Total Files | Driver C/C++/ASM (`src/`) | Driver Headers (`include/` + `src/`) | INF / MOF | Imported Xen Public Headers | Build / Docs / Packaging | Audited Source Lines (C/C++/ASM/H/INF/MOF) |
|---|---|---|---|---|---|---|---|---|
| `xenbus` | `1647577a1f2e` | 186 | 48 | 64 | 1 | 21 | 52 | 52,224 |
| `xeniface` | `7b8732cba3e0` | 87 | 17 | 26 | 2 | 0 | 42 | 18,791 |
| `xennet` | `cea857289225` | 64 | 6 | 18 | 1 | 6 | 33 | 9,001 |
| `xenvbd` | `db1af4dede92` | 132 | 25 | 49 | 1 | 18 | 39 | 25,715 |
| `xenvif` | `94853a036fb3` | 107 | 17 | 41 | 1 | 12 | 36 | 35,198 |
| **Total** | — | **576** | **113** | **198** | **6** | **57** | **202** | **140,929** |

#### Component-Level Audit Ledger

| Submodule & Component | Files | Depth | Result & Findings |
|---|---|---|---|
| **`xeniface` — Kernel Driver (`xeniface.sys`)** | | | |
| `src/xeniface.inf`, `src/xeniface.mof` | 2 | Full read | Device SDDL `D:P(A;;GA;;;SY)(A;;GA;;;BA)` (`SDDL_DEVOBJ_SYS_ALL_ADM_ALL`) verified (`:90`); WMI security covers `XenStoreBase`/`XenStoreSession`/`XenStoreNodes` (`:77-84`) but omits `XenStoreWatchEvent` & `XenStoreUnsuspendedEvent` (**PV-F5**). |
| `include/xeniface_ioctls.h`, `include/xencontrol.h` | 2 | Full read | IOCTL definitions (`METHOD_BUFFERED` except V1/V2 gnttab grant/map `METHOD_NEITHER` with `FILE_ANY_ACCESS` gated by device SDDL + `WdmlibIoValidateDeviceIoControlAccess`). |
| `src/xeniface/ioctls.c`, `ioctls.h` | 2 | Full read | `__CaptureUserBuffer` uses `ProbeForRead` inside `try/except` copying into `NonPagedPool`; `IoctlLog` bounds `InLen <= 256` and printable chars; `XenIfaceCleanup` cleans watches/evtchns/suspend on `IRP_MJ_CLEANUP`. |
| `src/xeniface/ioctl_store.c` | 1 | Full read | `__IsValidPath` / `__IsValidStr` restrict XenStore keys/values; **PV-F4** (`541621b` `NumberPermissions` `ULONG` truncation at `:340`, `b7e3945` `Path` double-free at `:559`, `fe6eac7` `RemoveWatch` UAF at `:625`). |
| `src/xeniface/ioctl_gnttab.c`, `irp_queue.c`, `irp_queue.h` | 3 | Full read | **PV-F4** (`bef7beb` V1 `MapForeignPages` `NonPagedPool` overflow at `:604-613`, `31a014c` `GnttabFreeGrant` NULL `KernelVa` write at `:496`, `999a6cd` V1 `NumberPages` self-assign at `:366`, `3a92ea2` unaligned `Address`, `c6e2cc8` invalid `MmUnlockPages`, `a8e3f73` `ASSERT` cleanup skipped in Release, `24d57e4` missing `EPROCESS` ref, `14a09fc` `CsqPeekNextIrp` cross-process match, `29269b8` `DISPATCH_LEVEL` `IoAllocateWorkItem`). |
| `src/xeniface/ioctl_evtchn.c`, `ioctl_sharedinfo.c`, `ioctl_suspend.c` | 3 | Full read | `ioctl_evtchn.c` & `ioctl_sharedinfo.c` bounds-check `InLen`/`OutLen` and bind objects to `FileObject` with `ObReferenceObjectByHandle(..., UserMode, ...)`; `ioctl_suspend.c:175` has `SuspendDeregister` UAF (**PV-F4**, `fe6eac7`). |
| `src/xeniface/wmi.c`, `wmi.h` | 2 | Full read | **PV-F3** (unfixed upstream): `AccessWmiBuffer` `USHORT strsize` overflow (`:719, 772`), `GetUTF8String` / `CountBytesUtf16FromUtf8` `USHORT bytecount` overflow -> 64 KiB `NonPagedPool` overflow + UTF-16/UTF-8 OOB reads (`:138-189, 298-312, 358-380, 471-481`), unchecked `Method->DataBlockOffset` / `SizeDataBlock` (`:2464-2584, 2614-2631`), `WmiRegInfo` NULL deref (`:3970`), thread handle leak in `SessionCreate` (`3da736a`). |
| `src/xeniface/driver.c`, `fdo.c`, `registry.c`, `thread.c`, `util.h`, `assert.h`, `mutex.h`, `names.h`, `types.h`, `log.h` | 13 | Targeted review | `FdoCreate` (`fdo.c:2356`) unnamed FDO + `FILE_DEVICE_SECURE_OPEN`; `__AllocatePoolWithTag` (`util.h:168`) zero-initializes pool; `thread.c:175` missing wait on `fail3` (**PV-F7**). |
| **`xeniface` — Usermode (`xencontrol.dll`, `xenagent.exe`)** | | | |
| `src/xencontrol/xencontrol.c`, `xencontrol_private.h` | 2 | Full read | Thin usermode wrapper over `GUID_INTERFACE_XENIFACE`; minor `DevInfo` handle leak on `XcOpen` (`b63d6c6`). |
| `src/xenagent/service.cpp`, `xenifacedevice.cpp`, `devicelist.cpp`, `convdevice.cpp` (+ `.h`) | 8 | Full read | Runs as `SYSTEM` service; watches `control/shutdown` and `control/laptop-slate-mode` (dom0-controlled XenStore nodes) and syncs Xen wallclock time via `IOCTL_XENIFACE_SHAREDINFO_GET_TIME`. No untrusted inter-qube input. |
| `xeniface` shared bus headers (`include/*_interface.h`, `version.tmpl`) & build/docs | 49 | Build / headers | Interface definitions synced from `xenbus`; VS2019/VS2022 project files. |
| **`xenbus` — Bus, Hypercall & Filter Drivers (`xen.sys`, `xenbus.sys`, `xenfilt.sys`, `xenbus_monitor.exe`)** | | | |
| `src/xenbus.inf` | 1 | Full read | Installs `xen.sys`, `xenbus.sys`, `xenfilt.sys`, and `xenbus_monitor.exe` (`SYSTEM` service); no usermode device interfaces. |
| `src/xen/grant_table.c`, `src/xenbus/gnttab.c` | 4 | Full read | **PV-F2** (`gnttab.c:575-592` `while (Attempt++ < 100)` -> `Attempt == 101 != 100` broken grant revocation check, fixed upstream in `b1ca5ca`); **PV-F6** (`grant_table.c:239, 314` Qubes custom commit `1647577` treats valid Xen grant handle `0` as unmapped on rollback). |
| `src/xenbus/store.c`, `evtchn.c`, `evtchn_2l.c`, `evtchn_fifo.c`, `shared_info.c`, `console.c`, `balloon.c`, `cache.c`, `hash_table.c`, `range_set.c`, `dma.c`, `suspend.c`, `sync.c`, `unplug.c`, `debug.c`, `bus.c`, `fdo.c`, `pdo.c`, `driver.c`, `thread.c` (+ `.h`) | 42 | Targeted review | **PV-F7**: `store.c:525, 625` missing Release-build `XENSTORE_PAYLOAD_MAX` / NULL watch guard (`9a2ea0f`, `f92dc24`); `thread.c:175` missing wait on `fail3` (`04fb21d`). XenStore ring is shared with `dom0` (`xenstored`, trusted). |
| `src/xen/hypercall.c`, `event_channel.c`, `hvm.c`, `memory.c`, `log.c`, `bug_check.c`, `acpi.c`, `config.c`, `driver.c`, `filters.c`, `module.c`, `process.c`, `sched.c`, `system.c`, `unplug.c`, `vcpu.c`, `xen_version.c`, `amd64/hypercall_thunk.asm`, `i386/hypercall_thunk.asm`, `src/common/*` | 30 | Targeted review | **PV-F7**: `log.c:575` `LogDebugPrint` `Slot->Buffer` overrun (`78834cc`), `common/registry.c:1472` `(UCHAR)` `MaximumLength` truncation (`1427b9b`). |
| `src/xenfilt/*` (`driver.c`, `emulated.c`, `fdo.c`, `pdo.c`, `thread.c` + `.h`) | 11 | Targeted review | PCI/IDE upper filter for emulated device unplugging; local PnP/registry only, no untrusted input surface (`thread.c` `fail3` wait `04fb21d`). |
| `src/monitor/monitor.c` | 1 | Full read | `SYSTEM` service prompting active console session via `WTSSendMessage` when `HKLM\SYSTEM\CurrentControlSet\Services\xenbus_monitor\Request` (Admin/SYSTEM-only HKLM key) requests reboot; bounded `StringCchPrintf` / `RegQueryInfoKey`. |
| `xenbus` public headers (`include/*.h`, `include/xen/public/*`) & build/docs | 97 | Build / headers | Xen hypervisor public ABI headers and VS2019/VS2022 build files. |
| **`xenvif` — PV Network Class Driver (`xenvif.sys`)** | | | |
| `src/xenvif.inf` | 1 | Full read | System-class PnP driver for `XENBUS\...&DEV_VIF`; no usermode device interface. |
| `src/xenvif/receiver.c`, `transmitter.c`, `controller.c`, `parse.c`, `checksum.c`, `amd64/checksum_amd64.asm` (+ `.h`) | 11 | Full read | **PV-F1** (unfixed upstream): `receiver.c:2179-2188` unchecked `rsp->offset` & `rsp->status` on 1-page RX MDLs -> Ring-0 OOB System PTE read / BSOD in `ReceiverRingPullup` (`:677`); `:2085-2109` unchecked `rsp_prod - rsp_cons` / NULL `Fragment` deref in Release; `:1932, 2111` and `transmitter.c:3810, 4085` ignored `RevokeForeignAccess` on RW RX/ring grants. `parse.c` bounds-checks TCP/UDP/IP header pullups via `__ParsePullup`. |
| `src/xenvif/frontend.c`, `pdo.c`, `fdo.c`, `mac.c`, `vif.c`, `bus.c`, `driver.c`, `link.c`, `registry.c`, `settings.c`, `thread.c`, `assert.h`, `util.h` (+ `.h`) | 30 | Targeted review | Verified `"mac"` (`fdo.c:821`) and `"speed"` (`mac.c:714`) are read from guest `FrontendPath` (`device/vif/<N>`), whereas `BackendPath` reads (`online`, `state`, `feature-*`) parse booleans/integers via `strtol` and immediately free `Buffer`. **PV-F7**: unpulled `d2fa6d9` (`__PdoParseAddress` OOB write), `f35970c` (`__MacGetSpeed` UAF), `2ce0f0f`/`5dac47b` (stats enum OOB), `0c61248` (`registry.c` truncation). |
| `xenvif` headers (`include/*.h`, `include/xen/*`) & build/docs | 65 | Build / headers | VIF interface headers and VS2019/VS2022 build files. |
| **`xennet` — NDIS Miniport Driver (`xennet.sys`)** | | | |
| `src/xennet.inf`, `src/xennet/receiver.c`, `transmitter.c`, `adapter.c`, `miniport.c`, `driver.c`, `string.c` (+ `.h`) | 15 | Full read | Thin NDIS 6 miniport over `xenvif`'s `XENVIF_VIF_INTERFACE`; drops VLAN-tagged frames with `VlanId != 0` (`receiver.c:156`); inherits `MDL` geometry from `xenvif` (`PV-F1`). No independent ring/XenStore parsing bugs found. |
| `xennet` headers (`include/*.h`, `include/xen/*`) & build/docs | 49 | Build / headers | NDIS/VIF headers and VS2019/VS2022 build files. |
| **`xenvbd` — PV Block & Crashdump Miniport Drivers (`xenvbd.sys`, `xencrsh.sys`)** | | | |
| `src/xenvbd.inf`, `src/xenvbd/granter.c`, `ring.c`, `frontend.c`, `base64.c`, `target.c`, `adapter.c`, `driver.c`, `registry.c`, `thread.c` (+ `.h`) | 22 | Full read | **PV-F2**: pinned `db1af4de` lacks `4c4192b` & `21196dd` grant-reclaim deferral on SRB completion and ring teardown (`granter.c:318`, `ring.c:1203`). `Base64Decode` (`base64.c:105-156`) for backend `sm-data/scsi/0x12/0x80` & `0x83` inquiry overrides properly validates `StringLength % 4 == 0`, allocates `(StringLength / 4) * 3`, and bounds `Srb->DataTransferLength` on copy. `BlkifRingPoll` (`ring.c:1241-1261`) looks up `rsp->id` in internal `SubmittedList` (ignoring bogus IDs) and copies `Read` bounce buffers using internal `MmGetMdlByteCount(&Bounce->SourceMdl)`. |
| `src/xencrsh/*` (`store.c`, `pdoinquiry.c`, `frontend.c`, `ring.h`, `gnttab.c`, `evtchn.c`, `austere.c`, `buffer.c`, `driver.c`, `fdo.c`, `pdo.c`, `queue.c`, `hvm.c`, `log.c`, `hypercall*.c/.asm`, `assert.h`) | 33 | Targeted review | Crashdump/hibernation miniport (active only during guest crashdump/hiberfile write). **PV-F7**: `store.c:722` `StoreDirectory` allocates 1 extra byte instead of 2 (`ac00c1b`); `assert.h` inverted `BUG_ON` macro with no callers (`ae58f34`). |
| `xenvbd` headers (`include/*.h`, `include/xen/*`) & build/docs | 77 | Build / headers | StorPort/blkif headers and VS2019/VS2022 build files. |

---

## Reproducibility in This Workspace

All verification artifacts live strictly inside `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s7/`:
- `git-am-check/` — fresh clones verifying `git am --keep-cr` of all 10 Lane S7 patches and exact git tree SHA parity.
- `qa/qubes-windows-utils/` & `qa/qubes-core-agent-windows/` — `gemini-fixes` branches with the surgical fixes for `F1`, `F2`, `F8`, and `F9` verified under `llvm-mingw` `x86_64-w64-mingw32-clang -Wall -Wextra -Werror`.
- `qa/harnesses/` — standalone ASan/UBSan QA reproducers (`qa_f1`, `qa_f2`, `qa_f8`, `qa_f9`) demonstrating `[s7] FAIL -> [gemini] PASS`.
- `qa/orig/` — full re-run of all 9 original Lane S7 harnesses (`f1`–`f9`) passing against `gemini-fixes`.
- `pvdrivers/{xenbus,xeniface,xennet,xenvbd,xenvif}/` — shallow clones of all 5 pinned PV-driver submodules audited in Part 2.
