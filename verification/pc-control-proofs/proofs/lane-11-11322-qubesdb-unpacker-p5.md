# Lane 11 Program Counter (`PC` / `RIP`) Invariance Proof — QubesDB `#11322`, File Unpackers, `input-proxy`, `linux-utils`, `parse_socket_ident`, and `qubes-rpm-oxide`

- **Lane:** `lane-11-11322-qubesdb-unpacker-p5`
- **Verdict:** `ZERO_PC_CONTROL_CONFIRMED_PRE_AND_POST_FIX` (`PC_CONTROLLED == 0` across all `72/72` dynamic C test executions and `17/17` ELF binaries/objects analyzed)
- **Artifacts in this directory:**
  - `tests/test_pc_11322_unpacker_p5.c` — C `pc_guard.h` + ASan/UBSan pre-fix vs `-DFIX_APPLIED` post-fix verification suite (9 defect families + positive canary calibration)
  - `tests/run_test.py` — Standalone portable runner executing static ELF CFG checks, 8 GCC/Clang native + sanitizer C test matrices, and `qubes-rpm-oxide` safe-Rust/FFI checks
  - `results.log` — Clean verbatim output from `python3 tests/run_test.py`
  - `verdict.json` — Machine-readable classification and proof ledger

---

## 1. Plain-English Summary

None of the defects in Lane 11 allow an attacker (or a misconfigured local caller) to hijack the CPU's Program Counter (`RIP`) either before or after patching:

1. **Upstream `#11322` (`18-MEDIUM`, fixed upstream in `qubes-core-qubesdb` PR `#86` / `v4.3.4`) — `Class A1` read-only stack/padding disclosure:** When `dom0` updates a QubesDB entry, `libqubesdb` and `qubesdb-daemon` serialize a 72-byte `struct qdb_hdr` over vchan without zeroing the unused tail of `char path[64]` or the 3 compiler alignment padding bytes at offsets `65..67`. It is strictly a read-only copy of 72 stack bytes (`write()` / `libvchan_write()`): there is zero out-of-bounds write, zero heap corruption, and zero indirect function call reading from `struct qdb_hdr`. Post-fix (`memset` in client + zeroed `clean_hdr` reconstruction in `daemon/db-cmds.c:verify_hdr()`), leaked post-NUL and padding bytes drop from `35–38` bytes (`26–29/48` live) to `0`.
2. **QubesDB daemon cleanup & resource caps (`17-INFO`, `06-LOW-DOS`) — `Class A` data/protocol/resource logic:** Empty-path `qubesdb_remove("")` reads `path[-1]`, which in `qubesdb-daemon` lands at offset `0` (`uint8_t type`) of the enclosing stack `struct qdb_hdr`; `QDB_RESP_OK` with non-zero `data_len` desynchronizes only the peer's own stream; and unbounded guest entries / `buffer_append` growth are pure memory-consumption issues with zero function pointers in `struct qubesdb_entry` or `struct buffer`.
3. **`qfile-unpacker.c` (`41-MEDIUM`), `qfile-dom0-unpacker.c` (`42-MEDIUM`), `unpack.c`, `unicode.c`, and `qrexec-agent.c:parse_socket_ident` (`50-LOW`) — `Class A` logic, integer-parsing, bounds, and heap-leak defects:**
   - `qfile-unpacker.c`: filesystem mount/chroot sequencing (`is_mounted_same_dev`, `O_NOFOLLOW`, `fchdir` onto bind mount before `chroot(".")`, domain traversal check).
   - `qfile-dom0-unpacker.c`: `getpwuid(atoi(username))` resolving non-numeric usernames to `UID 0` (`root`) and `atoll(UPDATES_MAX_*)` signed negative wraparound.
   - `unpack.c`: `process_one_file_dir()` omitting `free(path_dup)` after `mkdirat()`, leaking up to `16 KiB` per created directory until process exit (never a UAF or double-free).
   - `unicode.c`: `>=` vs `>` dropping an exact-fit multi-byte UTF-8 character at the end of the output buffer, plus checking `j < max_text_line_length` before reading `untrusted_str[i]`.
   - `parse_socket_ident`: `sscanf(ident, "SOCKET%d", &fd)` wrapping `"SOCKET4294967299"` (`2^32 + 3`) to file descriptor `3` and treating `EOF` (`-1`) on empty `""` as truthy.
4. **`qubes-input-proxy` `--name` (`32-MEDIUM`) and `gptfixer` (`50-LOW`) — `Class B` deterministic local aborts (`SIGABRT` in `libc.so.6` `.text`, `PC_CONTROLLED == 0`):**
   - `input-proxy-receiver.c`: local CLI option `-n`/`--name` stores `opt->name = optarg` (aliasing `argv[i]`) without `strdup()`, and `main()` calls `free(opt.name)` on exit. Under contiguous Linux `execve` `argv` layout (and under ASan), `free(opt.name)` deterministically aborts inside `libc.so.6` / ASan (`SIGABRT`, `exit=134`, `pc_in_rx_text == 1`, `ind_br_fault == 0`, `PC_CONTROLLED == 0`). Post-fix uses `strdup(optarg)` and resets `optind = 0` before `getopt_long()`.
   - `gptfixer/gpt.c`: guest-initramfs `assert(sectors >= 6)` aborts via `__assert_fail` (`SIGABRT`, `exit=134`, `pc_in_rx_text == 1`, `ind_br_fault == 0`, `PC_CONTROLLED == 0`) on 8–20 KiB disks; post-fix checks `sectors < 6`, `StartingLBA > EndingLBA`, and `MyLBA != sector_offset` cleanly before any `assert()`.
5. **`qubes-rpm-oxide` (`42-MEDIUM`, `50-LOW`) — `Class A` memory-safe Rust + deterministic `librpm` FFI RAII leak fix:**
   - `openpgp-parser` enforces `#![forbid(missing_docs, unsafe_code, deprecated)]` (`0` unsafe blocks; relative signature expiry `creation_time + validity` is pure `u64` arithmetic).
   - `rpm-parser` enforces `#![forbid(unsafe_code)]` in `header/common.rs`; the 65-byte lead/header mismatch UTF-8 slice bug triggered a safe Rust char-boundary `panic!()` (clean unwind, zero memory corruption), fixed with `String::from_utf8_lossy(&full_name.as_bytes()[..len_to_compare])`.
   - `rpm-crypto` `RpmKeyring::validate_sig()` previously passed `RawSignature` and `DigestCtx` **by value** into `extern "C" fn qubes_rpm_rpmKeyringVerifySig()`, preventing Rust from running their `Drop` impls (`pgpDigParamsFree` and `rpmDigestFinal`) and leaking ~2.3 KiB per signature check — strictly an omitted free, never a double-free, use-after-free, or function-pointer corruption. `rpm-crypto/ffi.c` contains zero function pointers.

---

## 2. Static ELF Control-Flow Graph (`elf_cfg_check.py`) Proof

`common/elf_cfg_check.py` disassembled and inspected all indirect call/jump instructions (`call *`, `jmp *`, retpoline thunks) across the pre-built `#11322` binaries and 15 compiled `.o` objects from `/srv/qubes-lab/repos/*`:

| Binary / Object | Source Component | Functions | Dynamic Indirect Calls | Notes |
|---|---|---:|---:|---|
| `/srv/qubes-lab/runs/live-11322/qdb-r43/daemon/qubesdb-daemon` | `qubes-core-qubesdb` daemon | 114 | `0` in all `qdb_hdr` / vchan / client / buffer handlers | Only `_init` (CRT) and `qubesdb_fire_watches` (`0x404091: call *%rax` -> `db->send_watch_notify`, bound once at startup in `qubesdb_init(write_client_buffered)`) |
| `/srv/qubes-lab/runs/live-11322/libqubesdb.so.patched` | `qubes-core-qubesdb` client lib | 40 | `0` (excluding CRT `_init`) | `qdb_write`, `qdb_rm`, `qdb_read`, `qdb_list`, `qdb_multiread` have `0` indirect calls |
| `qdb-client-pre.o` | `199c446:client/qdb-client.c` (pre-`#11322`) | 18 | **0** | `--assert-zero-indirect-calls` PASS |
| `qdb-client-post.o` | `047c33f:client/qdb-client.c` (post-`#11322`) | 18 | **0** | `--assert-zero-indirect-calls` PASS |
| `db-cmds-pre.o` | `199c446:daemon/db-cmds.c` (pre-`#11322`) | 19 | **0** | `verify_hdr`, `handle_write`, `handle_rm`, `handle_vchan_data`, `handle_client_data`: `0` |
| `db-cmds-post.o` | `047c33f:daemon/db-cmds.c` (post-`#11322`) | 19 | **0** | `--assert-zero-indirect-calls` PASS |
| `db-core.o` | `daemon/db-core.c` | 9 | `1` (`qubesdb_fire_watches` only) | `qubesdb_insert`, `qubesdb_write`, `qubesdb_remove`, `qubesdb_search`: `0` |
| `buffer.o` | `daemon/buffer.c` | 8 | **0** | `buffer_append`, `buffer_substract`: `0` |
| `unpack.o` | `qubes-linux-utils/qrexec-lib/unpack.c` | 20 | **0** | `process_one_file_dir`, `do_unpack_ext`: `0` |
| `qfile-unpacker.o` | `qubes-core-agent-linux/qubes-rpc/qfile-unpacker.c` | 8 | **0** | `is_mounted`, `parse_uid`, `main`: `0` |
| `qfile-dom0-unpacker.o` | `qubes-core-admin-linux/dom0-updates/qfile-dom0-unpacker.c` | 4 | **0** | `prepare_creds_return_uid`, `main`: `0` |
| `unicode.o` | `qubes-linux-utils/qrexec-lib/unicode.c` | 12 | **0** | `qubes_pure_sanitize_string_safe_for_display`, `validate_utf8_char_and_return_len`: `0` |
| `gptfixer.o` | `qubes-linux-utils/gptfixer/gpt.c` | 29 | **0** | `check_gpt_header`, `read_and_check_gpt`, `gpt_adjust_sectors`, `create_new_gpt`: `0` |
| `input-proxy-sender.o` | `qubes-app-linux-input-proxy/src/input-proxy-sender.c` | 11 | **0** | `send_caps`, `ignore_led_events`, `pass_event`, `process_events`: `0` |
| `input-proxy-receiver.o` | `qubes-app-linux-input-proxy/src/input-proxy-receiver.c` | 19 | **0** | `parse_options`, `receive_and_validate_caps`, `register_device`, `validate_and_forward_event`: `0` |
| `qrexec-agent.o` | `qubes-core-qrexec/agent/qrexec-agent.c` | 26 | **0** | `handle_service_refused`, `handle_server_cmd`: `0` |
| `openpgp_parser.o` | `qubes-rpm-oxide/openpgp-parser/src/lib.rs` | 8 | `#![forbid(unsafe_code)]` | Compiled with `rustc -C opt-level=2 --emit=obj` |

### Key Architectural Facts Verified in Disassembly & Source

- **`#11322` `struct qdb_hdr` geometry (`include/qubesdb.h:123-132`):**
  - `offset 0` (`1` byte): `uint8_t type`
  - `offsets 1..64` (`64` bytes): `char path[64]`
  - `offsets 65..67` (`3` bytes): unnamed 4-byte alignment padding
  - `offsets 68..71` (`4` bytes): `uint32_t data_len`
  - Total size = `72` bytes (`0x48`). Disassembly of `verify_hdr @ 0x402400` in `/srv/qubes-lab/runs/live-11322/qdb-r43/daemon/qubesdb-daemon` confirms SSE zeroing (`pxor %xmm0, %xmm0; movaps %xmm0, (%rsp)..0x30(%rsp); movl $0x0, 0x40(%rsp)`), bounded `memcpy` of `strlen(path)` bytes, and 72-byte overwrite of `untrusted_hdr`, with `0` indirect branches.
- **`qubesdb_fire_watches @ 0x404010` callback isolation:**
  - `mov 0x10(%r12), %rax; call *%rax` loads `db->send_watch_notify` at offset `+0x10` of heap singleton `struct qubesdb`, initialized once at startup to `&write_client_buffered`. Stack `struct qdb_hdr` (`%rsp` / `%r13`) is passed solely as the `const char *buf` argument (`mov %r13, %rsi; mov $0x48, %edx`) to `write_client_buffered`. Even when `struct qdb_hdr` is poisoned with `&pc_canary_observer` pointers, `canary_hits == 0` and `PC_CONTROLLED == 0`.
- **`input-proxy-receiver` `--name` glibc `free(argv[i])` fault analysis:**
  - `--name` is a local command-line flag (not untrusted USB guest wire input). Under realistic Linux `fs/exec.c` contiguous `argv` string layout (and under ASan), `free(opt.name)` hits `free(): invalid pointer` -> `SIGABRT` (`sig=6`, `exit=134`) inside `libc.so.6` `r-xp` `.text` (`pc_in_rx_text == 1`, `ind_br_fault == 0`, `PC_CONTROLLED == 0`). (If synthetic stack bytes immediately below `opt.name` happen to clear `IS_MMAPPED` and set `NON_MAIN_ARENA` `0x4` on a 16-byte-aligned address, glibc `arena_for_chunk` performs a data read from `(uintptr_t)p & ~0x3ffffffUL` — an unmapped address 64 MiB below the stack — faulting on a pure data load inside `__GI___libc_free` `.text` with `ind_br_fault == 0` and `PC_CONTROLLED == 0`.) Post-fix `strdup(optarg)` eliminates the invalid `free()` completely (`exit=0, sig=0`).

---

## 3. Dynamic Pre-Fix vs Post-Fix Verification Matrix (`tests/run_test.py`)

`tests/test_pc_11322_unpacker_p5.c` was compiled with `-O2 -g -Wall -Wextra -Werror` across **8 configurations** (`gcc 13.3.0` and `clang 18.1.3` × `{pre_native, post_native, pre_asan_ubsan, post_asan_ubsan_lsan}`). Every binary first verifies that `pc_guard` catches a synthetic function-pointer hijack (`00_positive_calibration_canary`: `canary_hits=1, PC_CONTROLLED=1`) before running all 9 Qubes defect cases:

| Configuration | Compiler & Flags | Exit Code | Positive Calibration | Qubes Cases `PC_CONTROLLED` | Security Assertions |
|---|---|---:|---:|---:|---|
| `gcc_pre_native` | `gcc -O2 -g -Wall -Wextra -Werror` | `1` (expected `1`) | `1` | **`0/9`** | `9/9` pre-fix defects reproduced |
| `gcc_post_native` | `gcc -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED` | `0` (expected `0`) | `1` | **`0/9`** | `9/9` PASS |
| `gcc_pre_asan_ubsan` | `gcc -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined` | `1` (expected `1`) | `1` | **`0/9`** | `9/9` pre-fix defects reproduced |
| `gcc_post_asan_ubsan_lsan` | `gcc -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED` | `0` (expected `0`) | `1` | **`0/9`** | `9/9` PASS (`0` ASan/UBSan/LSan errors) |
| `clang_pre_native` | `clang -O2 -g -Wall -Wextra -Werror` | `1` (expected `1`) | `1` | **`0/9`** | `9/9` pre-fix defects reproduced |
| `clang_post_native` | `clang -O2 -g -Wall -Wextra -Werror -DFIX_APPLIED` | `0` (expected `0`) | `1` | **`0/9`** | `9/9` PASS |
| `clang_pre_asan_ubsan` | `clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined` | `1` (expected `1`) | `1` | **`0/9`** | `9/9` pre-fix defects reproduced |
| `clang_post_asan_ubsan_lsan` | `clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED` | `0` (expected `0`) | `1` | **`0/9`** | `9/9` PASS (`0` ASan/UBSan/LSan errors) |

### Representative Verbatim Trace (`gcc_pre_native` -> `gcc_post_asan_ubsan_lsan`)

```text
--- gcc_pre_native (exit=1, expected=1) ---
=== Lane 11 PC-Control & Security Verification (PRE-FIX (unpatched baseline)) ===
[00_positive_calibration_canary] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 PC_CONTROLLED=1
[01_qdb_11322_hdr_72b] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [01_qdb_11322] client_leaked=35 daemon_after_unpatched_client_leaked=38 status=DEFECT_OBSERVED
[02_qdb_daemon_cleanup_caps] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [02_qdb_daemon] empty_rm_read_before=1 ok_with_data_accepted=1 overflow_guarded=0 watch_cb_safe=1 status=DEFECT_OBSERVED
[03_qfile_unpacker_mount_chroot] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [03_qfile_unpacker] traversal_blocked=0 crossdev_blocked=0 status=DEFECT_OBSERVED
[04_qfile_dom0_unpacker_uid_limits] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [04_dom0_unpacker] bad_user_rejected=0 neg_limit_rejected=0 zero_limit_preserved=1 status=DEFECT_OBSERVED
[05_unpack_dir_strdup_leak] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [05_unpack_dir_leak] leaked_bytes=288 status=DEFECT_OBSERVED
[06_input_proxy_name_free_optind] exit=134 sig=6 pc=0x79538729ebec addr=0x3e8002d481d pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [06_input_proxy] clean_exit=0 sig=6 pc_in_rx_text=1 status=DEFECT_OBSERVED
[07_unicode_utf8_exact_fit] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [07_unicode_utf8] exact_fit_ret=1 exact_fit_kept=0 page_boundary_safe=0 status=DEFECT_OBSERVED
[08_gptfixer_sectors_lba_bounds] exit=134 sig=6 pc=0x79538729ebec addr=0x3e8002d481f pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [08_gptfixer] clean_exit=0 sig=6 pc_in_rx_text=1 status=DEFECT_OBSERVED
[09_qrexec_parse_socket_ident] exit=0 sig=0 pc=0x6466863d3440 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [09_parse_socket_ident] wrap_fd=3 empty_fd=777 valid_fd=15 status=DEFECT_OBSERVED
PC_INVARIANCE_SUMMARY: 9/9 Qubes defect cases had PC_CONTROLLED=0 (pc_in_rx_text=1, ind_br_fault=0, canary_hits=0)
SECURITY_REGRESSION_SUMMARY: passed=0/9 defect_failures=9

--- gcc_post_asan_ubsan_lsan (exit=0, expected=0) ---
=== Lane 11 PC-Control & Security Verification (POST-FIX (-DFIX_APPLIED)) ===
[00_positive_calibration_canary] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=1 PC_CONTROLLED=1
[01_qdb_11322_hdr_72b] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [01_qdb_11322] client_leaked=0 daemon_after_unpatched_client_leaked=0 status=PASS
[02_qdb_daemon_cleanup_caps] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [02_qdb_daemon] empty_rm_read_before=0 ok_with_data_accepted=0 overflow_guarded=1 watch_cb_safe=1 status=PASS
[03_qfile_unpacker_mount_chroot] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [03_qfile_unpacker] traversal_blocked=1 crossdev_blocked=1 status=PASS
[04_qfile_dom0_unpacker_uid_limits] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [04_dom0_unpacker] bad_user_rejected=1 neg_limit_rejected=1 zero_limit_preserved=1 status=PASS
[05_unpack_dir_strdup_leak] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [05_unpack_dir_leak] leaked_bytes=0 status=PASS
[06_input_proxy_name_free_optind] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [06_input_proxy] clean_exit=1 sig=0 pc_in_rx_text=1 status=PASS
[07_unicode_utf8_exact_fit] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [07_unicode_utf8] exact_fit_ret=3 exact_fit_kept=1 page_boundary_safe=1 status=PASS
[08_gptfixer_sectors_lba_bounds] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [08_gptfixer] clean_exit=1 sig=0 pc_in_rx_text=1 status=PASS
[09_qrexec_parse_socket_ident] exit=0 sig=0 pc=0x60e7c8442400 addr=0x0 pc_in_rx_text=1 ind_br_fault=0 canary_hits=0 PC_CONTROLLED=0
  -> [09_parse_socket_ident] wrap_fd=-1 empty_fd=-1 valid_fd=15 status=PASS
PC_INVARIANCE_SUMMARY: 9/9 Qubes defect cases had PC_CONTROLLED=0 (pc_in_rx_text=1, ind_br_fault=0, canary_hits=0)
SECURITY_REGRESSION_SUMMARY: passed=9/9 defect_failures=0
```

---

## 4. Reproducing This Proof

From any working directory on `aws`:

```bash
python3 reproducers/pc-control-proofs/lane-11-11322-qubesdb-unpacker-p5/tests/run_test.py
```
