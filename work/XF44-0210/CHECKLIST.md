# Bug-Class Checklist — Chunk X44-0210 (`r44`, `xen/lib/*`)

Files covered: `xen/lib/ctype.c:1-38`, `xen/lib/memchr.c:1-35`, `xen/lib/memcmp.c:1-32`, `xen/lib/strchr.c:1-28`, `xen/lib/strcmp.c:1-34`, `xen/lib/strlcat.c:1-41`, `xen/lib/strlcpy.c:1-38`, `xen/lib/strlen.c:1-28`, `xen/lib/strncasecmp.c:1-47`, `xen/lib/strncmp.c:1-36`, `xen/lib/strnlen.c:1-29`, `xen/lib/strpbrk.c:1-33`, `xen/lib/strrchr.c:1-31`, `xen/lib/strsep.c:1-41`, `xen/lib/strstr.c:1-34`, `xen/lib/strtol.c:1-28`, `xen/lib/strtoll.c:1-28`, `xen/lib/strtoul.c:1-61`, `xen/lib/strtoull.c:1-62`, `xen/lib/xxhash64.c:1-296`.

Note on `scope.tsv` reachability: `scope.tsv` assigns class `G` to all 20 files via a blanket `xen/lib` core-services rule. Direct caller tracing on x86 (`r44` with Qubes `xen/.config`) shows only 6 of the 25 functions (`memcmp`, `strchr`, `strcmp`, `strlcpy`, `strlen`, `strnlen`) and the `_ctype[]` data table (`xen/lib/ctype.c`) have runtime paths reachable by an HVM/PVH qube, PV stub domain, or driver domain. The other 19 functions are either uncalled (`xxh64_copy_state`, `xxh64`), boot-only (`strlcat`, `strpbrk`, `strsep`, `strstr`, `simple_strtol`, `xxh64_round`, `xxh64_merge_round`, `xxh64_reset`, `xxh64_update`, `xxh64_digest`), or gated behind dom0-only hypercalls (`memchr`, `strncasecmp`, `strncmp`, `strrchr`, `simple_strtoll`, `simple_strtoul`, `simple_strtoull`).

## a. Sizes, counts, and indices from a guest (overflow, truncation, signedness, off-by-one, missing upper bound)
- Checked every length, count, and byte-comparison loop across all 20 files:
  - `xen/lib/memchr.c:20-22`: `size_t n` checked via `while (n--)` before dereferencing `*p++`; `n == 0` returns `NULL` without dereference; byte match casts `(unsigned char)c`.
  - `xen/lib/memcmp.c:18-21`: `size_t count` checked via `0 < count` before dereferencing `*su1`/`*su2`; `unsigned char` subtraction returns in `[-255, 255]` with no signed overflow. Guest-reachable callers pass small fixed or validated bounds (`xen/arch/x86/hvm/emulate.c:1081`, `xen/arch/x86/x86_emulate/0fc7.c:147`, `xen/arch/x86/pv/emul-inv-op.c:30,41`, `xen/arch/x86/hvm/hvm.c:3854`, `xen/arch/x86/time.c:1771`).
  - `xen/lib/strcmp.c:18-21` and `xen/lib/strncmp.c:19-23`: cast to `unsigned char *`; `||` sequence point avoids advancing past NUL; `strncmp` guards `count != 0`.
  - `xen/lib/strncasecmp.c:17-36`: `unsigned char c1, c2`, guards `len != 0`, stops on NUL or mismatch, returns `(int)c1 - (int)c2`.
  - `xen/lib/strchr.c:14-17` and `xen/lib/strrchr.c:14-20`: cast `c` to `(char)c`; `strrchr` tests `if (p == s) return NULL;` before `--p`, avoiding pointer-before-start UB on empty or non-matching strings.
  - `xen/lib/strlcat.c:19-30` and `xen/lib/strlcpy.c:20-27`: `strlcat` uses `strnlen(dest, size)`, guards `(p - dest) < size` and `dlen < size` before `*(p-1) = '\0'`; `strlcpy` guards `size != 0` and clamps `len = (ret >= size) ? size - 1 : ret` before `memcpy` and `dest[len] = '\0'`.
  - `xen/lib/strlen.c:15-17` and `xen/lib/strnlen.c:16-18`: `strnlen` evaluates `count--` before `*sc != '\0'` (short-circuit prevents dereference when `count == 0`). Verified guest-reachable caller `xen/common/vsprintf.c:142` guards `precision < 0` before passing `precision` as `size_t` to `strnlen`.
  - `xen/lib/strstr.c:14-23`: checks `if (!l2) return (char *)s1;` before `for (l1 = strlen(s1); l1 >= l2; --l1, ++s1)`, ensuring `l2 >= 1` so `--l1` never underflows `size_t`.
  - `xen/lib/strtol.c:15-17`, `xen/lib/strtoll.c:15-17`, `xen/lib/strtoul.c:19-45`, `xen/lib/strtoull.c:19-46`: prefix checks short-circuit on `'\0'` before reading `cp[1]`; digit values come from `isxdigit` (`'0'-'9'`, `'A'-'F'`, `'a'-'f'` only in `_ctype[]`), preventing negative digit values; unsigned multiply/add wraps modulo `2^64` without UB; all x86 callers are boot-only or dom0-only.
  - `xen/lib/xxhash64.c:96-296`: checked `xxh64` (`len >= 32` limit and 8/4/1-byte tail loops), `xxh64_update` (`state->memsize < 32` invariant across `mem64[4]`, `32 - state->memsize` fill, and `b_end - p < 32` tail copy), and `xxh64_digest` (`b_end = mem64 + memsize` within 32-byte `mem64[4]`); all shift counts in `xxh_rotl64` are constants in `(0, 64)`.
  - `xen/lib/ctype.c:4-28` and `xen/include/xen/ctype.h:20`: verified `_ctype[]` contains exactly 256 entries, indexed only via `(int)(unsigned char)(x)` in `[0, 255]`, and bytes `0x00..0x1F`, `0x7F`, and `0x80..0x9F` have zero printable flags (checked against guest-reachable `hvm_print_line` -> `is_console_printable` at `xen/arch/x86/hvm/hvm.c:583`).
- Leads produced: none.

## b. Guest-controlled array indices without `array_index_nospec()` / `evaluate_nospec()`
- Checked every array indexing operation in the chunk:
  - Only static array in the chunk is `const unsigned char _ctype[256]` (`xen/lib/ctype.c:4-28`), accessed via `xen/include/xen/ctype.h:20` `_ctype[(int)(unsigned char)(x)]` (reached with a guest byte via `xen/arch/x86/hvm/hvm.c:583` `hvm_print_line()` -> `is_console_printable(c)`). Because the index is narrowed to an 8-bit `unsigned char` (`[0, 255]`), hardware zero-extension enforces the 256-entry bound without any conditional bounds-check branch that speculative execution could mispredict; no `array_index_nospec()` is applicable or used elsewhere in Xen for `ctype`.
  - No other array in the 20 chunk files is indexed by a guest-controlled value (`state->mem64` in `xxhash64.c` is boot-only and indexed by internal `memsize < 32`).
- Leads produced: none.

## c. Guest memory read twice (double fetch), unchecked guest handles, `copy_from_guest` / `copy_to_guest`
- Searched all 20 files: none invoke `copy_from_guest`, `copy_to_guest`, `__copy_*`, or `guest_handle_okay`; all operate strictly on Xen-mapped pointers passed by callers.
- Checked caller `xen/arch/x86/time.c:1771` (`__update_vcpu_system_time`), which passes guest-shared `&vcpu_info(v, time)` to `memcmp(u, &_u, sizeof(_u))` as a change-detection optimization before writing `*u = _u`; concurrent guest writes to its own shared `vcpu_time_info` page affect only whether Xen refreshes that same guest-writable page.
- All other guest-reachable callers (`hvmemul_phys_mmio_access`, `x86emul_0fc7`, `emulate_forced_invalid_op`, `hvm_ud_intercept`, `vprintk_common`, `do_xen_version`, `hvm_print_line`) copy guest bytes into private Xen buffers before invoking any chunk function.
- Leads produced: none.

## d. Locking, RCU, teardown races, and use-after-free
- Searched all 20 files for global mutable state, locks, RCU, and allocation/free calls: none of the 25 functions hold mutable global state, acquire or release locks, or allocate/free memory. `_ctype[]` (`xen/lib/ctype.c:4`) and `PRIME64_*` (`xen/lib/xxhash64.c:63-67`) are `const` read-only data.
- Checked guest-reachable caller synchronization for shared buffers passed into chunk functions: `vprintk_common()` (`xen/drivers/char/console.c:1014`) holds `console_lock` with local IRQs saved while calling `strchr` and `__putstr` -> `strlen` on static `buf[1024]`; `hvm_print_line()` (`xen/arch/x86/hvm/hvm.c:586`) holds `cons->lock` around `cons->buf` updates.
- Leads produced: none.

## e. Reference counts (`get_page`/`put_page`, `get_domain`/`put_domain`, `rcu_lock_domain_by_id`, grant counts)
- Searched all 20 files: none manipulate page, domain, or grant reference counts.
- Leads produced: none.

## f. Error paths leaving state half-updated
- Checked all functions that mutate caller-provided state (`strlcat`, `strlcpy`, `strsep`, `simple_strtol*`, `xxh64_copy_state`, `xxh64_reset`, `xxh64_update`):
  - `strlcpy` (`xen/lib/strlcpy.c:22-26`) and `strlcat` (`xen/lib/strlcat.c:23-28`) always leave `dest` NUL-terminated whenever `size > 0` (and `dlen < size` for `strlcat`).
  - `strsep` (`xen/lib/strsep.c:22-28`) returns `NULL` on `*s == NULL` without modifying `*s`, and otherwise atomically advances `*s` to `end` (or `NULL`).
  - `xxh64_update` (`xen/lib/xxhash64.c:183-184`) checks `input == NULL` and returns `-EINVAL` before modifying `state->total_len`, `state->memsize`, `state->mem64`, or `state->v1..v4`.
- Leads produced: none.

## g. Hypercall continuations, preemption, and unbounded work
- None of the 20 files implement hypercall continuations or preemption points.
- Checked worst-case loop bounds on all guest-reachable call sites:
  - `memcmp`: at most 16 bytes (`0fc7.c:147`), `sizeof(struct vcpu_time_info)` (32 bytes, `time.c:1771`), `sizeof(long)` (8 bytes, `emulate.c:1081`), or 5/2 bytes (`hvm.c:3854`, `emul-inv-op.c:30,41`).
  - `strchr` / `strlen` / `strnlen`: bounded by `buf[1024]` in `vprintk_common` (`console.c:1008`), `cons->buf[256]` in `hvm_print_line` (`sched.h:384`), or short static Xen strings in `do_xen_version` (`kernel.c:544,580-658`).
  - `strcmp`: short static `desc->handler->typename` literals in `irq_acktype` (`irq.c:1581-1601`).
  - `strlcpy`: bounded by fixed `xen_*` version/capability struct sizes (`<= 1024` bytes) in `do_xen_version`.
  - Quadratic `strstr` and `strpbrk` are boot-only on x86.
- Leads produced: none.

## h. `ASSERT()`-only checks, `BUG()`, `BUG_ON()`, `domain_crash()`, `panic()`
- Searched all 20 files: zero occurrences of `ASSERT`, `BUG`, `BUG_ON`, `domain_crash`, or `panic`.
- Checked `xen/arch/x86/hvm/emulate.c:1081-1082` where `memcmp != 0` triggers `domain_crash(current->domain)` on guest MMIO write-cache mismatch — crashes only the misbehaving guest itself (intended Xen behavior).
- Leads produced: none.

## i. Uninitialized data copied to a guest (padding, partial structures)
- Chunk functions do not copy directly to guests, but `strlcpy` explicitly does not zero-pad trailing bytes (`xen/lib/strlcpy.c:15-16`), and `xxh64_reset` initializes a struct containing padding (`struct xxh64_state` has 4 bytes tail padding after `uint32_t memsize`).
- Checked every guest-reachable `strlcpy`/`safe_strcpy` site in `xen/common/kernel.c:575-662` (`do_xen_version`): `XENVER_extraversion` (line 579), `XENVER_compile_info` (line 590), `XENVER_capabilities` (line 604), and `XENVER_changeset` (line 657) all call `memset(..., 0, sizeof(...))` on the stack buffer prior to `safe_strcpy()` and `copy_to_guest()`.
- Checked `xxh64_reset` (`xen/lib/xxhash64.c:170`): calls `memset(&state, 0, sizeof(state))` before `memcpy(statePtr, &state, sizeof(state))` (and `xxh64_state` is never copied to a guest).
- Leads produced: none.

## j. 32-bit compat translation; PV / HVM / PVH differences; other vCPUs
- Searched all 20 files: architecture- and guest-mode-agnostic pure C library helpers operating on native `size_t` / `unsigned long` / `uint64_t` values with no compat layout translation or cross-vCPU state access.
- Verified `xen/arch/x86/include/asm/string.h` defines no `__HAVE_ARCH_*` overrides on x86, and `xen/include/xen/string.h` maps standard names to `__builtin_*` with fallback to the `xen/lib/*.c` definitions (compiled with `-fno-builtin` and linked into `xen-syms`).
- Leads produced: none.

## k. XSM checks for stub domains and driver domains
- None of the 20 files perform XSM checks themselves; checked XSM gates at all non-boot callers:
  - `do_hypfs_op()` (`xen/common/hypfs.c:687`): `xsm_hypfs_op(XSM_PRIV)` (dom0-only under Qubes dummy XSM) blocks guests, stub domains, and driver domains from reaching `memchr`, `strncmp`, and `simple_strtoul` via hypfs.
  - `do_sysctl()` (`xen/common/sysctl.c:45`): `xsm_sysctl(XSM_PRIV, op)` blocks guests, stub domains, and driver domains from reaching `strncasecmp` (`XEN_SYSCTL_pm_op`) and `strncmp` (`cpufreq_policy_from_governor`).
  - `do_domctl()` (`xen/common/domctl.c:550` and `xen/include/xsm/dummy.h:151-175`): `xsm_domctl(XSM_PRIV, d, op)` blocks guests, stub domains, and driver domains from reaching `XEN_DOMCTL_gethvmcontext` (`hvm_save` -> `strrchr`, `simple_strtoll`, `simple_strtoull`).
  - `do_console_io()` (`xen/drivers/char/console.c:827` and `xen/include/xsm/dummy.h:257-268`): with `CONFIG_VERBOSE_DEBUG` disabled in Qubes `xen/.config`, `CONSOLEIO_write` is restricted to `d->is_console` or `XSM_PRIV` (dom0-only); HVM/PVH domains still reach `_ctype[]` via `hvm_print_line` (port `0xE9`), which only invokes `is_console_printable(c)`.
  - `EVTCHNOP_bind_pirq` -> `pirq_guest_bind()` -> `irq_acktype()` (`xen/arch/x86/irq.c:1581-1601`): reachable by a driver domain or PV stub domain, but `strcmp()` only compares Xen-internal `desc->handler->typename` strings.
- Leads produced: none.

## l. Chunk XSA history
- Checked `/srv/lanes/xenwave/xsa-history.tsv` for all 20 files in `X44-0210`: no historical XSAs touched any of the 20 files (`-` across all rows).
- Leads produced: none.
