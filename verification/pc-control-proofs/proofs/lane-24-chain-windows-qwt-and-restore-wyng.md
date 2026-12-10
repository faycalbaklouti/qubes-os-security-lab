# Multi-Step Windows QWT, Backup-Restore Appicons, and Wyng Chain Proof (`lane-24-chain-windows-qwt-and-restore-wyng`)

Before patching, an untrusted qube allowed to call `qubes.OpenURL` or `qubes.OpenInVM` into an opt-in Windows qube with Qubes Windows Tools can launch user-level programs and immediately escalate through QWT's local named pipe to `NT AUTHORITY\SYSTEM`, while a compromised remote Wyng backup store can chain an unencrypted archive swap with a `qmeta.tgz` symlink to read a `dom0` secret on the next backup. Neither `dom0` restore chain (`#11317` + `#11324` appicons, nor third-party `wyng-backup` + `wyng-util-qubes`) achieves `dom0` startup command execution or Program Counter (`PC` / `RIP`) control before or after patching, and the verified patches sever every tested chain independently at both Stage 1 and Stage 2.

**Evidence tier:** standalone Linux C and Python verification harnesses (`pc_guard.h`, GCC and Clang native `-O2` and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang), static ELF control-flow disassembly (`elf_cfg_check.py`), Python AST boundary checks (`py_ast_boundary_check.py`), real Pillow (`PIL.Image`) PNG serialization checks, and read-only patch applicability cross-checks against upstream repositories. Single-step baselines are recorded in `Trace 46` (`traces/46-pc-register-control-absence-and-boundary-proofs.txt`), and multi-step chain execution is recorded for `Trace 47`. No live Windows VM or live `dom0` VM was booted for this suite.

---

## Multi-Step Chain Verdict Matrix

| Chain | Stages Modeled | Pre-Fix End-to-End Outcome | Post-Fix Stage-1 Circuit-Breaker | Post-Fix Stage-2 Circuit-Breaker | Post-Fix Combined Outcome |
|---|---|---|---|---|---|
| **Chain C6-A** (`40-MEDIUM-OPTIN` Opt-in Windows QWT) | **Stage 1:** Cross-qube `qubes.OpenURL` (`F2`) or `qubes.OpenInVM` (`F8`) -> `ShellExecuteExW("open")` as standard Windows user.<br>**Stage 2:** Standard Windows user -> QWT named pipe (`F1`) -> `NT AUTHORITY\SYSTEM`. | **2-step `Class D` cross-qube -> `SYSTEM` process launch** in mocked Linux UTF-16 model (`stage1_user_exec = 1` on `9/9` vectors, `stage2_system_exec = 1` on `9/9` vectors; in-process `PC_CONTROLLED = 0`). | `-DFIX_STAGE1_ONLY` (`open-url.c` `http(s)/ftp` allowlist + `vm-file-editor.c` dangerous-extension filter & `:`/`trailing-.` scrub): `stage1_user_exec = 0`, `stage2_system_exec = 0` (`9/9` cross-qube vectors blocked). | `-DFIX_STAGE2_ONLY` (`SYSTEM`-only pipe SDDL `D:P(A;;GA;;;SY)` returning `ERROR_ACCESS_DENIED` + `qrexec-agent.c` `SetRequestUser` `WinLocalSystemSid` token enforcement): `stage2_system_exec = 0` (`0/9` cross-qube, `0/4` forced local-user bypasses). | `-DFIX_APPLIED`: `stage1_user_exec = 0`, `stage2_system_exec = 0`, `PC_CONTROLLED = 0` across all `16` GCC/Clang builds while `https://`, `README.txt`, `README`, and `SYSTEM` `NotifyTools` calls pass. |
| **Chain C6-B** (`#11317` + `#11324` `dom0` Paranoid Restore -> Appicons) | **Stage 1:** Paranoid restore (`#11317`) forged tags & features (`menu-items`).<br>**Stage 2:** `Appmenus.appicons_create()` (`#11324`) `../` path traversal.<br>**Stage 3:** Attempted `~/.bashrc` or `~/.config/autostart/*.desktop` startup execution via Pillow `Image.open()` + `save(..., "PNG")`. | Stage 1 preserves forged tags/features and Stage 2 re-tints existing `.png` files outside `apps.icons`, **but Stage 3 fails to execute commands (`dom0_startup_pc = 0`)**: `.png` suffix is forced, non-images raise `UnidentifiedImageError`, and valid images serialize as `\x89PNG\r\n\x1a\n` binary pixel data. | `#11317a` + `#11317b` reject protected tags in `tag-created-vm-with` / `admin.vm.tag.Set` (`PermissionDenied`) and strip forged tags, Whonix role tags, and dangerous features in `finalize_tags()`. | `#11324` skips empty items, `.` / `..`, and any entry containing `/` in `appicons_create()`, writing `0` files outside `<vm>/apps.icons/`. | `0` forged tags survive, `0` outside writes occur, valid icons (`evince.png`, `_private.png`, `org..example.png`) render normally, and `dom0_startup_pc = 0`. |
| **Chain C6-C** (`55-HIGH-COMMUNITY` Third-Party Wyng) | **Stage 1:** Remote backup storage UUID-swap (or same-UUID `ci=00`) plaintext archive downgrade (`wyng-backup`).<br>**Stage 2:** `qmeta.tgz` symlink & XML `DOCTYPE` extraction in `dom0` (`wyng-util-qubes`).<br>**Stage 3:** `notes.txt` secret exfiltration on next backup vs. attempted `.bashrc` / `/etc/qubes-rpc` overwrite. | **HIGH confidentiality/integrity chain succeeds (`secret_exfiltrated = True`)** via `qmd/appvms/<vm>/notes.txt` symlink copied by `shutil.copy2` and archived on next cleartext backup, **while `dom0_pc_controlled = 0`** because `_do_restore()` writes only fixed `notes.txt`/`firewall.xml` and `wyng list` writes only fixed `volinfo`. | `tasket__wyng-backup.patch` binds encrypted caches to `--dest` URL in `cached`, raising `AuthenticationError` (`rc = 3`) on UUID-swap and same-UUID `ci=00` downgrades, and validates `\AVol_[0-9a-fA-F]+\Z`. | `tasket__wyng-util-qubes.patch` rejects symlinks, hardlinks, FIFOs, and `..` in `qmeta.tgz`, forbids XML `DOCTYPE`/`ENTITY` on active `qubes.xml` and `firewall.xml`, refuses symlinked `src_var`, and validates VM names. | Both stages block independently (`secret_exfiltrated = False`, `dom0_pc_controlled = 0`), while honest encrypted backups with historical truncated `/var/lib/qubes/backup/qubes-*.xml` files restore cleanly (`rc = 0`). |

---

## 1. Chain C6-A: Opt-In Windows QWT 2-Step Cross-Qube to `SYSTEM` Model (`tests/test_chain_qwt_to_system.c`)

### Why the Pre-Fix Chain Reaches `NT AUTHORITY\SYSTEM` (Mocked Linux Model)

1. **Stage 1 (`Client Qube -> Windows Standard User` via `F2` / `F8`):**
   - `qubes.OpenURL` (`open-url.c`) passes the caller's request string to `ShellExecuteA("open", ...)` without checking the URI scheme. Local paths (`file:///C:/QubesIncoming/vm/stage2.exe`, `C:\QubesIncoming\vm\stage2.bat`), UNC shares (`\\server\share\stage2.exe`), and unescaped quotes (`https://example.invalid/" --launch=stage2.exe`) reach `mock_ShellExecuteExW` (`stage1_user_exec = 1`).
   - `qubes.OpenInVM` (`vm-file-editor.c`) saves incoming files under the caller-supplied filename and invokes `ShellExecuteExW("open")`, launching `.exe`, `.bat`, trailing-dot `stage2.exe.`, NTFS stream `stage2.exe:zone`, and `.settingcontent-ms` payloads in the logged-on Windows user's session (`stage1_user_exec = 1`).
2. **Stage 2 (`Windows Standard User -> NT AUTHORITY\SYSTEM` via `F1` Named Pipe):**
   - Once running as a standard Windows user, the Stage-1 payload connects to QWT's local named pipe (`qrexec-wrapper` / `qrexec_trigger`), which pre-fix used an Everyone-writable security descriptor (`CreatePublicPipeSecurityDescriptor`, SDDL `D:(A;;GA;;;WD)`) without verifying the client's token identity.
   - Sending `target_domain = "dom0"`, `service_name = "qubes.NotifyTools"` (allowed without a prompt in default policy), and `UserName = L"(null)"` causes `qrexec-wrapper.c` (`if (wcscmp(userName, L"(null)") == 0) userName = NULL;`) to run the requested command line under its own `NT AUTHORITY\SYSTEM` service token (`stage2_system_exec = 1`).

### How the Post-Fix Double Circuit-Breaker Severs Both Stages Independently

`run_test.py` compiles and runs `test_chain_qwt_to_system.c` across **16 configurations** (`gcc` and `clang` x native `-O2 -g -fshort-wchar -Wall -Wextra -Werror` and `-fsanitize=address,undefined` with `-fno-sanitize=function` on Clang x `PRE_FIX`, `-DFIX_STAGE1_ONLY`, `-DFIX_STAGE2_ONLY`, and `-DFIX_APPLIED`):

| Build Configuration | Cross-Qube `stage1_user_exec` (`9` vectors) | Cross-Qube `stage2_system_exec` (`9` vectors) | Forced Stage-1 Local User -> `stage2_system_exec` (`4` vectors) | Benign Regressions (`4` vectors) | `pc_guard.h` Hardware Telemetry (`17/17` cases) |
|---|---:|---:|---:|---|---:|
| `PRE_FIX` | `9 / 9` | `9 / 9` | `4 / 4` | `4 / 4` PASS | `msg_valid=1 pc_unknown=0 PC_CONTROLLED=0` |
| `-DFIX_STAGE1_ONLY` | **`0 / 9`** | **`0 / 9`** | `4 / 4` *(Stage 2 unpatched)* | `4 / 4` PASS | `msg_valid=1 pc_unknown=0 PC_CONTROLLED=0` |
| `-DFIX_STAGE2_ONLY` | `9 / 9` *(Stage 1 unpatched)* | **`0 / 9`** (`ERROR_ACCESS_DENIED`) | **`0 / 4`** (`s2_rc=5` / `1346` / own-user) | `4 / 4` PASS | `msg_valid=1 pc_unknown=0 PC_CONTROLLED=0` |
| `-DFIX_APPLIED` | **`0 / 9`** | **`0 / 9`** | **`0 / 4`** | `4 / 4` PASS | `msg_valid=1 pc_unknown=0 PC_CONTROLLED=0` |

- **Stage-2 implementation detail (`s7` `qubes-core-agent-windows.patch` + `qubes-windows-utils.patch`):** `test_chain_qwt_to_system.c` verifies both `SYSTEM`-only pipe SDDL (`D:P(A;;GA;;;SY)` returning `ERROR_ACCESS_DENIED = 5` to non-`SYSTEM` pipe clients on `C6A_10`) and `qrexec-agent.c` Commit 2 `SetRequestUser()` on `qrexec_trigger` (capturing the client token via `QpsGetClientToken`, rejecting `SecurityIdentification` tokens with `ERROR_BAD_IMPERSONATION_LEVEL = 1346` on `C6A_11`, confining non-`SYSTEM` clients requesting `L"(null)"` to their own account on `C6A_12`, and rejecting literal `L"(null)"` account names with `ERROR_ACCESS_DENIED = 5` on `C6A_13`).
- **Static ELF CFG disassembly (`elf_cfg_check.py --assert-zero-indirect-calls`):** Across all `8` native `-O2` binaries (`gcc` and `clang` x `4` modes), all `10/10` modeled QWT C functions contain **`0` dynamic indirect calls and `0` dynamic indirect jumps**.

### Verbatim Console Excerpt (`test_chain_qwt_to_system.c`)

```text
ELF CFG Report: test_chain_qwt_gcc_native_post (matched 10 functions)
  - qwt_pipe_check_sddl_dacl: insns=17 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_agent_read_client_string: insns=43 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_agent_set_request_user: insns=89 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_wrapper_dispatch_service: insns=220 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_is_allowed_url: insns=64 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_openurl_handle_request: insns=148 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_vfe_is_dangerous_ext: insns=70 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_vfe_get_temp_filepath: insns=116 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_openinvm_handle_request: insns=68 dyn_indirect_calls=0 dyn_indirect_jmps=0
  - qwt_run_two_step_chain: insns=72 dyn_indirect_calls=0 dyn_indirect_jmps=0

C6A_QWT_CHAIN_SUMMARY [PRE_FIX]: cases=17 cross_qube_stage1_user_exec=9 cross_qube_stage2_system_exec=9 forced_stage1_to_stage2_system_exec=4 observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0
C6A_QWT_CHAIN_SUMMARY [POST_FIX_STAGE1_ONLY]: cases=17 cross_qube_stage1_user_exec=0 cross_qube_stage2_system_exec=0 forced_stage1_to_stage2_system_exec=4 observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0
C6A_QWT_CHAIN_SUMMARY [POST_FIX_STAGE2_ONLY]: cases=17 cross_qube_stage1_user_exec=9 cross_qube_stage2_system_exec=0 forced_stage1_to_stage2_system_exec=0 observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0
C6A_QWT_CHAIN_SUMMARY [POST_FIX_APPLIED]: cases=17 cross_qube_stage1_user_exec=0 cross_qube_stage2_system_exec=0 forced_stage1_to_stage2_system_exec=0 observed_PC_CONTROLLED_0=17 PC_CONTROLLED_UNKNOWN=0 PC_CONTROLLED_1=0 failures=0
```

---

## 2. Chain C6-B: `dom0` Restore Tag Injection (`#11317`) -> Appicons Traversal (`#11324`) -> Pillow PNG Startup Barrier (`tests/test_chain_restore_appicons_wyng.py`)

`test_c6b_stage1_11317_paranoid_restore_tag_and_feature_circuit_breaker` and `test_c6b_stage2_and_stage3_11324_appicons_pillow_png_barrier_zero_startup_pc` verify why chaining `#11317` and `#11324` does not reach `dom0` login or shell startup execution even before patching (`dom0_startup_pc = 0`):

1. **Forced `.png` Destination Suffix:** `Appmenus.appicons_create()` computes `os.path.splitext(x)[0] + ".png"`. A traversal entry such as `../../../../../.bashrc` maps to `.bashrc.png` (leaving `~/.bashrc` untouched), and `../../../../../.config/autostart/stage3.desktop` maps to `stage3.png` (which XDG autostart ignores because it loads only `*.desktop` entries).
2. **Real Pillow `Image.open()` + RGBA Chroma Tint + `save(..., "PNG")` Serialization Barrier:**
   - Feeding a shell script (`#!/bin/sh...`) or `[Desktop Entry]` text file to `qubesimgconverter.tint()` raises `PIL.UnidentifiedImageError` before opening the destination path (`0` bytes written).
   - Feeding a valid PNG carrying `[Desktop Entry]\nExec=...` or shell text inside PNG `tEXt` metadata chunks and raw ASCII RGBA pixel bytes converts the image to raw RGBA pixels (`img.convert("RGBA").tobytes()`), strips all `tEXt`/`zTXt`/`iTXt` ancillary chunks, transforms pixel values by the VM label chroma tint, and writes a binary `\x89PNG\r\n\x1a\n` + `IHDR` + zlib-compressed `IDAT` + `IEND` stream (`dom0_startup_pc = 0`).
3. **Post-Fix Stage-1 (`#11317a/b`) & Stage-2 (`#11324`) Rejection:**
   - `#11317a` and `#11317b` reject protected tags in `tag-created-vm-with` and `admin.vm.tag.Set` and strip forged `backup-restore-*`, `created-by-*`, `guivm-*`, `audiovm-*`, `relayvm-*`, unverified Whonix/Kicksecure role tags, and `DANGEROUS_RESTORED_FEATURES` before clearing `backup-restore-in-progress`.
   - `#11324` filters out empty tokens, `.` / `..`, and any `menu-items` token containing `/`, producing **`0` writes outside `<vm>/apps.icons/`** while preserving `evince.png`, `_private.png`, and `org..example.png`.

---

## 3. Chain C6-C: 3-Step Wyng Downgrade -> `qmeta.tgz` Symlink -> `notes.txt` Exfiltration vs. `dom0` Startup Overwrite (`tests/test_chain_restore_appicons_wyng.py`)

`test_c6c_*` models all three stages of `55-HIGH-COMMUNITY` (`wyng-backup` + `wyng-util-qubes`):

1. **Pre-Fix Confidentiality/Integrity Chain Succeeds (`secret_exfiltrated = True`), While `dom0_pc_controlled = 0`:**
   - **Stage 1 (`wyng-backup`):** When remote storage swaps an encrypted (`[WYNG03]\nci = 35\n`) archive for an unencrypted (`ci = 00`) archive with a new UUID (or a same-UUID `ci = 00` archive that wipes the local cache directory), stock `get_configs_remote()` accepts the unencrypted archive with `rc = 0`. A pre-validation `Vol_../../escaped_vol_dir` entry writes only the fixed filename `volinfo`.
   - **Stage 2 (`wyng-util-qubes`):** Unfiltered `tar -xzf` extracts `appvms/work/notes.txt` as a symlink pointing to a root-only file in `dom0`.
   - **Stage 3 (`_do_restore` + Next `_do_backup`):** `_do_restore()` calls symlink-following `shutil.copy2()` on `("firewall.xml", "notes.txt")`, copying the root-only target file into `/var/lib/qubes/appvms/work/notes.txt`, which the next backup ships in cleartext `qmeta.tgz` to the downgraded remote archive. Because `_do_restore()` writes only fixed filenames `notes.txt` and `firewall.xml` inside `/var/lib/qubes/<subdir>/<vm>/` (unlinking `dst_var` first) and `wyng list` writes only fixed `volinfo`, `~/.bashrc`, `~/.config/autostart/login.desktop`, and `/etc/qubes-rpc/qubes.Filecopy` remain unmodified (`dom0_pc_controlled = 0`).
2. **Post-Fix Independent Stage-1 and Stage-2 Circuit-Breakers:**
   - **Stage 1 alone (`tasket__wyng-backup.patch`):** `get_configs_remote()` checks `/var/lib/wyng/cached` for any encrypted cache bound to `dest.spec` and raises `AuthenticationError("Encrypted cache, not present on remote!")` (`rc = 3`) on both UUID-swap and same-UUID `ci = 00` downgrades, while `\AVol_[0-9a-fA-F]+\Z` and `commonpath` block `volinfo` traversal.
   - **Stage 2 alone (`tasket__wyng-util-qubes.patch`):** `_safe_extract_qubes_metadata_tar()` rejects symlinks, hardlinks, FIFOs, and `..` entries; `_validate_xml_no_dtd()` rejects `DOCTYPE`/`ENTITY` declarations in active `qubes.xml` and per-qube `firewall.xml` (isolating bad `firewall.xml` to `err_domains` with `backup-restore-in-progress` preserved while ignoring truncated historical `/var/lib/qubes/backup/qubes-*.xml` files); `_do_restore()` checks `not os.path.islink(src_var)` and `is_valid_qubename()`; and `_create_qubes_metadata_tar()` skips symlinks without `shell=True`.

---

## Verification Scope & Reproduction Commands

- **What was tested:**
  - `py_ast_boundary_check.py --assert-clean` on `run_test.py` and `test_chain_restore_appicons_wyng.py` (`0` findings).
  - `16` C builds (`gcc` and `clang`, native `-O2` and `ASan+UBSan` with `-fno-sanitize=function` on Clang, across `PRE_FIX`, `-DFIX_STAGE1_ONLY`, `-DFIX_STAGE2_ONLY`, and `-DFIX_APPLIED`), `8` `elf_cfg_check.py --assert-zero-indirect-calls` 10-function disassembly checks, and `272` forked `pc_guard.h` test executions (`0` failures).
  - `7/7` `pytest` suites covering Chains `C6-B` and `C6-C` with real `Pillow` (`PIL.Image`) plus `git apply` / `patch --dry-run` and SHA-256 verification against the `6` read-only lab repositories and verified patches (`--require-lab`, `rc = 0`).
  - Mount-isolated clean-clone execution under `sudo -n unshare -m` with `/srv/qubes-lab` masked by a `4 MiB` `tmpfs` (`rc = 0`), plus negative `--require-lab` verification under `unshare -m` (`rc = 2`).
- **What was not tested:** No live Windows HVM qube or live Qubes `dom0` VM was booted for this standalone chain suite; live Wyng Btrfs CLI runs and QWT `llvm-mingw` cross-compilation are covered in their respective component verification ledgers, and Wyng's Trust-On-First-Use (TOFU) empty-cache limit remains as documented in `55-HIGH-COMMUNITY`.

```bash
# 1. Full lab cross-check mode (16 C builds + 8 ELF CFG checks + AST + 7 pytest suites + 6 repo patch checks):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-24-chain-windows-qwt-and-restore-wyng/tests/run_test.py --require-lab

# 2. Clean-clone standalone mode (zero /srv/qubes-lab dependency):
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-24-chain-windows-qwt-and-restore-wyng/tests/run_test.py
```
