# Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof — Lane 12 (`lane-12-qwt-splitgpg-c`)

## Executive Summary

Lane 12 evaluates all cross-boundary and intra-VM defects across **Advisory `07-LOW`** (Classic Split-GPG `qubes-app-linux-split-gpg`) and **Advisory `40-MEDIUM-OPTIN`** (Opt-in Qubes Windows Tools `qubes-core-agent-windows` & Windows Xen PV Drivers `qubes-vmm-xen-windows-pvdrivers`: `xenvif`, `xenbus`, `xeniface`) using verbatim source-bound C harnesses compiled under GCC (`-Wall -Wextra -Werror`), Fedora 41/44 production hardening (`-O2 -fstack-protector-strong -fcf-protection=full` and `-D_FORTIFY_SOURCE=3`), AddressSanitizer/UBSan, `common/pc_guard.h` (`pc_guard_run_forked`), and `common/elf_cfg_check.py`.

| Subtest ID | Component & Upstream Source | Pre-Fix Classification | Pre-Fix Observation (`pc_guard.h` / Sanitizer) | Post-Fix Observation (`-DFIX_APPLIED` / `2.0.88`) | ELF CFG Dynamic Indirect Calls |
|---|---|---|---|---|---|
| `07-LOW-F1` | `qubes-app-linux-split-gpg` `src/multiplex.c:91` (`9502b1c^` -> `9502b1c` `v2.0.88`) | **SSP / FORTIFY-Mitigated Stack OOB Write** (`+7..+49 B` past 8-byte `untrusted_hdr`) | Fedora SSP (`-fstack-protector-strong`) & `_FORTIFY_SOURCE=3`: `__stack_chk_fail` / `__read_chk` aborts **before `ret`** (`SIGABRT`, `pc_in_rx_text=1`, `ind_br_fault=0`, **`PC_CONTROLLED=0`**); ASan catches `stack-buffer-overflow` | `1+56 B` & `8`-chunk split headers reassemble cleanly (`exit=0`, `0` ASan/UBSan errors, **`PC_CONTROLLED=0`**) | `0` (`stack_chk=1`) |
| `07-LOW-F2` | `qubes-app-linux-split-gpg` `src/gpg-common.c` `parse_options()` (`v2.0.88` -> `s6` patch) | **`Class A2`** (Control-plane option allowlist / persistent `trustdb.gpg` poisoning) | `7/7` trust-mutating option vectors (`--trusted-key`, `--trust-model classic\|pgp\|tofu`) allowed (`PC_CONTROLLED=0`) | `0/7` dangerous vectors allowed (`exit=1`); `5/5` safe per-request models (`always`, `direct`, `auto`, `--always-trust`) allowed (`exit=0`, **`PC_CONTROLLED=0`**) | `0` |
| `40-OPTIN-F2/F8` (plus `F1` note) | `qubes-core-agent-windows` `open-url.c` (`F2`) & `vm-file-editor.c` (`F8`) (`02d51a1` -> `s7` patch) | **`Class D`** (Cross-qube new process `PC` entry via `ShellExecuteExW("open")` + 4096 B heap OOB read; `F1` is `Class B` intra-VM `SYSTEM` pipe DACL) | `21/21` executable/script/handler/URI/UNC vectors reach non-executing `mock_ShellExecuteExW("open")` (`arb_process_launch_hits=21`), plus ASan 4096 B `heap-buffer-overflow` READ (`PC_CONTROLLED=0` in-process) | **`arb_process_launch_hits=0`** (`100%` blocked before `mock_ShellExecuteExW`), 4096 B input NUL-terminated (`0` ASan errors), `https://www.qubes-os.org/` & `C:\QubesIncoming\vm\README.txt` succeed (**`PC_CONTROLLED=0`**) | `0` |
| `40-OPTIN-PV-F1` | `xenvif` `src/xenvif/receiver.c` `ReceiverRingPoll` & `ReceiverRingPullup` (`94853a0` -> `s7` patch) | **`Class A1`** (Ring-0 OOB data read & Release `NULL` `Fragment` dereference BSOD) | Guard-page `#PF` & `NULL+0x18` fault: `SIGSEGV`, `pc_in_rx_text=1`, `ind_br_fault=0`, **`PC_CONTROLLED=0`**; ASan/UBSan catches `READ of size 64/200` & `null pointer` | Malformed RX ring offsets/lengths/unposted slots/overflows dropped cleanly (`exit=0`, `0` ASan/UBSan errors, **`PC_CONTROLLED=0`**) | `0` |
| `40-OPTIN-PV-F2` | `xenbus` `src/xenbus/gnttab.c` `GnttabRevokeForeignAccess` (`1647577` -> `s7` patch `b1ca5ca`) | **`Class C` / Grant Lifetime Logic** (`Attempt == 101` false `STATUS_SUCCESS` while backend retains R/W grant) | Returns `0x00000000` (`STATUS_SUCCESS`) & recycles slot while backend holds `GTF_reading\|GTF_writing` (`stale_backend_rw=1`, **`PC_CONTROLLED=0`**) | Fails closed with `0xC0000001` (`STATUS_UNSUCCESSFUL`), keeps slot out of cache (`stale_backend_rw=0`, `exit=0`, **`PC_CONTROLLED=0`**) *(note: `xenvbd` must also pull `4c4192bc` & `21196dd5`)* | `0` |
| `40-OPTIN-PV-F4` (`& PV-F3`) | `xeniface` `ioctl_gnttab.c` `IoctlGnttabMapForeignPages` (`7b8732c` -> `bef7beb7`) & `wmi.c` (`s7` patch) | **`Class C` / Ring-0 Pool & WMI Bounds** (`24 B` `NonPagedPool` OOB write; `USHORT` `65538 B` wraparound; `64 KiB` OOB read; `NULL` `WMIREGINFO`) | ASan/UBSan catches V1 `WRITE of size 32` past `24 B` `sizeof(*In)` pool buffer + `4/4` WMI OOB/NULL defects (**`PC_CONTROLLED=0`** in isolated driver routines) | Proper `FIELD_OFFSET + ReferenceSize` allocation, `ULONG` UTF-8/string arithmetic, `DataBlockOffset` & `WMIREGINFO` bounds (`exit=0`, `0` ASan/UBSan errors, **`PC_CONTROLLED=0`**) | `0` |

---

## 1. Advisory `07-LOW`: Classic Split-GPG Stack-Protector & Option Filter Proof

### 1.1 Pre-`2.0.88` (`9502b1c^`) 8-Byte Header `read()` Loop (`src/multiplex.c:89-102`)

In `qubes-app-linux-split-gpg` prior to `v2.0.88` (`36bffc2` / `9502b1c^`), `process_in()` read an 8-byte `struct header untrusted_hdr` (`{ int fd_num; unsigned int len; }`) in a loop:

```c
total_read_len=0;
while (total_read_len < sizeof(untrusted_hdr)) {
    read_len = read(fd_input, (&untrusted_hdr)+total_read_len,
            sizeof(struct header)-total_read_len);
```

Because `&untrusted_hdr` has type `struct header *` (`sizeof(struct header) == 8`), adding `total_read_len` advances the destination pointer by **`8 * total_read_len` bytes** instead of `total_read_len` bytes, while requesting `8 - total_read_len` bytes:
- On a **2-chunk `1 + 56`-byte `0x41` `pipe()` stream**, chunk 1 reads `1` byte into offset `[0..1)` (`total_read_len = 1`), and chunk 2 calls `read(fd_input, (&untrusted_hdr) + 1, 7)`, writing `7` bytes of `0x41` into stack offset `[8..15)` (`7` bytes past `untrusted_hdr`, directly overwriting the adjacent 8-byte `%fs:0x28` stack canary!).
- Across **8 single-byte chunks** (`total_read_len = 7` on the final iteration), `(&untrusted_hdr) + 7` writes `1` byte at stack offset `[56..57)` — **up to 49 bytes past** the 8-byte `[0..8)` stack struct (`57 - 8 = 49`).

#### Why Compiler Hardening Prevents `PC` Control on Fedora — And Why `9502b1c` (`2.0.88`) Is Still Essential
1. **Fedora 41/44 Stack-Protector (`-O2 -fstack-protector-strong -fcf-protection=full`):**
   - `elf_cfg_check.py` confirms `splitgpg_read_hdr` contains `dyn_indirect_calls=0`, `dyn_indirect_jmps=0`, and `stack_chk=1` (`__stack_chk_fail`).
   - Feeding both the `1 + 56`-byte `0x41` split stream and the `8`-chunk max-49-byte `0x41` stream over a real `pipe()` (synchronized deterministically via `ioctl(FIONREAD)`) triggers `*** stack smashing detected ***: terminated` inside `__stack_chk_fail` **before `ret` executes**:
     ```text
     [splitgpg_2chunk_1_plus_56_0x41] exit=134 sig=6 pc=0x7af09209ebec addr=0x3e8002e2e46 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
     [splitgpg_8chunk_max49B_0x41]    exit=134 sig=6 pc=0x7af09209ebec addr=0x3e8002e2e48 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
     ```
2. **Fedora 41/44 `_FORTIFY_SOURCE=3` (`__read_chk`):**
   - With `-D_FORTIFY_SOURCE=3`, glibc computes dynamic remaining object size `0` for `(&untrusted_hdr) + 1` and aborts inside `__read_chk` (`*** buffer overflow detected ***: terminated`, `SIGABRT`, `PC_CONTROLLED=0`) before the kernel `read()` writes any out-of-bounds byte.
3. **Honest Unhardened Frame Accounting:**
   - Inside full `_Noreturn process_in()` on unfortified Debian x86_64 builds, GCC placed `char buf[4096]` directly above `untrusted_hdr` on the stack, absorbing the 49-byte overshoot before `buf` was overwritten by payload data (as noted by Simon Gaiser in upstream `9502b1c`).
   - However, in any non-`_Noreturn` C frame without `buf[4096]` and **without** `-fstack-protector-strong` / `_FORTIFY_SOURCE`, a 49-byte stack write (`[+8..+57)`) past an 8-byte local buffer `[0..8)` easily spans saved `RBP` (`[+8..+16)`) and **saved `RIP` (`[+16..+24)`)**. Upstream commit `9502b1c` (`v2.0.88`, `((void *)&untrusted_hdr) + total_read_len` with bounded length `sizeof(struct header) - total_read_len`) eliminates the OOB write unconditionally:
     ```text
     [splitgpg_2chunk_1_plus_56_0x41] exit=0 sig=0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
     [splitgpg_8chunk_max49B_0x41]    exit=0 sig=0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
     PASS [post-2.0.88]: 1+56 and 8-chunk split headers reassembled cleanly (exit=0, 0 ASan errors, PC_CONTROLLED=0)
     ```

### 1.2 `--trusted-key` & `--trust-model` Option Filtering (`Class A2`)

- Linking directly against upstream `src/gpg-common.c` and `src/gpg-list-options.c`, `elf_cfg_check.py` proves `parse_options()` (`1,753` instructions) has **`0` dynamic indirect calls** and **`0` dynamic indirect jumps** (`Class A2` pure control-plane option filter).
- **Pre-fix (`v2.0.88`):** `7/7` trust-mutating vectors (`--trusted-key`, `--trusted-key=...`, `--trust-model classic`, `--trust-model=CLASSIC`, `--trust-model pgp`, `--trust-model tofu`, `--trust-model=tofu+pgp`) pass `parse_options()` (`exit=0`, `PC_CONTROLLED=0`), enabling persistent `trustdb.gpg` / `tofu.db` state poisoning in the vault.
- **Post-fix (`s6` `qubes-app-linux-split-gpg-main.patch`):** `0/7` dangerous vectors are allowed (`exit=1`, `PC_CONTROLLED=0`), while `5/5` stateless per-request trust options (`--trust-model always`, `--trust-model=ALWAYS`, `--trust-model direct`, `--trust-model auto`, `--always-trust`) succeed (`exit=0`, `0` ASan/UBSan errors, `PC_CONTROLLED=0`).

---

## 2. Advisory `40-MEDIUM-OPTIN`: Qubes Windows Tools & Windows PV Drivers

### 2.1 QWT `F2` (`qubes.OpenURL`) & `F8` (`qubes.OpenInVM`) — Pre-Fix `Class D` Process Launch -> Post-Fix Zero-Hit Verification

Using verbatim functions extracted from `qubes-core-agent-windows` (`open-url.c` and `vm-file-editor.c`), compiled with 2-byte Windows UTF-16 `WCHAR` (`-fshort-wchar`, `_Static_assert(sizeof(wchar_t) == 2)`) and a **strictly non-executing `mock_ShellExecuteExW()` recorder** (zero `exec*`/`system` calls):

- **Pre-Fix (`Class D` cross-qube process `PC` entry demonstrated in harness + 4096 B heap OOB read):**
  - `open-url.c` (`F2`) passes `file:///C:/Windows/System32/calc.exe`, `C:\temp\test.exe`, `\\server\share\x.exe`, `cmd://C:/temp/test.bat`, `ms-settings:privacy`, quote-splitting `https://example.com/" --launcher=x`, backslashes, control characters (`0x07`), and ANSI lead bytes (`0x81"`) straight to `ShellExecuteA` -> `mock_ShellExecuteExW("open")`, AND triggers an ASan `heap-buffer-overflow` (`READ of size 4097` past `malloc(4096)` at `open-url.c:48`) on an unterminated 4096-byte request.
  - `vm-file-editor.c` (`F8`) joins `*tempDirPath` and `fileName` without a `\` separator (`C:\QubesIncoming\vmtest.exe`) and passes `test.exe`, `test.bat`, `test.cmd`, `test.ps1`, `test.lnk`, `test.hta`, `test.msi`, trailing-dot `test.exe.`, `cfg.settingcontent-ms`, `macro.xll`, `image.iso`, and `remote.rdp` straight to `mock_ShellExecuteExW("open")` (`arb_process_launch_hits = 21` across the 21 dangerous vectors). *(Chained inside an opt-in Windows qube with intra-VM `F1` `qrexec-agent` everyone-writable trigger pipe `Class B` DACL escalation, arbitrary launched code could then request execution as `NT AUTHORITY\SYSTEM`.)*
- **Post-Fix (`-DFIX_APPLIED` matching `s7` `qubes-core-agent-windows.patch`):**
  - `IsAllowedUrl()` + `malloc(BufferSize + 1)` + `\r\n` truncation in `open-url.c` and `IsDangerousFileExtension()` (`AssocIsDangerous` + modern Windows handler blocklist + `:` NTFS ADS sanitization + trailing-dot stripping + `%s\%s` separator fix) in `vm-file-editor.c` reject **100% of executable/script/handler extensions, `file://`/`cmd://`/UNC schemes, `"`, `\`, control/non-ASCII chars, and `...` filenames BEFORE `mock_ShellExecuteExW`**:
    ```text
    [POST][F2_openurl_file_scheme_calc_exe] exit=0 sig=0 PC_CONTROLLED=0 shellexec=0 arb_launch_hits=0 target=""
    [POST][F2_openurl_local_drive_test_exe] exit=0 sig=0 PC_CONTROLLED=0 shellexec=0 arb_launch_hits=0 target=""
    [POST][F2_openurl_unterminated_4096B]   exit=0 sig=0 PC_CONTROLLED=0 shellexec=1 arb_launch_hits=0 target="https://AAA..."
    [POST][F2_openurl_valid_https_qubes]    exit=0 sig=0 PC_CONTROLLED=0 shellexec=1 arb_launch_hits=0 target="https://www.qubes-os.org/"
    [POST][F8_openinvm_test_exe..rdp_file]  exit=0 sig=0 PC_CONTROLLED=0 shellexec=0 arb_launch_hits=0 target=""
    [POST][F8_openinvm_valid_README_txt]    exit=0 sig=0 PC_CONTROLLED=0 shellexec=1 arb_launch_hits=0 target="C:\QubesIncoming\vm\README.txt"
    QWT_OPEN_SUMMARY [POST_FIX_APPLIED]: arb_process_launch_hits=0 failures=0 PC_CONTROLLED=0
    ```

### 2.2 Windows PV Drivers (`PV-F1`, `PV-F2`, `PV-F4` / `PV-F3`)

1. **`PV-F1` (`xenvif` `ReceiverRingPoll` & `ReceiverRingPullup`, `94853a036fb3` -> `pvdrivers-xenvif.patch`):**
   - `elf_cfg_check.py` verifies `0` dynamic indirect calls.
   - Under a hardware guard-page (`mmap` + `PROT_NONE` trailing page) build, pre-fix `offset=4096, status=64` and `offset=4000, status=200` fault in `memcpy` (`pc_in_rx_text=1, ind_br_fault=0, PC_CONTROLLED=0`) and unposted-slot `Fragment == NULL` faults at `addr=0x18` (`pc_in_rx_text=1, ind_br_fault=0, PC_CONTROLLED=0`), proving `PV-F1` is strictly an **OOB data read / deterministic Ring-0 page-fault BSOD**, never `PC` control.
   - Post-fix (`-DFIX_APPLIED`) bounds-checks single-fetched `offset`, `status`, `Fragment != NULL`, and `RING_SIZE`, passing all 7 attack and regression scenarios with `exit=0`, `0` ASan/UBSan errors, and `PC_CONTROLLED=0`.
2. **`PV-F2` (`xenbus` `GnttabRevokeForeignAccess`, `1647577a1f2e` -> `pvdrivers-xenbus.patch` `b1ca5cab`):**
   - `elf_cfg_check.py` verifies `0` dynamic indirect calls (`274` instructions).
   - Pre-fix `while (Attempt++ < 100)` terminates with `Attempt == 101`, bypassing `if (Attempt == 100)` and returning `STATUS_SUCCESS` (`0x00000000`) while the untrusted backend retains `GTF_reading | GTF_writing` (`stale_backend_rw=1`, `PC_CONTROLLED=0`).
   - Post-fix `for (Attempt = 0; Attempt < 100; Attempt++)` fails closed with `STATUS_UNSUCCESSFUL` (`0xC0000001`) and keeps the grant entry out of cache (`stale_backend_rw=0`, `exit=0`, `PC_CONTROLLED=0`). *(As documented in Advisory `40-MEDIUM-OPTIN`, `qubes-vmm-xen-windows-pvdrivers` must also advance `xenvbd` past `4c4192bc` and `21196dd5` so block-frontend callers defer page release on revocation failure.)*
3. **`PV-F4` & `PV-F3` (`xeniface` `ioctl_gnttab.c` `IoctlGnttabMapForeignPages` `bef7beb7` & `wmi.c` `pvdrivers-xeniface.patch`):**
   - `elf_cfg_check.py` verifies `0` dynamic indirect calls across `IoctlGnttabMapForeignPages`, `AccessWmiBuffer`, `GetUTF8String`, `SessionExecuteMethod`, `BaseExecuteMethod`, and `WmiRegInfo`.
   - Pre-fix (`7b8732cba3e0`): ASan/UBSan catches V1 `IOCTL_XENIFACE_GNTTAB_MAP_FOREIGN_PAGES` overflowing the 24-byte `sizeof(*In)` `NonPagedPool` allocation (`WRITE of size 32 at 0 bytes after 24-byte region` at `ioctl_gnttab.c:617`) plus all 4 WMI memory-corruption defects (`0xFFFE` `USHORT` wrap OOB read, `21846*3=65538` `USHORT` `GetUTF8String` 4-byte pool overflow, `DataBlockOffset` OOB read, and small-buffer `WmiRegInfo` `NULL` write), all with `PC_CONTROLLED=0` in the isolated driver routines.
   - Post-fix (`bef7beb74d7f` + `pvdrivers-xeniface.patch` `-DFIX_APPLIED`): passes 100% of boundary and regression subtests with `exit=0`, `0` ASan/UBSan errors, and `PC_CONTROLLED=0`.

---

## Reproducibility (Live Lab & External Clean Clone)

`tests/run_test.py` works both on the live AWS lab (extracting fresh from `/srv/qubes-lab/repos` + patches and verifying 100% byte-for-byte parity against `tests/vendor_extracts/`) and in any standalone external clone where `/srv/qubes-lab/repos` does not exist (verifying `tests/vendor_extracts/MANIFEST.json` SHA-256 digests and compiling/running all 6 pre/post suites):

```bash
# Live lab mode (fresh git extraction + 36/36 byte-for-byte vendor parity assertion):
python3 -B reproducers/pc-control-proofs/lane-12-qwt-splitgpg-c/tests/run_test.py --require-lab --write-artifacts

# External clean-clone mode (runs strictly from SHA-256-verified tests/vendor_extracts/):
python3 -B tests/run_test.py
```

### 2.3 QWT `F3` (`qubes-windows-utils` `log.c` `fwprintf(stderr, g_Buffer)`) & Non-Modeled Hardening Sub-Findings

- **QWT `F3` (`harness_qwt_log_f3.c`):** Pre-fix `qubes-windows-utils/src/log.c` called `fwprintf(stderr, g_Buffer)` directly on formatted log lines (including cross-qube filenames). Since Visual Studio 2015 / Windows 10 Universal CRT (UCRT), `%n` is disabled by default (`_get_printf_count_output() == 0`; QWT never calls `_set_printf_count_output(1)`), invoking the UCRT invalid-parameter termination handler (`canary_hits=0, PC_CONTROLLED=0`); post-fix `qubes-windows-utils.patch` (`fwprintf(stderr, L"%s", g_Buffer)`) formats `%x`/`%n` tokens literally (`exit=0, canary_hits=0, PC_CONTROLLED=0`, `0` dynamic indirect calls in `elf_cfg_check.py`).
- **Evidence-tier & finding-scope note:** All QWT `F2`/`F8` `ShellExecuteExW` results in `harness_qwt_open.c` come from a Linux UTF-16 build recording calls to a **non-executing `mock_ShellExecuteExW()`** (no live Windows qube was run). QWT F4–F7, F9 and Windows PV items PV-F5, PV-F7, PV-F8 were not modeled in standalone C harnesses (several are memory-safety fixes — F4/F7 NUL termination, F5 keycode bounds, F6 message-size checks, F9 full-buffer pipe reads, PV-F7 unpulled upstream OOB-write/Ring-0 UAF/overrun fixes, and PV-F8 xenvif bounds — while PV-F5 is a WMI ACL item; PV-F6 handle-0 grant rollback is modeled in Lane 17e subtest 4).
