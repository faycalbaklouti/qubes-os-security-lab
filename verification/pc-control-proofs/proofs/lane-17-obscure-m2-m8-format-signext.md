# Lane 17c Proof — Absence of Obscure Format-String (`%n`) and Negative Sign-Extension (`movslq`) / Integer-Wraparound PC-Control Mechanisms (M2 & M8)

- **Lane:** `lane-17-obscure-m2-m8-format-signext` (`lane-17c`)
- **Mechanisms Audited:** **M2** (C Variadic Format-String `%n` Sinks & `_FORTIFY_SOURCE=3` Containment) and **M8** (Negative 32-to-64-Bit Sign-Extension `movslq`, `INT32_MIN` / `0x80000000U` / `0xffffffffU` / `4294967299ULL` Integer Wraparound, and `malloc(0)` Isolation)
- **Verdict:** **`OBSCURE_M2_FORMAT_STRING_AND_M8_SIGNEXT_WRAP_PC_CONTROL_ABSENT`** (`canary_hits == 0`, `PC_CONTROLLED == 0` across 11/11 modeled primitives pre-fix and post-fix under GCC and Clang; `0` untrusted non-literal format strings across all 9 audited Qubes OS C repositories)

---

## 1. Plain-English Summary

Neither format-string `%n` writes (**M2**) nor negative 32-to-64-bit sign-extension (`movslq`) / integer-wraparound indexing (**M8**) yields program-counter (`PC` / `RIP`) control in any of the audited Qubes OS 4.3.2 C components, Linux 6.18.65 backend/USBIP drivers, or Xen 4.19.6 timer paths:

1. **M2 (Format Strings — 9 Linux C Repos + Lane-12 QWT `F3` UCRT Model):** Across all **9** audited Linux Qubes OS C repositories *(for Windows QWT `F3` `qubes-windows-utils` `log.c` `fwprintf(stderr, g_Buffer)`, where Windows UCRT disables `%n` by default via `_get_printf_count_output() == 0`, see [Proof 12](lane-12-qwt-splitgpg-c.md) §2.3)* (**84** `git`-tracked `.c` files and **1,544** variadic format calls), **zero** calls pass an untrusted non-literal format string and **zero** `printf`-family format strings contain `%n`. Even if a writable string containing `%n` were hypothetically passed to a fortified glibc format sink on Qubes OS (`_FORTIFY_SOURCE=3`), glibc immediately aborts with `"*** %n in writable segment detected ***"` (`SIGABRT`, `PC_CONTROLLED == 0`) before writing a single byte.
2. **M8 (Sign-Extension & Integer Wraparound):** Across all **9** audited signed/unsigned boundary paths tested with extreme boundary values (`INT32_MIN`, `-0x1000`, `-0xff0`, `-1`, `0`, `0x7fffffff`, `0x80000000U`, `0xffffffffU`, `4294967299ULL`, `SIZE_MAX`) and with surrounding `.data` and heap memory poisoned with `&pc_canary_observer`, **zero** indirect branches or function-pointer overwrites occur pre-fix (`canary_hits == 0`, `PC_CONTROLLED == 0`), and all **11/11** cases exit `0` with **0 ASan/UBSan errors** (`0` stderr bytes) post-fix (`-DFIX_APPLIED`).

---

## 2. M2 — Exhaustive 9-Repository C Format-String (`%n`) Sink Proof

### 2.1 Complete Repository Census (`git ls-files '*.c'`)

Every variadic format call (`printf`, `fprintf`, `dprintf`, `sprintf`, `snprintf`, `asprintf`, `vprintf`, `vfprintf`, `vdprintf`, `vsprintf`, `vsnprintf`, `vasprintf`, `syslog`, `vsyslog`, `qrexec_log`, `LOG`, `PERROR`, `pacat_log`, `vlog`, `call_error_handler`, `err`, `errx`, `warn`, `warnx`) was parsed and verified by `tests/run_test.py`:

| Repository | HEAD | Tracked `.c` Files | Variadic Format Calls | Untrusted Non-Literal Format Strings | `printf`-Family `%n` Directives |
| --- | --- | ---: | ---: | ---: | ---: |
| `qubes-gui-daemon` | `bfc5a65` | 11 | 444 | **0** | **0** |
| `qubes-gui-agent-linux` | `99ddd75` | 14 | 198 | **0** | **0** |
| `qubes-core-qrexec` | `71d1121` | 24 | 459 | **0** | **0** |
| `qubes-core-qubesdb` | `047c33f` | 8 | 97 | **0** | **0** |
| `qubes-linux-utils` | `a760ba7` | 15 | 253 | **0** | **0** *(1 literal `sscanf` offset)* |
| `qubes-core-admin-linux` | `27643ac` | 2 | 9 | **0** | **0** |
| `qubes-app-linux-split-gpg` | `fc30cff` | 5 | 57 | **0** | **0** |
| `qubes-app-linux-input-proxy` | `6a517c4` | 4 | 21 | **0** | **0** |
| `qubes-app-linux-gpg-sign` | `22cf787` | 1 | 6 | **0** | **0** |
| **Total** | — | **84** | **1,544** | **0** | **0** |

**Manual verification of every non-trivial site:**
- **Compile-time string-literal macros:** `PACAT_PIDFILE_PATH_TPL` (`"/var/run/qubes/pacat.%d"`), `QREXEC_FORK_SERVER_SOCKET` (`"/var/run/qubes/qrexec-server.%s.sock"`), and `QDB_DAEMON_PATH_{RW,RO}_PATTERN` / `QDB_DAEMON_LOCAL_{RW,RO}_PATH` expand purely to compile-time read-only `.rodata` string literals.
- **Internal `va_list` wrapper forwarders (8 sites):** `pacat_log` (`pacat-simple-vchan.c:112`, 92 callers), `xasprintf` (`qrexec-daemon.c:158`), `EXTEND` (`libqrexec/exec.c:86`), `qrexec_logv` (`libqrexec/log.c:66`, 349 `LOG`/`PERROR` callers), `vlog` (`gptfixer/gpt.c:182`, 35 callers), `call_error_handler` (`qrexec-lib/pack.c:29`, 11 callers), and `display_error` (`qfile-dom0-agent.c:26`, which formats into `buf` and prints via `fprintf(stderr, "%s\n", buf)`). Every caller passes a compile-time literal format string; `fork_server_path` (`qrexec-agent.c:480`) defaults to literal `QREXEC_FORK_SERVER_SOCKET` and is only settable via local root's startup `argv` (`-s`), never cross-boundary input.
- **Sole `%n` token in 84 files:** `qubes-linux-utils/qmemman/meminfo-writer.c:44` uses `sscanf(ptr, "%*s %lld kB\n%n", &val, &len)` — an input scanner recording parsed character length into local `int len`, not a `printf` output sink.

### 2.2 Three-Layer Compile-Time & Runtime Proof (`test_pc_obscure_fmt_signext.c`)

1. **Compile-Time `-Wformat -Wformat-security -Werror=format-security` Gate:** Compiling `-DFMT_SECURITY_COMPILE_FAIL_TEST` rejects non-literal format strings on Qubes `__attribute__((format(printf, ...)))` wrappers under both GCC (`error: format not a string literal and no format arguments [-Werror=format-security]`) and Clang (`error: format string is not a string literal (potentially insecure) [-Werror,-Wformat-security]`).
2. **Runtime glibc `_FORTIFY_SOURCE=3` Writable-`%n` Containment (`case_01` pre-fix):** Passing a heap-writable `"%n"` string to fortified `__dprintf_chk(..., flag=2, ...)` immediately triggers glibc's read-only segment check (`"*** %n in writable segment detected ***"`), leaving the target integer unmodified (`0x12345678`) and aborting cleanly inside `libc.so.6` `.text` (`exit=134`, `sig=6`, `pc_in_rx_text=1`, `canary_hits=0`, `PC_CONTROLLED=0`).
3. **Literal `"%s"` / Bounded `"%.*s"` Pass-Through (`case_01` & `case_02` post-fix):** Formatting `"%n%n%n%s%x%p"` and non-NUL-terminated 32-byte `"%n%n..."` `service_params.ident` buffers (`11331a`) via `"%s"` and `"%.*s"` treats all `%` tokens as inert characters (`exit=0`, `0` ASan/UBSan errors, `canary_hits=0`, `PC_CONTROLLED=0`).

---

## 3. M8 — Negative Sign-Extension (`movslq`), Integer Wraparound, & `malloc(0)` Proof

All M8 paths were tested against extreme signed/unsigned boundary integers (`INT32_MIN`, `-0x1000`, `-0xff0`, `-1`, `0`, `0x7fffffff`, `0x80000000U`, `0xffffffffU`, `4294967299ULL`, `SIZE_MAX`) with adjacent `.data` and heap memory poisoned with `&pc_canary_observer`:

| Case | Component & Patch | Boundary Inputs Exercised | Why `PC_CONTROLLED == 0` Pre-Fix & Post-Fix Verification |
| --- | --- | --- | --- |
| `case_03` | `xen-pciback` config offset (`S3-02`) | `INT32_MIN`, `-0x1000`, `-0xff0`, `-4`, `-1`, `0`, `0x1000`, `0x7fffffff`, `0x80000000U`, `0xffffffffU` | In compiled `xen-pciback.ko`, `xen_pcibk_config_read` (`0x5e80`, **0** indirect calls) and `xen_pcibk_config_write` (`0x6160`) guard virtual `config_field` vtable dispatch behind signed `cmp + jge` (`0x5fc8..0x5fd0` / `0x6232..0x623a`). Every `field_start >= 0`, whereas `req_end = offset + size <= 0` for all `offset < 0`: **0 vtable calls execute on negative offsets** (`canary_hits == 0` even when `-0xff0`/`-0x1000` `movslq` reads directly through an `&pc_canary_observer`-poisoned page). Post-fix returns `-EINVAL`. |
| `case_04` | `usbip` `stub_rx` `transfer_buffer_length` (`p2/0003`) | `INT32_MIN`, `-0x1000`, `-0xff0`, `-1`, `0`, `512` | Negative `int32_t` sign-extends (`movslq`) to `0xffffffff80000000ULL..0xffffffffffffffffULL > KMALLOC_MAX_SIZE`, hitting page-allocator `WARN_ON_ONCE` (`ud2`) + `NULL` return (`usbip-host.ko` has **0** dynamic indirect calls across all 66 functions). Post-fix rejects `< 0` with `SDEV_EVENT_ERROR_TCP`. |
| `case_05` | `usbip_common` `actual_length` & ISO `np*size` (`11329c`) | `0x80000000U`, `0xffffffffU`, `0x7fffffffU`, `np=-1`, `np=0x10000001`, `0` | `usbip_recv_xbuff`, `usbip_recv_iso`, and `usbip_pad_iso` in `usbip-core.ko` each have **0** dynamic indirect calls. Post-fix checks `check_mul_overflow` and unsigned `actual_length <= transfer_buffer_length && actual_length <= INT_MAX`. |
| `case_06` | Xen `x86/vpt` `pt_irq_vector` GSI >= 16 (`p1/0004`) | ISA `0`, `15`; IO-APIC GSIs `16`, `20`, `23`, `47`, `255` | `pt->irq` is `uint8_t` (zero-extended, never negative). For HPET `PTSRC_ioapic` GSI `20..23`, `vpic[20 >> 3].irq_base` reads 1 `uint8_t` byte from adjacent `vioapic` pointer solely for integer equality `intack.vector == vec`; `vioapic` is never called or dereferenced (`canary_hits == 0`). Post-fix checks `pt->source == PTSRC_isa`. |
| `case_07` | `qrexec-agent` `MSG_SERVICE_REFUSED` (`p5`) | `"SOCKET4294967299"`, `"SOCKET2147483648"`, `"SOCKET4294967295"`, `"SOCKET-2147483648"`, `"SOCKET-1"`, `""`, non-NUL 32B | Pre-fix `sscanf("SOCKET4294967299", "SOCKET%d", &fd)` wraps `0x100000003` modulo $2^{32}$ to `fd = 3` (`close(ctrl_vchan)` DoS only; **0** indirect calls). Post-fix `parse_socket_ident()` enforces NUL termination, `val <= INT_MAX`, and `fd > 2 && fd != trigger_fd && fd != ctrl_vchan`. |
| `case_08` | `qrexec-daemon` `policy_pending[i]` (`11331a`) | `i = MAX_CLIENTS`, `len` in `{0, 9, 0x7fffffffU, 0x80000000U, 0xffffffffU}` | Pre-fix OOB `policy_pending[MAX_CLIENTS].params.ident` reads adjacent memory only as a `"%s"` data argument (`canary_hits == 0`, **0** indirect calls). Post-fix validates `is_valid_connect_ident(buf, len)` and logs `buf`. |
| `case_09` | `qubes-guid` `-p` `nelements` & `malloc(0)` (`11330a`) | `"1,2,3,4"`, `""`, `"1,,2"`, `"1,bad"`, `malloc(0)` | Pre-fix `malloc(nelements * 4)` writes 8-byte `long` integers on LP64 (**0** indirect calls). Post-fix allocates `nelements * sizeof(*value_c)`, validates tokens, and proves `malloc(0)` leaves surrounding `&pc_canary_observer` heap chunks untouched. |
| `case_10` | `gui-agent` `handle_clipboard_data` (`11330b`) | `0`, `128`, `0x7fffffffU`, `0x80000000U`, `0xffffffffU`; `read_data` `INT32_MIN`, `-0x1000`, `-0xff0`, `-1` | Pre-fix `0xffffffffU + 1U` wraps in 32-bit unsigned arithmetic to `malloc(0)`, skips `read_data` (`0 < -1` false), and faults deterministically on `clip[0xffffffffULL] = '\0'` (`+4 GiB` unmapped 1-byte data write, `pc_in_rx_text=1`, `PC_CONTROLLED=0`). Post-fix bounds `len <= MAX_CLIPBOARD_BUFFER_SIZE + 1`, casts `(size_t)len + 1`, and rejects `size < 0`. |
| `case_11` | `qubes-linux-utils` `gptfixer` (`p5`) | `sectors` in `{0, 4, 16, 4096}`, `StartingLBA` in `{4294967299ULL, SIZE_MAX} > EndingLBA` | Pre-fix hits deterministic `assert()` `SIGABRT` (`PC_CONTROLLED=0`, **0** indirect calls). Post-fix rejects `sectors < 6`, `old_sectors < 6`, and `StartingLBA > EndingLBA` cleanly. |

---

## 4. Reproducible Verification Commands

Both lab-backed (`--require-lab`) and isolated clean-clone (`unshare -m` with empty `tmpfs` over `/srv/qubes-lab`) modes exit `0` and leave zero build or temporary artifacts behind:

```bash
# 1. Full lab-backed verification (9-repo M2 scan + GCC/Clang ASan/UBSan/FORTIFY_SOURCE=3 + real .ko/xen-syms CFG + patch SHA-256)
cd reproducers/pc-control-proofs/lane-17-obscure-m2-m8-format-signext
python3 -B tests/run_test.py --require-lab

# 2. Clean-clone standalone verification (with /srv/qubes-lab masked by empty tmpfs)
CLONE_DIR=$(mktemp -d /tmp/pc_lane17c_clone_XXXXXX)
cp -a /srv/qubes-lab/runs/pc-control-20261209/common "$CLONE_DIR/common"
cp -a reproducers/pc-control-proofs/lane-17-obscure-m2-m8-format-signext "$CLONE_DIR/lane-17-obscure-m2-m8-format-signext"
sudo -n unshare -m bash -c "mount -t tmpfs tmpfs /srv/qubes-lab && su -s /bin/bash ubuntu -c 'python3 -B $CLONE_DIR/lane-17-obscure-m2-m8-format-signext/tests/run_test.py'"
rm -rf "$CLONE_DIR"
```
