# Independent Hostile Security & Patch Audit — Lane P5 (`p5-ipc-fuzz`)

- **Reviewer:** `gemini-4-carbon` (independent hostile auditor)
- **Audited Workspace (read-only):** `/srv/qubes-lab/runs/post-sat-20261204/p5-ipc-fuzz/`
- **Verification Workspace:** `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p5/`
- **Isolation Check:** `/srv/qubes-lab/runs/post-sat-20261204/p5-ipc-fuzz/` verified untouched (`sha256sum -c SHA256SUMS.txt` all `OK`); `/srv/qubes-lab/tracker`, `/srv/qubes-lab/repos`, live `dom0`, and sibling `/srv/qubes-lab/runs/*` untouched.

---

## 1. Executive Summary & Verdicts Across All 10 Findings and 12 Patches

1. **Threat-Model Placement (`Task 2`):** All 10 findings (`P5-01`..`P5-10`) and all 3 standalone `rebased-s6-*` patches belong **strictly** in **`advisories/02-outside-threat-model-worth-fixing/` (Non-QSB)** against Qubes OS 4.3.2 defaults. **Zero** P5 findings meet the Qubes Security Bulletin (`01-in-qubes-threat-model-qsb`) bar — even `P5-10` (`sys-usb -> dom0` `input-proxy-receiver`), where Linux kernel `drivers/input/input.c` (`is_event_supported(code, dev->relbit, REL_MAX)`) independently drops out-of-range `EV_REL`/`EV_LED` codes `16..63` inside `/dev/uinput`.
2. **Adversarial Patch Audit (`Task 1`):** Out of the **12 exported patch files**:
   - **4 patches PASS as-is:**
     - `qubes-app-linux-input-proxy-p5-main.patch` (`P5-10`)
     - `qubes-app-linux-split-gpg2-p5-main.patch` (`P5-08`)
     - `rebased-s6-qubes-app-linux-split-gpg-main.patch`
     - `rebased-s6-qubes-app-linux-split-gpg2-main.patch`
   - **8 patches (5 logical patch sets across `main` / `release4.3`) were BROKEN or PROVEN INCOMPLETE** by deterministic ASan/UBSan, `pytest`, `cargo check`, and `dash` counterexamples, and have **verified replacement patches** exported in `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p5/patches/`:
     1. **`qubes-linux-utils-p5-{main,r43}.patch` (`P5-01`, `P5-02`) — ADJUSTMENT REQUIRED:**
        - `P5-01`: Output buffer `result[max_line_length]` math (`>` instead of `>=`) is exact when `untrusted_str` is NUL-terminated, **but** `unicode.c:341` (`while (untrusted_str[i] && j < max_text_line_length)`) dereferences `untrusted_str[i]` *before* checking `j < max_text_line_length`. Once `P5-01` permits exact-fit multibyte UTF-8 to reach `j == max_text_line_length`, a non-NUL-terminated exact buffer (`malloc(4)` holding `U+20000` `"\xF0\xA0\x80\x80"` with `max_line_length=5`, matching `pure.h:207`'s misleading `@param max_line_length Maximum length of the input string to process`) triggers a **1-byte ASan `heap-buffer-overflow` read at `unicode.c:341:12`** (which did *not* crash pre-`P5-01`).
        - `P5-02`: P5 fuzzed `gpt.c` on the non-`verified/` `root+s6` stack (`report.md` §2) but exported `qubes-linux-utils-p5-{main,r43}.patch` onto `verified/` (`frontiers+s6`), leaving `StartingLBA > EndingLBA` unguarded — our counterexample image (`StartingLBA=24 > EndingLBA=15`) **aborts with `SIGABRT` at `gpt.c:363` (`Assertion 'first_start_byte_offset < last_end_byte_offset' failed`)** on the patched tree!
     2. **`qubes-core-qrexec-p5-{main,r43}.patch` (`P5-03`, `P5-04`, `P5-05`) — BROKEN / INCOMPLETE:**
        - `P5-03`: Default Qubes OS policy `test.Svc * @anyvm @anyvm ask` (because `AnyVM.expand()` yields `DispVM("@dispvm")`) with stale `default_dispvm="deleted-tpl"` **still crashes with `KeyError: 'deleted-tpl'`** at `parser.py:1973` (`collect_targets_for_ask`). Worse, `test.Svc * work @dispvm allow` with `default_dispvm="deleted-tpl"` returns `AllowResolution(target="@dispvm:deleted-tpl")` instead of `AccessDenied`, and with `default_dispvm="vault"` (`template_for_dispvms=False`) returns `AllowResolution(target="@dispvm:vault")` because `.verify()` runs on `DispVM("@dispvm")` before `get_dispvm_template()`!
        - `P5-04`: `sscanf(params.ident, "SOCKET%d", &socket_fd) == 1 && socket_fd >= 0` invokes C11 integer-overflow UB and under LP64 glibc truncates `long -> int`: `"SOCKET4294967296"` (`2^32`) parses as **`socket_fd = 0` (`close(0)`)**, `"SOCKET4294967299"` (`2^32 + 3`) parses as **`socket_fd = 3` (`close(3)` — `ctrl_vchan` or `trigger_fd`)**, and `"SOCKET 3"`, `"SOCKET+3"`, `"SOCKET3garbage"` are all accepted! Also gratuitously removed quotes around `'%s'` in `LOG(WARNING, ...)`.
     3. **`qubes-app-u2f-p5-main.patch` (`P5-06`, `P5-07`) — BROKEN / REGRESSION:**
        - `P5-06`: `CTAPHIDChannel.cont()` raises `CtapError(INVALID_SEQ)` without calling `self.sync()`, **permanently bricking the channel (`CHANNEL_BUSY` forever)** on any out-of-sequence continuation frame.
        - `P5-07` (`int_to_bytes(0)`): `InvalidRequest(0x00).return_code` is **`b""` (0 bytes!)** and `CborResponseWrapper(CtapError(0)).to_bytes()` is **`b""`**, falsifying the commit message claim that `0x00..0x0F` are all fixed.
        - `P5-06` + `P5-07` **Regression on CTAP1 `CTAPHID.MSG`:** Allowing `bcnt == 0` (`P5-06`) while returning `CborRequestWrapper(InvalidRequest(0x01 / 0x12))` in `RequestWrapper.from_bytes()` (`P5-07`) without clamping `code <= 0xFF` in `raise_error(protocol="u2f")` causes `handle_ctaphid_msg(cid, b"")` and `handle_ctaphid_msg(cid, b"\x01\xff")` to emit **invalid 1-byte `b"\x01"` and `b"\x12"` responses** on CTAP1 `CTAPHID.MSG` (which requires 2-byte `SW1 SW2` status words)!
        - `P5-07` (`sys_usb/mux.py`): `_mux()` returns `None` when a plugged-in device times out, which `mux()` interprets as *"no device plugged in yet"* — causing `mux()` to **loop `const.USER_TIMEOUT` (`30`) times**, spawning **30 hung `asyncio.to_thread(call_device, ...)` worker threads** over ~180 seconds!
     4. **`qubes-rpm-oxide-p5-{main,r43}.patch` (`P5-09`) — INCOMPLETE:**
        - Bare `cargo test` (cited in `report.md` §3) does **not** compile `bin/rpmcanon.rs` (`required-features = ["bin"]`) and **fails `s5b_regressions` with `ENOENT`** unless `--all-features` is passed.
        - When `#[cfg(not(target_os = "linux"))]` (the exact block `P5-09` patched!) is actually type-checked with `--all-features`, `rpmcanon.rs` **fails to compile with 2 errors**: `E0412: cannot find type size_t in module std::os::raw` and `E0433: undeclared type CStr`.
     5. **`rebased-s6-qubes-app-linux-usb-proxy-main.patch` — BROKEN:**
        - Dropped `1c09537e`'s POSIX `/bin/sh` (`dash`) fixes on the exact lines touched: `if ! port_status=$(grep ...); then status=$?; exit "$status"` **always sets `status=0`**, causing `qubes.USBDetach` to **exit `0` (silent false-success!)** when the USB port is missing (expected `1`) or `vhci_hcd/status` is unreadable (expected `2`), and `wait_for_attached` in `src/usb-import` **falsely succeeds immediately** when `local_busid` is empty because `[ ! -e "/sys/bus/usb/devices/" ]` is false!

---

## 2. Summary Matrix — Patch & Threat-Model Verdicts

| Patch File | Findings | Threat-Model Placement | Technical Verdict | Required Action |
|---|---|---|---|---|
| `qubes-linux-utils-p5-main.patch` | `P5-01`, `P5-02` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Swap `unicode.c:341` `while` guard order, fix `pure.h` contract docs, and add `StartingLBA > EndingLBA` + `pread64` `EXIT_IO` in `gpt.c`. |
| `qubes-linux-utils-p5-r43.patch` | `P5-01`, `P5-02` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Same as `main`. |
| `qubes-core-qrexec-p5-main.patch` | `P5-03`, `P5-04`, `P5-05` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Validate `default_dispvm` in `DispVM.get_dispvm_template()` + `collect_targets_for_ask()`; replace `sscanf("SOCKET%d")` with strict `parse_socket_ident()` & restore `'%s'` log quotes. (`P5-05` PASS.) |
| `qubes-core-qrexec-p5-r43.patch` | `P5-03`, `P5-04`, `P5-05` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Same as `main`. |
| `qubes-app-u2f-p5-main.patch` | `P5-06`, `P5-07` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Call `self.sync()` on `INVALID_SEQ` in `cont()`; fix `int_to_bytes(0) -> b"\x00"`; clamp `code <= 0xFF` to `APDU.WRONG_DATA` in `raise_error(protocol="u2f")`; return `TIMEOUT`/`USE_NOT_SATISFIED` (not `None`) on `_mux()` timeout. |
| `qubes-app-linux-split-gpg2-p5-main.patch` | `P5-08` | `02-outside-threat-model-worth-fixing` | **PASS** | Keep as-is (`timestamp_seen` bounds `GENKEY` cleanly; stacks on both `rebased-s6` and full stack). |
| `qubes-rpm-oxide-p5-main.patch` | `P5-09` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Add missing non-Linux `CStr` & `libc::size_t` fixes in `rpmcanon.rs`; test with `cargo test --all-features`. |
| `qubes-rpm-oxide-p5-r43.patch` | `P5-09` | `02-outside-threat-model-worth-fixing` | **ADJUST** | Same as `main`. |
| `qubes-app-linux-input-proxy-p5-main.patch` | `P5-10` | `02-outside-threat-model-worth-fixing` | **PASS** | Keep as-is (clean under `clang` & `gcc` ASan/UBSan). |
| `rebased-s6-qubes-app-linux-split-gpg-main.patch` | S6 rebase | `02-outside-threat-model-worth-fixing` | **PASS** | Keep as-is (`git am` clean on `fc30cff92b`, ASan/UBSan + `bash -n`/`dash -n` clean). |
| `rebased-s6-qubes-app-linux-split-gpg2-main.patch` | S6 rebase | `02-outside-threat-model-worth-fixing` | **PASS** | Keep as-is (`git am` clean on `506ed5d5d1`, `pytest` `21 passed, 1 skipped`). |
| `rebased-s6-qubes-app-linux-usb-proxy-main.patch` | S6 rebase | `02-outside-threat-model-worth-fixing` | **ADJUST** | Replace `if ! port_status=$(grep ...); then status=$?` (`status` always `0`!) with `|| { status=$?; ... }` and guard empty `local_busid` in `wait_for_attached()`. |

---

## 3. Detailed Technical Review & Live Counterexample Proofs

### 3.1 `P5-01` & `P5-02` — `qubes-linux-utils` (`qubes-linux-utils-p5-{main,r43}.patch`)

#### A. Deep Scrutiny of `P5-01` (`qrexec-lib/unicode.c:355` `qubes_pure_sanitize_string_safe_for_display`)
1. **Exact Output Buffer (`result`) Allocation Size & NUL-Termination Invariant:**
   - Caller passes `char *result` of capacity `max_line_length` bytes (`0 .. max_line_length - 1`).
   - When `max_line_length == 0`, the function returns `0` immediately without writing to `result`.
   - When `max_line_length >= 1`, line 338 sets `const size_t max_text_line_length = max_line_length - 1;`, already reserving 1 byte for the trailing `'\0'`.
   - `validate_utf8_char_and_return_len()` returns values strictly in `{-4, -3, -2, -1, +2, +3, +4}` (never `0`).
   - On the safe multibyte path (`utf8_ret` in `{2, 3, 4}`), changing `(unsigned int)utf8_ret >= max_text_line_length - j` to `(size_t)utf8_ret > max_text_line_length - j` ensures `j + (size_t)utf8_ret <= max_text_line_length = max_line_length - 1`. After copying `utf8_ret` bytes, `j <= max_line_length - 1`, and line 366 (`result[j++] = '\0'`) writes `'\0'` at `<= result[max_line_length - 1]` and returns `j <= max_line_length`. If `utf8_ret > max_text_line_length - j`, it breaks without writing partial UTF-8 bytes.
   - When `untrusted_str` is **NUL-terminated** (including truncated multibyte UTF-8 right before `'\0'`, such as `"\xC2\0"`, `"\xE0\0"`, `"\xE2\x82\0"`, `"\xF0\x9F\x99\0"`, `"\xF4\x80\x80\0"`), `validate_utf8_char_and_return_len()` stops immediately on seeing `0x00` (`!(0x00 >= 0x80 && 0x00 <= 0xBF) -> return -1`) without reading past the NUL terminator. Verified across exact `malloc(slen + 1)` and `malloc(cap)` allocations under ASan/UBSan (`suite1/test_p5_01_adv.c` mode 0 + upstream `validator-test.c`: **PASS**).

2. **Adversarial Counterexample — `unicode.c:341` Loop Guard Order & `pure.h:204-208` Caller Contract Hazard:**
   - `qrexec-lib/pure.h:204-208` currently documents:
     ```c
     * @param str Input string (read-only)
     * @param result Buffer to store the sanitized output (must be max_line_length)
     * @param max_line_length Maximum length of the input string to process
     ```
     Unlike every other function in `pure.h`, this comment **omits** `"The input must be NUL-terminated"` and **falsely claims** `max_line_length` bounds how many bytes of `untrusted_str` are read.
   - Worse, `unicode.c:341` writes:
     ```c
     while (untrusted_str[i] && j < max_text_line_length)
     ```
     evaluating `untrusted_str[i]` **before** `j < max_text_line_length`!
   - When a 4-byte safe UTF-8 character (`U+20000` = `"\xF0\xA0\x80\x80"`) sits in an exact 4-byte non-NUL buffer (`malloc(4)`) with `max_line_length = 5`:
     - **Pre-`P5-01`:** `4 >= 4` broke out at `i = 0`, exiting cleanly (`r=1 out_len=0`).
     - **Post-`P5-01`:** `4 > 4` is false, `i` and `j` both advance to `4 == max_text_line_length`, and `unicode.c:341` **reads `untrusted_str[4]` out-of-bounds** even though `j == max_text_line_length` (the output buffer is already full!):
       ```text
       ==562941==ERROR: AddressSanitizer: heap-buffer-overflow on address 0x502000000014
       READ of size 1 at 0x502000000014 thread T0
           #0 0x63e0e04b617d in qubes_pure_sanitize_string_safe_for_display qrexec-lib/unicode.c:341:12
       0x502000000014 is located 0 bytes after 4-byte region [0x502000000010,0x502000000014)
       ```
   - **Required Adjustment:** Swap line 341 to `while (j < max_text_line_length && untrusted_str[i])` so `untrusted_str[i]` is never dereferenced once `result` is full, and fix `pure.h` to explicitly require a NUL-terminated `untrusted_str` (since `validate_utf8_char_and_return_len` and unsafe-char `'_'` compression still rely on NUL termination).

#### B. Adversarial Counterexample on `P5-02` (`gptfixer/gpt.c` Stack Gap)
- P5 ran `fuzz_gpt` on the non-`verified/` `root+s6` stack (`report.md` §2), then exported `qubes-linux-utils-p5-{main,r43}.patch` onto `verified/` (`frontiers+s6`), where `read_and_check_gpt()` does **not** reject `entry->StartingLBA > entry->EndingLBA` and calls `err(EXIT_SUCCESS, ...)` on `pread64() == -1`.
- Feeding a 64 KiB disk image with valid GPT CRCs and `StartingLBA = 24 > EndingLBA = 15` (`FirstUsableLBA = 8, LastUsableLBA = 64`) to `qubes-linux-utils-main` (`frontiers + s6 + P5-02`) crashes with `SIGABRT`:
  ```text
  read_and_check_gpt ACCEPTED StartingLBA(24) > EndingLBA(15)! Calling create_new_gpt...
  test_gpt_adv: gptfixer/gpt.c:363: Assertion `first_start_byte_offset < last_end_byte_offset' failed.
  Aborted (core dumped) (exit 134)
  ```
- **Threat-Model Verdict (`P5-01` & `P5-02`):** **`02-outside-threat-model-worth-fixing` (Non-QSB)**. `P5-01` is benign early truncation on exact-fit UTF-8; `gptfix` runs inside a guest's own initramfs on its own block device (`f0c98fdf`: *"will not be used with untrusted inputs in Qubes OS"*).

---

### 3.2 `P5-03`, `P5-04` & `P5-05` — `qubes-core-qrexec` (`qubes-core-qrexec-p5-{main,r43}.patch`)

#### A. Breaking `P5-03` (`qrexec/policy/parser.py` Stale/Invalid `default_dispvm`)
- `P5-03` guarded `DispVMTemplate.expand()` and `DispVMTag.match()`, **but missed `DispVM.get_dispvm_template()` (`parser.py:613`) and `collect_targets_for_ask()` (`parser.py:1973`)**.
- Because `AnyVM.expand()` (`parser.py:531`) **always yields `DispVM("@dispvm")`**, the standard Qubes OS 4.3.2 default policy pattern `Svc * @anyvm @anyvm ask` expands `@dispvm` via `DispVM.get_dispvm_template()`, inserts `"@dispvm:deleted-tpl"` into `targets`, and **still crashes with `KeyError` at `parser.py:1973`**! Furthermore, `Allow.evaluate()` (`parser.py:1232-1253`) calls `.verify()` on `DispVM("@dispvm")` (a no-op) *before* resolving `get_dispvm_template()`, never verifying that the resolved template exists or has `template_for_dispvms == True`!
- Verbatim trace on patched `qubes-core-qrexec-main` (`suite2/test_p5_03_adv.py`):
  ```text
  --- Counterexample 3a: default Qubes @anyvm -> @anyvm ask with stale default_dispvm ---
  File "/qrexec_src/qrexec/policy/parser.py", line 1973, in collect_targets_for_ask
      if info[unwanted_target_name].get("internal", False):
  KeyError: 'deleted-tpl'
  --- Counterexample 3b: @anyvm -> @dispvm allow with stale default_dispvm ---
  3b UNEXPECTEDLY ALLOWED nonexistent DispVM template: @dispvm:deleted-tpl
  --- Counterexample 3d: work2 has default_dispvm=vault (template_for_dispvms=False) ---
  3d UNEXPECTEDLY ALLOWED non-template_for_dispvms VM: @dispvm:vault
  ```
- **Required Adjustment:** Check `template not in _system_info or not _system_info[template]["template_for_dispvms"]` in `DispVM.get_dispvm_template()`, and guard `unwanted_target_name not in info` in `collect_targets_for_ask()`. Verified against all **`152/152` upstream policy `pytest` tests** + `test_p5_qrexec.py` + `test_p5_03_adv.py`.

#### B. Breaking `P5-04` (`agent/qrexec-agent.c:729` `handle_service_refused`)
- `P5-04` checks `if (sscanf(params.ident, "SOCKET%d", &socket_fd) == 1 && socket_fd >= 0) close(socket_fd);`.
- Under C11 §7.21.6.2p10, `%d` overflow is undefined behavior, and on 64-bit Linux (`LP64`) glibc `sscanf` parses a 64-bit `long` and truncates `(int)val` without returning an error, while also accepting leading whitespace, `+`, `0`, and trailing garbage (`suite2/test_p5_04_adv.c`):
  ```text
  input=SOCKET4294967296                 -> rc=1 socket_fd=0 accepted_by_P5_04=1
  input=SOCKET4294967299                 -> rc=1 socket_fd=3 accepted_by_P5_04=1
  input=SOCKET0                          -> rc=1 socket_fd=0 accepted_by_P5_04=1
  input=SOCKET 3                         -> rc=1 socket_fd=3 accepted_by_P5_04=1
  input=SOCKET+3                         -> rc=1 socket_fd=3 accepted_by_P5_04=1
  input=SOCKET3garbage                   -> rc=1 socket_fd=3 accepted_by_P5_04=1
  ```
  Closing `fd = 0` or `fd = 3` (`ctrl_vchan` or `trigger_fd`) kills or corrupts `qrexec-agent`! Also, `P5-04` unnecessarily removed single quotes around `'%s'` in `LOG(WARNING, "Received REFUSED for unknown service request '%s'", params.ident)`.
- **Required Adjustment:** Parse `SOCKET<digits>` with a strict digit-only helper `parse_socket_ident()` bounding `2 < fd <= INT_MAX` and excluding `trigger_fd` and `libvchan_fd_for_select(ctrl_vchan)`, and restore `'%s'` in `LOG(WARNING, ...)`.

#### C. `P5-05` (`fuzz/*_fuzzer.c`) & Threat-Model Verdict (`P5-03`..`P5-05`)
- `P5-05` (`int LLVMFuzzerTestOneInput` returning `0`) **PASSES** cleanly under `-Wall -Wextra -Werror -fsanitize=address,undefined`.
- **Threat-Model Verdict (`P5-03`..`P5-05`):** **`02-outside-threat-model-worth-fixing` (Non-QSB)**. For `P5-03`, `qubesd` independently enforces `template_for_dispvms` in `admin.vm.CreateDisposable` (and `KeyError` fails closed). For `P5-04`, `handle_service_refused` reads from dom0 `ctrl_vchan` and `qrexec-agent.c:918` overwrites `request_id.ident` before sending `MSG_TRIGGER_SERVICE4`, so unprivileged guest users cannot control `params.ident`. `P5-05` is fuzzer-only.

---

### 3.3 `P5-06` & `P5-07` — `qubes-app-u2f` (`qubes-app-u2f-p5-main.patch`)

#### A. Scrutinizing CTAPHID Continuation Buffer Zeroing (`P5-06`) & Channel State Machine
- **Continuation buffer zeroing (`hidemu.py:263`):** `CTAPHIDPacket` is a `ctypes.Union` of `_CTAPHIDPacketInit` (`bcnt` at bytes `5..6`, `data` at bytes `7..63`) and `_CTAPHIDPacketCont` (`data` at bytes `5..63`, 59 bytes). Adding `ctypes.memset(packet.cont.data, 0, chunk_size)` before `ctypes.memmove` zeroes bytes `5..63` on every continuation frame without disturbing `cid` (bytes `0..3`) or `cont.type`/`cont.seq` (byte `4`). Note for threat modeling: `packet` is a local variable inside `write_ctaphid_response()` in the client AppVM's own `qubesctap.client` daemon, so the stale bytes previously left in padding were earlier bytes of that *same* response within the *same* AppVM (zero cross-VM memory leak).
- **Counterexample 6a — `CTAPHIDChannel.cont()` Permanent Channel Brick:** When a multi-frame message (`init.bcnt = 100`) receives an out-of-sequence continuation packet (`cont.seq = 5`), `cont()` raises `CtapError(INVALID_SEQ)` **without calling `self.sync()`**, permanently leaving `self.remaining = 43` and bricking the channel (`CHANNEL_BUSY` on every subsequent `INIT`):
  ```text
  6a cont(seq=5) raised: CTAP error: 0x04 - INVALID_SEQ
  6a CHANNEL PERMANENTLY BRICKED after INVALID_SEQ: CtapError('CTAP error: 0x06 - CHANNEL_BUSY') remaining= 43
  ```

#### B. Three Live Counterexamples / Regressions in `P5-07` (`util.py`, `protocol.py`, `sys_usb/mux.py`)
1. **Counterexample 7a — `int_to_bytes(0)` Returns Empty `b""`:**
   `util.py:200` computes `num.to_bytes((num.bit_length() + 7) // 8, "big")`. For `0`, `(0).bit_length() == 0`, returning **`b""` (0 bytes)** instead of `b"\x00"`, falsifying `P5-07`'s claim for `0x00`:
   ```text
   7a InvalidRequest(0x00).return_code = b'' len= 0
   7a CborResponseWrapper(CtapError(0)).to_bytes() = b''
   ```
2. **Counterexample 7b — CTAP1/U2F 1-Byte APDU Regression from `P5-06` + `P5-07` Interaction:**
   `P5-06` enabled 0-byte `CTAPHID_MSG` (`bcnt=0`), and `P5-07` changed `RequestWrapper.from_bytes(b"")` and `from_bytes(b"\x01\xff")` (non-zero APDU `CLA`) to return `CborRequestWrapper(InvalidRequest(0x01 / 0x12))`. In `hidemu.py:324`, `handle_ctaphid_msg` calls `request.raise_error(protocol="u2f")` *before* checking `isinstance(request, ApduRequestWrapper)`, and `protocol.py:235` wraps `code = 0x01` / `0x12` in `ApduError(code)` without clamping `code <= 0xFF` to `APDU.WRONG_DATA` (`0x6A80`), emitting **invalid 1-byte `b"\x01"` / `b"\x12"` responses on CTAP1 `CTAPHID.MSG`**:
   ```text
   7b handle_ctaphid_msg(b'') -> bcnt=1 payload=b'\x01' (INVALID <2B APDU!)
   7b handle_ctaphid_msg(b'\x01\xff') -> bcnt=1 payload=b'\x12' (INVALID <2B APDU!)
   ```
3. **Counterexample 7c — `sys_usb/mux.py` Spawns `USER_TIMEOUT` (`30`) Hung Worker Threads:**
   P5 only unit-tested `_mux()` directly, never `mux()`! In `mux()` (`mux.py:698-714`), `response is None` means *"no device plugged in yet, sleep 1s and retry `USER_TIMEOUT` (`30`) times"*. Because `P5-07` broke out of `_mux()` on device timeout with `response = None`, `mux()` re-invokes `_mux()` **30 times in a row** against the same hung USB token, spawning **30 un-joinable `asyncio.to_thread(call_device, ...)` worker threads** and stalling ~180 seconds (`30 * (5s + 1s)`):
   ```text
   7c mux() with hung device: calls=3 (expected 1, got USER_TIMEOUT=3!), simulated_sleep=3s
   ```
- **Required Adjustment:** (1) `max(1, (num.bit_length() + 7) // 8)` in `int_to_bytes()`; (2) `self.sync()` before raising `INVALID_SEQ` in `CTAPHIDChannel.cont()`; (3) clamp `if code <= 0xFF: code = int(APDU.WRONG_DATA)` in `RequestWrapper.raise_error(protocol="u2f")`; (4) set `response` to `ApduResponseWrapper(ApduError(APDU.USE_NOT_SATISFIED))` / `CborResponseWrapper(CtapError(CtapError.ERR.TIMEOUT))` when `not done` and `response is None` in `_mux()`. Verified against all **`73/73` upstream `pytest` tests** + `test_p5_06_07_adv.py`.
- **Threat-Model Verdict (`P5-06` & `P5-07`):** **`02-outside-threat-model-worth-fixing` (Non-QSB)**. `qubes-app-u2f` is optional; `P5-06` is intra-AppVM; `P5-07` runs in isolated per-call qrexec processes in `sys-usb` where `GetInfo` never forwarded CBOR payloads to hardware and `_mux()` hangs require a physically wedged USB token.

---

### 3.4 `P5-08` — `qubes-app-linux-split-gpg2` (`qubes-app-linux-split-gpg2-p5-main.patch`) & `rebased-s6-qubes-app-linux-split-gpg{,2}-main.patch`
- **`P5-08` (`splitgpg2/__init__.py`):** Auditing all `send_agent_command()` and `agent_write()` callers confirms `command_GENKEY` was the only Assuan command expanding short repeated options (`--timestamp=` 12B -> 27B) past `MAX_LINE_LENGTH` (`1002`). With `timestamp_seen` + `no_protection`, `GENKEY` output is bounded to at most `51` bytes (`GENKEY --no-protection --timestamp=YYYYMMDDTHHMMSS\n`).
- **Stacking & Test Verification:** Both `rebased-s6-qubes-app-linux-split-gpg2-main.patch` and `qubes-app-linux-split-gpg2-p5-main.patch` apply cleanly in sequence onto clean `origin/main` (`506ed5d5d1`) with `git am --whitespace=error`, pass `bash -n split-gpg2-client`, and pass **`33 passed, 1 skipped`** (`pytest` on full stack) and **`21 passed, 1 skipped`** (`pytest` on standalone `rebased-s6 + p5` stack).
- **`rebased-s6-qubes-app-linux-split-gpg-main.patch`:** Applies cleanly onto `origin/main` (`fc30cff92b`), compiles cleanly with `clang -O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined`, and passes `bash -n gpg-client-wrapper` and `dash -n gpg-import-key`.
- **Threat-Model Verdict (`P5-08`):** **`02-outside-threat-model-worth-fixing` (Non-QSB)** (`allow_keygen` is disabled by default, and `AssertionError` in `agent_write()` failed closed for that single client connection).

---

### 3.5 `P5-09` — `qubes-rpm-oxide` (`qubes-rpm-oxide-p5-{main,r43}.patch`)
- **Finding 1 (`cargo test` vs `cargo test --all-features`):** `rpm-writer/Cargo.toml` gates `[[bin]] name = "rpmcanon"` behind `required-features = ["bin"]`. Running bare `CFLAGS="-Werror" RUSTFLAGS="-D warnings" cargo test` (as written in `report.md` §3) **does not compile `rpmcanon.rs` at all** and fails `s5b_regressions::rpmcanon_dev_null_destination_works_for_unprivileged_caller` with `Os { code: 2, kind: NotFound }`. Passing `cargo test --all-features` compiles `rpmcanon` and passes all test suites on both `fc41` (`rpm-4.20.1`) and `fc44` (`rpm-6.0.2`).
- **Finding 2 (Non-Linux `#[cfg(not(target_os = "linux"))]` Fails to Compile):** `P5-09`'s `rpmcanon.rs` hunk specifically targets non-Linux cleanup (`if cfg!(not(target_os = "linux"))`), yet when the `not(target_os = "linux")` branch in `rpmcanon.rs` is actually checked by `rustc`, it fails with **2 compile errors**:
  ```text
  error[E0412]: cannot find type `size_t` in module `std::os::raw`
     --> rpm-writer/bin/rpmcanon.rs:161:49
  error[E0433]: failed to resolve: use of undeclared type `CStr`
     --> rpm-writer/bin/rpmcanon.rs:169:37
  ```
- **Required Adjustment:** Import `#[cfg(not(target_os = "linux"))] use std::ffi::CStr;` and use `libc::size_t` in `rpmcanon.rs`. Verified with `CFLAGS="-Werror" RUSTFLAGS="-D warnings"` on both Linux (`cargo test --all-features`) and simulated FreeBSD (`cargo check --all-features --bins`).
- **Threat-Model Verdict (`P5-09`):** **`02-outside-threat-model-worth-fixing` (Non-QSB)** (build warning fix + non-Linux cleanup guard).

---

### 3.6 `P5-10` — `qubes-app-linux-input-proxy` (`qubes-app-linux-input-proxy-p5-main.patch`)
- **Code & Sanitizer Verification:**
  - `long_set_all_bits()` safely uses `1UL << (i & (BITS_PER_LONG - 1))` with `size_t i < *_CNT`, avoiding signed shift UB on both LP64 and ILP32.
  - Verified exact bit boundaries (`0`, `*_CNT - 1` set; `*_CNT .. 63` clear) for `REL_CNT` (`16`), `LED_CNT` (`16`), `KEY_CNT` (`768`), and `ABS_CNT` (`64`), plus negative `bit` guards (`-1`, `-63`, `-64`, `INT_MIN`) and `struct uinput_abs_setup absinfo_setup = { 0 };` under both **`clang` and `gcc` `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined`** (`suite6b/test_ip_adv.c`: **PASS**).
- **Linux Kernel `uinput` Bounds & Threat-Model Verdict (`P5-10`):**
  - Although `input-proxy-receiver` sits directly on the **`sys-usb -> dom0` trust boundary**, `register_device()` already passed `REL_CNT` (`16`) and `LED_CNT` (`16`) to `send_bits()`, and Linux kernel `drivers/input/misc/uinput.c` (`uinput_set_bit(..., REL_MAX)`) + `drivers/input/input.c` (`input_get_disposition()` -> `is_event_supported(code, dev->relbit, REL_MAX)`) independently reject/ignore any `EV_REL` or `EV_LED` event with `code > 0x0f` (`15`).
  - Because no security impact beyond redundant `write(fd, &ev, 24)` syscalls ignored by `/dev/uinput` can occur, `P5-10` is strictly **`02-outside-threat-model-worth-fixing` (Non-QSB)** defense-in-depth hardening.

---

### 3.7 `rebased-s6-qubes-app-linux-usb-proxy-main.patch` — Broken `dash` / POSIX `sh` Exit Status & Empty `local_busid`
- When rebasing `s6` onto clean `origin/main` (`e15ab90f9a`) without `1c09537e`, P5 kept `if ! port_status=$(grep ...); then status=$?; exit "$status"` in `qubes-rpc/qubes.USBDetach` and `src/usb-import` and dropped `[ -z "$local_busid" ] ||` in `wait_for_attached()`.
- Per IEEE Std 1003.1 (POSIX `sh`), `!` negates the pipeline exit code, so inside the `then` branch `$?` is **always `0`**! And when `local_busid` is empty (`""`), `[ ! -e "/sys/bus/usb/devices/$local_busid" ]` tests `/sys/bus/usb/devices/` (which exists!), immediately exiting the wait loop with false success:
  ```text
  USBDetach missing-port under dash: returncode=0 (EXPECTED 1, GOT 0!) stderr="Failed to find USB port '0002'"
  USBDetach unreadable-status under dash: returncode=0 (EXPECTED 2, GOT 0!) stderr="grep: .../status: Is a directory\nFailed to find USB port '0002'"
  usb-import wait_for_attached empty local_busid: rc=0 stdout='FALSE_ATTACH_SUCCESS'
  ```
  *(Note: the same `if ! port_status=$(grep ...); then status=$?` bug is also present in `s6`'s `qubes-app-linux-usb-proxy` `release4.3` patch and should be fixed there too when updating `verified/`.)*
- **Required Adjustment:** Use `port_status=$(grep ...) || { status=$?; ... }` in `qubes.USBDetach` and `src/usb-import`, and `while [ -z "$local_busid" ] || [ ! -e "/sys/bus/usb/devices/$local_busid" ]; do` in `wait_for_attached()`. Verified under `dash` (`rc=1`, `rc=2`, and attach-timeout `rc=1` all **PASS**).

---

## 4. Required Patch Adjustments (Key Diffs & Verified Replacement Manifest)

Full `git format-patch` replacement files verified with `git am --whitespace=error` are saved in `/srv/qubes-lab/runs/post-sat-20261204/verify-carbon-p5/patches/`:

| Replacement Patch File | Target Branch | SHA-256 |
|---|---|---|
| `qubes-linux-utils-p5-main.patch` | `main` | `28c99a0dfdcf1e2669762610c9d25073177307396db5f2298f5daa9d4fb1a1f1` |
| `qubes-linux-utils-p5-r43.patch` | `release4.3` | `1c602b562132faba921bedff7061f95dad5a1808b4a1a9ddf2a6e081ae8c218c` |
| `qubes-core-qrexec-p5-main.patch` | `main` | `0a531e9e471023dfc9a48523ce689eecfbefaf31fec7b97267a58e3733d37c40` |
| `qubes-core-qrexec-p5-r43.patch` | `release4.3` | `3242a3852dfeace7140f15c20ce57db7be388c1e07aecef0688ca9308abd0474` |
| `qubes-app-u2f-p5-main.patch` | `main` | `ab727dff1c67c81100f5fda0c51ddc4351d4c8ba1be5edd57b94bd7901ce743a` |
| `qubes-rpm-oxide-p5-main.patch` | `main` | `80b2b84fb2b65ca3eab304154e8711e8f01655faafe93abc48bcc7e25d953d2f` |
| `qubes-rpm-oxide-p5-r43.patch` | `release4.3` | `80b2b84fb2b65ca3eab304154e8711e8f01655faafe93abc48bcc7e25d953d2f` |
| `rebased-s6-qubes-app-linux-usb-proxy-main.patch` | `main` | `c02ede28711677c9b641595fb196a6b32fa09981a1049bb4b7a04d7481e1f0ac` |

### Key Delta Snippets Over P5's Exported Patches

1. **`qubes-linux-utils` (`qrexec-lib/unicode.c`, `qrexec-lib/pure.h`, `gptfixer/gpt.c`):**
   ```diff
   --- a/qrexec-lib/unicode.c
   +++ b/qrexec-lib/unicode.c
   @@ -338,7 +338,7 @@ qubes_pure_sanitize_string_safe_for_display(const char *const untrusted_str,
        const size_t max_text_line_length = max_line_length - 1; // reserve space for null terminator
        size_t i = 0;
        size_t j = 0;
   -    while (untrusted_str[i] && j < max_text_line_length) {
   +    while (j < max_text_line_length && untrusted_str[i]) {
   ```
   Plus `pure.h` NUL-termination/capacity doc fix and `gpt.c` `entry->StartingLBA > entry->EndingLBA` + `pread64` `EXIT_IO` checks.

2. **`qubes-core-qrexec` (`qrexec/policy/parser.py`, `agent/qrexec-agent.c`):**
   ```diff
   --- a/qrexec/policy/parser.py
   +++ b/qrexec/policy/parser.py
   @@ -620,7 +620,11 @@ class DispVM(Target, Redirect, IntendedTarget):
            if source not in _system_info:
                return None
            template = _system_info[source].get("default_dispvm", None)
   -        if template is None:
   +        if (
   +            template is None
   +            or template not in _system_info
   +            or not _system_info[template]["template_for_dispvms"]
   +        ):
                return None
            return DispVMTemplate("@dispvm:" + template)
   ```
   Plus `unwanted_target_name not in info` in `collect_targets_for_ask()`, strict digit-only `parse_socket_ident()` (`2 < fd <= INT_MAX`, excluding `trigger_fd` & `ctrl_vchan`), and preserving `'%s'` in `LOG(WARNING, ...)`.

3. **`qubes-app-u2f` (`util.py`, `hidemu.py`, `protocol.py`, `sys_usb/mux.py`):**
   ```diff
   --- a/qubesctap/util.py
   +++ b/qubesctap/util.py
   @@ -197,4 +197,4 @@ def qrexec_arg(key_handle):
    def int_to_bytes(num):
        """Helper method to write integer as bytes"""
   -    return num.to_bytes((num.bit_length() + 7) // 8, "big")
   +    return num.to_bytes(max(1, (num.bit_length() + 7) // 8), "big")
   ```
   Plus `self.sync()` in `CTAPHIDChannel.cont()`, `if code <= 0xFF: code = int(APDU.WRONG_DATA)` in `RequestWrapper.raise_error(protocol="u2f")`, and setting `TIMEOUT` / `USE_NOT_SATISFIED` when `not done` and `response is None` in `_mux()`.

4. **`qubes-rpm-oxide` (`rpm-writer/bin/rpmcanon.rs`):**
   Add `#[cfg(not(target_os = "linux"))] use std::ffi::CStr;` and change `std::os::raw::size_t` to `libc::size_t` in `rpmcanon.rs`.

5. **`rebased-s6-qubes-app-linux-usb-proxy-main.patch` (`qubes-rpc/qubes.USBDetach`, `src/usb-import`):**
   Replace `if ! port_status=$(grep ...); then status=$?` with `port_status=$(grep ...) || { status=$?; ... }` and guard `[ -z "$local_busid" ] ||` in `wait_for_attached()`.
