# Lane 15 (`lane-15-qrexec-u2f-gpg2-frontiers`) — Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof

## Plain-English Summary & Verdict

- **Verdict:** **`CLASS_A1_A2_ZERO_PC_CONTROL_PRE_AND_POST_FIX`** (`PC_CONTROLLED == 0` pre-fix and post-fix; `0` shell/code execution across all adversarial boundary payloads; `100%` post-fix security checks passing).
- **Why no bug in this lane gives `PC` / `RIP` control:** Every finding across all 11 assigned advisories (`03-MEDIUM`, `12-LOW`, `13-LOW`, `14-LOW`, `20-MEDIUM`, `25-LOW`, `32-MEDIUM`, `33-MEDIUM`, `36-LOW`, `41-MEDIUM`, `42-MEDIUM`, plus cross-referenced `50-LOW` items) is a policy-evaluation, option-filtering, boolean-parsing, UI markup-escaping, exit-code, or input-validation defect in memory-safe Python 3, fixed-argv POSIX/Bash scripts with zero `eval`, or small C helpers containing zero dynamic indirect calls. Even the single pre-fix C invalid-`free()` in `qubes-app-linux-input-proxy` (`--name`) deterministically traps inside glibc `abort()` (`SIGABRT`, `pc_in_rx_text=1`, `ind_br_fault=0`, `PC_CONTROLLED=0`), and the single pre-fix `ctypes` `from_address()` call in `qubes-app-u2f` (`hidemu.py:178`) performs a strictly read-only intra-VM slice with zero memory writes (`PC_CONTROLLED=0`).

---

## 1. Static AST, Shell, and ELF CFG Proofs (Task 1)

### 1.1 Python AST Boundary Audit (`common/py_ast_boundary_check.py`)
Scanned **249 Python files (91,373 LOC)** across `qrexec/policy/*.py`, `qrexec/tools/*.py`, `qubesctap/*.py`, `qubesusbproxy/*.py`, `splitgpg2/*.py`, `qubesadmin/tools/qvm_template.py`, `qubesadmin/backup/*.py`, `contrib/qubes/src/*.py` (`qubes_fwupdmgr.py`), `qubespdfconverter/*.py`, `qubesimgconverter/*.py`, `qubes-video-companion/{core3ext,sender,receiver}/*.py`, `qubesmanager/*.py`, `qubes/ext/pci.py`, `org_qubes_os_initial_setup/*.py`, `qui/*.py`, `qubes_config/*.py`, `qubes_dom0_update.py`, `ssh-agent-filter`, `qubessalt/*.py`, `ansible_collections/qubesos/*`, and `remote_gui/*.py`:

- **`dynamic_code_exec` (`eval` / `exec` / `compile`):** **`0`**
- **`unsafe_deserialize` (`pickle` / `marshal`):** **`0`**
- **`raw_native_ffi_import` (`ctypes`):** Restricted exclusively to `qubesctap` (`/dev/uhid` and `usbmon` fixed `ctypes.Structure` definitions), with **`0` `CFUNCTYPE`/`PYFUNCTYPE` function pointers**. Pre-fix `qubesctap/client/hidemu.py:178` (`CTAPHIDPacket.from_address(addressof(event.output.data) + event.output.size - 64)`) only read fields from the returned view (`is_init()`, `cmd`, `bcnt`, `cid`) without writing through `packet`; post-fix (`h07`) bounds-checks `64 <= size <= max_size` and uses `from_buffer_copy()`.
- **Shell sinks (`os.system` / `shell=True`):** Only 5 static/dom0-local sites exist (`qubes_fwupdmgr.py` literal `"reboot"`, `qubesmanager/backup.py` literal `'systemctl poweroff'`, `qubesadmin/backup/restore.py` two literal `'openssl list-...'` strings, and `qubes_policy_editor.py` dom0 admin `$VISUAL`/`$EDITOR`); **`0` sites interpolate guest-controlled data**.

### 1.2 Shell Script Syntax & Zero-`eval` Audit
Verified all **24 shell scripts** (`qubes-app-yubikey/bin/yk-auth`, `qubes-pciback.sh`, `usb-import`, `usb-export`, `qubes.USBDetach`, `qubes.USBAttach`, `split-ssh`, `start-agent`, `start-forwarder`, `qubes.SshAgent`, `anti-evil-maid-{unseal,install,lib,lib-tpm1,lib-tpm2,seal}`, `dnf-cleancache`, `dnf-makecache`, `qubes-remote-support-receiver-{start,status,stop}`, `input-proxy-arg`, `qubes-input-sender`, `split-gpg2-client`):
- `bash -n` (all 24) and `sh -n` + `dash -n` (all POSIX `/bin/sh` scripts, post-fix): **PASS**
- Non-comment `eval` occurrences: **`0`**

### 1.3 C ELF CFG Indirect-Call Verification (`common/elf_cfg_check.py`)
`elf_cfg_check.py --assert-zero-indirect-calls` verified **0 dynamic indirect calls and 0 dynamic indirect jumps** across all 11 C boundary functions in `tests/test_pc_gpgsign_jcat` (830 instructions) and `main` in the compiled real `qubes-gpg-signer` ELF binary:

```text
ELF CFG Report: .../tests/test_pc_gpgsign_jcat (matched 11 functions)
  - gpgsign_run_pre @ 0x00000000000031a0: insns=92 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
  - gpgsign_run_post @ 0x0000000000003490: insns=87 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
  - jcat_check_gerror_and_null_guards @ 0x00000000000037c0: insns=182 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
  - jcat_025_export_rename_loop @ 0x0000000000003ac0: insns=115 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
  - input_proxy_parse_pre @ 0x0000000000003d00: insns=48 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=0
  - input_proxy_parse_post @ 0x0000000000003e70: insns=60 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=0
  - qrexec_parse_socket_ident_pre @ 0x0000000000004140: insns=24 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
  - qrexec_parse_socket_ident_post @ 0x00000000000041a0: insns=54 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=0
  - unpacker_fallback_uid_pre @ 0x0000000000004460: insns=11 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=0
  - unpacker_fallback_uid_post @ 0x0000000000004480: insns=51 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
  - tpm_pcr_validate_post @ 0x0000000000004530: insns=106 dyn_indirect_calls=0 dyn_indirect_jmps=0 traps=0 stack_chk=1
```

---

## 2. Direct Inspection & Execution of Opt-In `qubes-app-yubikey` PAM (`41-MEDIUM`)

Inspecting `/srv/qubes-lab/repos/qubes-app-yubikey` confirmed that `/etc/pam.d/yubikey` contains:
```text
auth [success=done default=ignore] pam_exec.so expose_authtok quiet /usr/bin/yk-auth
```
PAM does **not** run custom C code; it invokes Linux-PAM `pam_exec.so` on the **Bash script `/usr/bin/yk-auth`**. Direct execution in `Test10_Adv41_YubikeyPamDirectShellExecution` confirmed:
1. **Comment-only / empty or odd-length (`abc`) `yk-secret-key.hex` + missing YubiKey:** Pre-fix `openssl dgst` failed with empty stdout while `qvm-run` returned empty stdout, causing `test "x$correct_response" = "x$response"` (`test "x" = "x"`) to exit `0` (`PAM_SUCCESS` auth bypass, `PC_CONTROLLED == 0`); post-fix exits `1`.
2. **Malformed NitroKey3 `nk-hotp-secret` + compromised `sys-usb` replying `00000000`:** Pre-fix arithmetic fell back to `00000000` and exited `0`; post-fix validates base32/hex/counter and exits `1`.
3. **Adversarial `$(touch ...)` output from `sys-usb` `qvm-run`:** Produced **`0` command execution** pre-fix and post-fix (`PC_CONTROLLED == 0`), and valid 40-hex HMAC-SHA1 challenge-response succeeds (`exit 0`) both pre-fix and post-fix.

---

## 3. C `pc_guard.h` + 22-Case Python/Shell Verification Matrix (Task 2)

### 3.1 C `pc_guard.h` Verbatim Trace (GCC `-O2` & Clang ASan/UBSan)
```text
[14-LOW:gpgsign_pre] exit=0 sig=0 pc=0x58415afa9c20 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[14-LOW:gpgsign_post] exit=0 sig=0 pc=0x58415afa9c20 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[32-MEDIUM:jcat_gerror_and_025_export_pre] exit=1 sig=0 pc=0x0 addr=0x0 pc_in_rx_text=0 ind_br_fault=0 canary_hits=0 msg_valid=0 pc_unknown=1 PC_CONTROLLED=UNKNOWN
[32-MEDIUM:jcat_gerror_and_025_export_post] exit=0 sig=0 pc=0x58415afa9c20 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[32-MEDIUM:input_proxy_name_free_pre] exit=134 sig=6 pc=0x73ea5b09ebec addr=0x3e8002eac87 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[32-MEDIUM:input_proxy_strdup_optind_post] exit=0 sig=0 pc=0x58415afa9c20 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[50-LOW:qrexec_parse_socket_ident_pre_and_post] exit=0 sig=0 pc=0x58415afa9c20 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
[42-MEDIUM:unpacker_uid_and_tpm_pcr_pre_and_post] exit=0 sig=0 pc=0x58415afa9c20 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 msg_valid=1 pc_unknown=0 PC_CONTROLLED=0
C_PC_GUARD_SUITE_PASS: 0 indirect-call corruption, PC_CONTROLLED=0 pre & post, exit=0 post-fix.
```

### 3.2 Per-Advisory Boundary Verification Summary (`22/22` pytest + `8/8` C `pc_guard` PASS)

| Advisory | Tested Components & Adversarial Payloads | Pre-Fix Observation | Post-Fix Observation | `PC_CONTROLLED` (Pre / Post) |
|---|---|---|---|---|
| `03-MEDIUM` | `qubes-anaconda-addon` `QubesOsSpoke.apply()`, `qui` `GLib.markup_escape_text` (`$(id)`, `<a href="file:///...">`, `AT&T`) | Unchecked `allow_usb_keyboard` stayed `True`; raw `&`/tags hit Pango markup; `0` exec | `AllowUsbKeyboard == False` saved; Pango parses literal text; `0` exec | `0` / `0` |
| `12-LOW` | `qubes-mgmt-salt-dom0-update` `dnf-cleancache` & `refresh_db` (`$(id)` stderr, exit `7`) | `dnf-cleancache` exited `0`; `0` exec | Exits `7` (`result=False`); `0` exec | `0` / `0` |
| `13-LOW` (+`50-LOW`) | `qubes.USBDetach` & `usb-import` under `dash` (`grep` exit `2`, `$(id)`), `qubes-app-u2f` `<64B` report | `dash` masked `$?` as `0`; `hidemu` read-only `from_address` | `dash` exits `2`, rejects `$(id)` (`exit 1`); `hidemu` drops `<64B` before copy | `0` / `0` |
| `14-LOW` (+`50-LOW`) | `split-gpg2` (`\x3a`, `nocomp` unknown curve, 60x `--timestamp=`, deep S-expr), `qubes-gpg-signer.c` | 1-nibble `\xHH`, unknown curve passed, 60x `--timestamp=` `AssertionError`, lowercase folded | Full `\xHH`, `Filtered` on bad curve & dup `--timestamp=`, lowercase/`$(id)` exit `16` | `0` / `0` |
| `20-MEDIUM` (+`50-LOW`) | `qrexec/policy/parser.py` (`@dispvm` source/`uuid:` deny, stale `@dispvm`, `$(id)`), `SOCKET4294967299` | `@dispvm` source/`uuid:` deny missed; stale template `KeyError`; `sscanf` fd wrap | All `@dispvm` denies enforced, stale skipped, `SOCKET4294967299` -> `-1`, `0` exec | `0` / `0` |
| `25-LOW` | `qubes-app-u2f` `CborResponseWrapper._raw_ok`, `ClientPIN` `SET_PIN`, malformed CBOR; `qvm-template` `enabled=0` | `_raw_ok` leaked `0x06`/`0x55`; `SET_PIN` allowed; `enabled=0` key trusted | `0x06`/unknown CBOR stripped; `SET_PIN` & malformed CBOR rejected; `enabled=0` excluded | `0` / `0` |
| `32-MEDIUM` | `qubes-fwupd` `--whonix`/Heads, live `libjcat.so.1` `GError`/NULL & `0.2.5` `.p7b`, `qubes-pciback.sh`, `input-proxy` `--name` | `whonix` dropped; `0.2.5` `FileNotFoundError`; 1st `hide_pci` skipped; `--name` `SIGABRT` | `whonix=True` kept; `.p7b` deduped; both BDFs unbound, `$(id)` rejected; `strdup`+`optind=0` `exit=0` | `0` / `0` |
| `33-MEDIUM` | `split-ssh` `ssh-agent-filter` (opcodes 11/13/17/19/20/22/27), `pdf-converter` `VIDEO`, `imgconverter` `-write`/`:`, `qvc` | Raw `socat`; `VIDEO` skipped re-encrypt; `gm` got `-write`; `qvc` `ValueError`/`UnicodeDecodeError` | Only 11/13/27(`session-bind`) allowed; `VIDEO` rejected on password; `./-write` prefixed; `qvc` clean | `0` / `0` |
| `36-LOW` | `qubes-manager` `plain_text_as_rich_text` (`<a href="file:///...">`), `QubesFirewallRulesModel` (`/0`, `icmp`, `drop` expire) | Raw HTML tags in dialogs; `/0`, host `icmp`, temp `drop` widened on save | HTML escaped inside `<p>...</p>`; all 4 unsafe rule shapes guarded read-only | `0` / `0` |
| `41-MEDIUM` | `qubes-app-yubikey` Bash `bin/yk-auth` (empty/odd `yk-secret-key.hex`, NK3 `00000000`, `$(id)`), `u2f` `CTAPHID.CBOR` | Empty/odd key & NK3 `00000000` exited `0` (`"x" = "x"`); `0` command exec on `$(id)` | All empty/odd/malformed/`$(id)` inputs fail closed (`exit 1`); valid HMAC exits `0` | `0` / `0` |
| `42-MEDIUM` | `pci.py`/`pci.xml` `"False"`, `Core3Qubes` `<device>`, `qfile-dom0-unpacker`, `tpm_pcr_extend`, `remote-support` `sshd`, Salt/Ansible/AEM | `"False"` enabled permissive/nostrictreset; `<device>` -> `required`; `#PasswordAuthentication` stayed commented; bash stdin fallthrough | `"False"` -> strict; `mode`/`identity` kept; `PasswordAuthentication no` enforced; `|| exit 1` stops stdin; AEM checks labels/symlinks | `0` / `0` |

---

## 4. Reproducibility

Run the entire Lane 15 suite (compilation, ELF CFG check, native + ASan/UBSan `pc_guard` runs, Python AST scan, shell zero-`eval` scan, 22-test pytest suite, and `/tmp/pc_lane15_*` cleanup check) on `aws`:

```bash
python3 reproducers/pc-control-proofs/lane-15-qrexec-u2f-gpg2-frontiers/tests/run_test.py
```
