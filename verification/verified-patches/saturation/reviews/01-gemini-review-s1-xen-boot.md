# Hostile Opposite-Family Security & Regression Review — Lane S1 (`verify-gemini-s1`)

- **Reviewer:** `gemini/gemini-4-carbon`
- **Date:** 2026-12-04
- **Target Reviewed:** `/srv/qubes-lab/runs/saturation-20261204/lane-s1/` (`S1-01`, `S1-02`, `S1-03`)
- **Workspace:** `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s1/` (`lane-s1/`, `/srv/qubes-lab/tracker/`, `/srv/qubes-lab/repos/`, and `dom0` untouched; `lane-s1/SHA256SUMS.txt` verified 100% `OK`)

---

## Executive Verdict Summary

| Item | Patch(es) | Verdict | Summary of Findings |
|---|---|---|---|
| **S1-01** | `qubes-vmm-xen-r43-1011-domctl-lock-leak.patch`<br>`xen-4.19-domctl-createdomain-lock-leak.patch` | **PASS** *(code & patches)*<br>**DOC FIX NEEDED** *(workaround text in `findings.md`)* | Lock, RCU, `domain_create` teardown, and `rover` state in `XEN_DOMCTL_createdomain` are 100% balanced across all error/success paths on `origin/release4.3` (`9a0e6ec`, `4.19.6-7`). **`11327-01` is now upstreamed by `4.19.6-7` (`0510-xsa543.patch`)** and must be dropped when rebasing onto `4.19.6-7`; all other 14 verified Xen patches + `S1-01` apply cleanly with `--fuzz=0` and `git am --whitespace=error`. Threat-model classification (non-QSB DoS, LOW–MEDIUM) is accurate: default Qubes 4.3 policy allows unprivileged AppVMs to spawn `@dispvm` disposables without `ask` via 9 rules, **which also means `findings.md`'s workaround (changing only `VMShell`/`VMExec` to `ask`) is bypassable**. |
| **S1-02** | `qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch`<br>`grub-upstream-kern-xen-cmdline-alloc-failure.patch` | **REGRESSION / INCOMPLETE FIX**<br>*(surgical fix provided)* | **1) Code defect (`cmdline.c:86-87`):** `append_word_to_list()` still calls `grub_fatal()` when `append_char_to_word(ps, '\0', true)` fails. Whenever a word's length is `32 * 2^k` (`32`, `64`, `128`, ...), `current_word_pos == current_word_len` triggers `grub_realloc()`, so OOM on that call **aborts via `grub_fatal()` (`SIGABRT` / `SCHEDOP_shutdown`) and leaks memory** instead of jumping to `cleanup_main` (`2/12` OOM runs crash in `s1-02/repro_32byte_oom.c`).<br>**2) Whitespace error:** Outer `qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch` fails `git am --whitespace=error` (`14 lines add whitespace errors`) on `qubes-linux-pvgrub2` `main` and `release4.3`.<br>Surgical replacement patches in `verify-gemini-s1/patches/` fix both issues (`0/12` + `0/31` sanitizer OOM failures, `git am --whitespace=error` PASS on outer & inner repos). |
| **S1-03** | `qubes-grub2-r43-1120-1121-txt-acm-processor-list.patch` | **PASS** | Struct sizes, dword-vs-byte scaling, and offsets match Intel TXT Software Development Guide Rev 017.4 Appendix A.1 (Tables A-1, A-4, A-7, A-8: `sizeof(struct grub_txt_acm_processor_id) == 24`). All `grub_mul`/`grub_add` integer-overflow checks and truncated `info_table` checks pass a 9-case ASan/UBSan boundary suite (`s1-03/hostile_s1_03.c`). Inner `1120` & `1121` pass `git am --whitespace=error` on GRUB 2.06 (matching `grub2.spec.in` `%prep`); outer patch passes `git am` on `origin/release4.3` (`00e34f1`). |

---

## 1. Detailed Review of `S1-01` (`XEN_DOMCTL_createdomain` Lock Leak)

### 1.1 State-Balance Audit of `do_domctl()` (`xen/common/domctl.c`) at `origin/release4.3` (`9a0e6ec`, `4.19.6-7`)

Verdict: **PASS (100% balanced).**

Tracing `do_domctl()` in `xen/common/domctl.c` from entry (line 323) to exit (line 974) for `op->cmd == XEN_DOMCTL_createdomain`:

1. **Pre-lock `d` initialization (`domctl.c:336-340`):**
   - `case XEN_DOMCTL_createdomain: d = NULL; break;`
   - Regardless of the value of `op->domain` (including an explicit running domain ID such as `5`, `0`, `DOMID_IO`, or `DOMID_INVALID`), `rcu_lock_domain_by_id()` is **never** called at line 370. `d` is unconditionally `NULL` and `copyback` is `false`.
2. **Pre-lock sub-op switch & XSM check (`domctl.c:377-570`):**
   - `XEN_DOMCTL_createdomain` hits `default: break;` in the lockless switch.
   - `xsm_domctl(XSM_OTHER, NULL, op)`: if unprivileged (`ret != 0`), jumps to `domctl_out_unlock_domonly` before `domctl_lock_acquire()`. Since `d == NULL` and `copyback == false`, returns `ret` cleanly.
3. **Lock acquisition (`domctl.c:129-148, 572-578`):**
   - `domctl_lock_acquire()` takes `current->domain->hypercall_deadlock_mutex` and then `domctl_lock` (releasing `hypercall_deadlock_mutex` if `spin_trylock(&domctl_lock)` fails). On failure (`0`), neither spinlock is held and a hypercall continuation is returned cleanly. On success (`1`), **both** spinlocks are held.
4. **All five paths inside `case XEN_DOMCTL_createdomain:` (`domctl.c:655-696`) + epilogue (`domctl.c:964-973`):**

| Path | Condition | `ret` | `d` at `break` | `copyback` | `rover` / `domid` state | `domain_create` / RCU / Locks at Exit |
|---|---|---|---|---|---|---|
| **A: Explicit domid** | `(op->domain > 0) && (op->domain < DOMID_FIRST_RESERVED)` | `-EINVAL` | `NULL` | `false` | `rover` untouched; Xen 4.19 has no global `domid_bitmap` | `domctl_lock_release()` releases both locks; `rcu_unlock_domain` skipped (`d == NULL`). Balanced. |
| **B: Domid exhausted** | `rover >= DOMID_FIRST_RESERVED` (`32752`) | `-ENOMEM` | `NULL` | `false` | `rover` stays at `32752` (never wraps `uint16_t`) | Logs error, breaks to `domctl_lock_release()`; `d == NULL`. Balanced. |
| **C: Domid occupied** | `!is_free_domid(dom)` (`dom = rover++`) | `-EEXIST` | `NULL` | `false` | `rover` incremented by 1 (`<= 32752`) | `is_free_domid()` (`domctl.c:51-63`) unlocks its local `rcu_lock_domain_by_id(dom)` before returning `0`; outer `d == NULL`; `domctl_lock_release()` runs. Balanced. |
| **D: `domain_create()` error** | `IS_ERR(d)` | `PTR_ERR(d)` | Reset to `NULL` (line 687) | `false` | `rover` incremented by 1 (intentional no-reuse design); VT-d `iommu->domid_bitmap` cleaned up in `arch_domain_destroy()` | In `xen/common/domain.c:592-824`, every failure precedes `domlist_update_lock` insertion (line 770) and runs `_domain_destroy(d)` internally (no `domain_kill()` needed). Setting `d = NULL` prevents passing `ERR_PTR` to `rcu_unlock_domain()`. `domctl_lock_release()` runs. Balanced. |
| **E: Success** | `!IS_ERR(d)` | `0` (`-EFAULT` only if guest unmaps `u_domctl` concurrently) | Reset to `NULL` (line 694) | `1` | `dom` active in `domain_list`/`domain_hash` with `refcnt == 1` | `domain_create()` does not hold an RCU lock on `d`; `d = NULL` skips `rcu_unlock_domain()`; `domctl_lock_release()` runs; `op->domain` copied back. Balanced. |

- **`qubes-vmm-xen` `origin/main` (`e1daec47`, Xen 4.22) check:** Confirmed unaffected. In Xen 4.22, Qubes patch `1011` (`8fbbe86`) modifies `domid_alloc()` (`xen/common/domid.c`), which unlocks `domid_lock` and returns `DOMID_INVALID` on explicit domids or exhaustion, allowing `do_domctl()` to release `domctl_lock` through its normal `break` path.

### 1.2 Verification Against `qubes-vmm-xen` `4.19.6-7` (`XSA-543`) and `patches/verified/xen-qemu/`

Tested in `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s1/s1-01/` against exact `origin/release4.3` (`9a0e6ec386ae5e0960a63c665147bf8c67abe0b7`, `4.19.6-7`):

1. **`11327-01-xen-419-hvm-grant-replace-p2m-type.patch` IS NOW UPSTREAMED by `4.19.6-7`:**
   - Commit `99881cb` (`Apply XSA-543 fix`) adds `0510-xsa543.patch` (upstream commit `e1ceabe19e` / `a1bb3efd35c2`, XSA-543 / CVE-2026-142564).
   - Both `0510-xsa543.patch` and our `11327-01` make the exact same semantic fix in `replace_grant_p2m_mapping()` (`xen/arch/x86/hvm/grant_table.c:38-50`): deriving `exp_type = (flags & GNTMAP_readonly) ? p2m_grant_map_ro : p2m_grant_map_rw` and rejecting `type != exp_type || !mfn_eq(old_mfn, frame)`.
   - Applying `11327-01` onto `4.19.6-7` fails as expected (`error: patch failed: xen/arch/x86/hvm/grant_table.c:39`). **Action item for integration:** drop/retire `11327-01` when rebasing `/srv/qubes-lab/tcb/xen-4.19` and `xen-4.19-verified.patch` from `4.19.6-6` to `4.19.6-7`.
2. **All remaining 14 verified Xen patches + `S1-01` apply cleanly on `4.19.6-7`:**
   - Every remaining patch in `tracker/patches/verified/xen-qemu/` (`11325`, `11327-02`, `11327-03`, `11327-04`, `11327-05`, `11327-06`, `11327-07`, `11327-08`, `11327-09`, `h10-02`, `11327-xen-419-xenstored-domain-uaf`) **plus** `tracker/patches/verified/userspace-c/` (`11327b-xen-419-libxenvchan-init-cleanup`, `m2-04-xen-419-vchan-socket-proxy`, `libxl-qmp-01-xen-419-qmp-txbuf-guard`) **plus** `lane-s1/patches/xen-4.19-domctl-createdomain-lock-leak.patch` applied sequentially on top of `4.19.6-7` with **zero fuzz (`patch -p1 --fuzz=0`)** and **`git am --whitespace=error`**.
   - `qubes-vmm-xen-r43-1011-domctl-lock-leak.patch` also applies with `git am --whitespace=error` onto `origin/release4.3` (`9a0e6ec`), all 80 spec patches apply with `patch -p1 --fuzz=0`, and the resulting `xen/common/domctl.c` is byte-identical.

### 1.3 Threat-Model Severity & Default Qubes 4.3 `@dispvm` Policy Verification

Inspected all default qrexec policy files across `qubes-core-admin`, `qubes-core-admin-linux`, `qubes-core-qrexec`, `qubes-core-admin-addon-whonix`, `qubes-app-linux-pdf-converter`, `qubes-video-companion`, `qubes-anaconda-addon`, and `qubes-mgmt-salt-dom0-virtual-machines`:

1. **Which `@dispvm` services are `allow` vs `ask` by default in Qubes OS 4.3?**
   - Initial setup (`qubes-anaconda-addon/org_qubes_os_initial_setup/service/tasks.py:240,318`) creates `default-dvm` and sets global `default_dispvm = default-dvm`, which standard AppVMs (`untrusted`, `work`, `personal`) inherit (`qubes/vm/qubesvm.py:990-994`). (`default-mgmt-dvm` is for dom0 `admin.*`/Salt management calls and cannot be invoked by unprivileged AppVMs because `90-admin-default.policy` denies `admin.*`.)
   - In `/etc/qubes/policy.d/90-default.policy` (`qubes-core-admin` `origin/release4.3:qubes-rpc-policy/90-default.policy`), **seven `@dispvm` services are `allow` without user `ask` confirmation from `@anyvm`**:
     - `qubes.GetImageRGBA * @anyvm @dispvm allow` (line 41)
     - `qubes.OpenInVM * @anyvm @dispvm allow` (line 48)
     - `qubes.OpenURL * @anyvm @dispvm allow` (line 52)
     - `qubes.StartApp * @anyvm @dispvm allow` (line 59)
     - `qubes.VMShell * @anyvm @dispvm allow` (line 102)
     - `qubes.VMExec * @anyvm @dispvm allow` (line 131)
     - `qubes.VMExecGUI * @anyvm @dispvm allow` (line 135)
   - Two preinstalled addon policies add two more unprompted `@anyvm @dispvm allow` rules:
     - `qubes.PdfConvert * @anyvm @dispvm allow` (`90-default-pdf-convert.policy`)
     - `qvc.ScreenShare * @anyvm @dispvm allow` (`90-default-video-companion.policy`)
   - Note on Whonix (`80-whonix.policy`): `@tag:anon-vm` overrides `OpenInVM`, `OpenURL`, and `StartApp` to `ask`, **but still inherits `allow` from `90-default.policy` for `VMShell`, `VMExec`, `VMExecGUI`, `GetImageRGBA`, and `PdfConvert`**.
2. **Can an unprivileged default AppVM exhaust 32,751 `domid`s without user `ask` approval?**
   - **Yes.** Any default AppVM (`untrusted`, `work`, or even `anon-whonix`) can repeatedly invoke e.g. `qrexec-client-vm @dispvm qubes.VMShell </dev/null` without triggering any `ask` dialog. Each PVH disposable consumes 1 `domid` (HVM disposable with stubdom consumes 2 `domid`s), so exhausting 32,751 `domid`s takes ~12–36+ hours of continuous, visible disposable VM starts/shutdowns.
3. **Threat-model severity assessment:**
   - **Agreement with `lane-s1`:** **Outside the Qubes OS threat model (`advisories/02-outside-threat-model-worth-fixing/`, NOT a QSB), LOW–MEDIUM availability.** Qubes OS explicitly excludes guest-induced denial of service from its security threat model / XSA policy, and patch `1011` is intentionally designed to refuse new qubes (`-ENOMEM`) once 32,751 `domid`s have been used since boot. The S1-01 lock-leak bug turns that intended "reboot required; shut down running qubes cleanly" state into a `domctl_lock` livelock that prevents clean shutdown of running qubes (`XEN_DOMCTL_destroydomain` hangs in hypercall continuations), requiring a hard power-off.
4. **Defect in `lane-s1/findings.md` Workaround Text (Must Fix Before Publishing):**
   - `lane-s1/findings.md` (under *Immediate workaround*) states:
     > *"Optional, with a usability cost: change the default `@dispvm` `allow` rules for `qubes.VMShell`/`qubes.VMExec` to `ask` for untrusted qubes. Untrusted qubes then cannot start disposables without a prompt."*
   - **This workaround is incomplete/bypassable:** overriding only `qubes.VMShell` and `qubes.VMExec` leaves **seven** other `@anyvm @dispvm allow` services (`VMExecGUI`, `OpenInVM`, `OpenURL`, `StartApp`, `GetImageRGBA`, `PdfConvert`, `qvc.ScreenShare`) unprompted.
   - **Surgical documentation fix:** Replace that bullet with either `qvm-prefs <qube> default_dispvm ""` (disables `@dispvm` resolution for that qube entirely; see `DispVM.get_dispvm_template` in `qrexec/policy/parser.py:613-625`) or a catch-all policy rule `* * <qube> @dispvm ask` in `/etc/qubes/policy.d/30-user.policy`.

---

## 2. Detailed Review of `S1-02` (`grub-core/kern/xen/cmdline.c` Allocation Failures)

Verdict: **REGRESSION / INCOMPLETE FIX** (both patches miss an OOM `grub_fatal()` crash path in `append_word_to_list()`, and the outer `qubes-linux-pvgrub2` patch fails `git am --whitespace=error`).

### 2.1 Defect 1: Unhandled OOM `grub_fatal()` Abort on Power-of-Two Word Lengths (`32`, `64`, `128`, ...)

In both `qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch` and `grub-upstream-kern-xen-cmdline-alloc-failure.patch`, `append_word_to_list()` (`grub-core/kern/xen/cmdline.c:77-90`) still contains:

```c
  /* No-op on empty words. */
  if (ps->current_word_pos == 0)
    return GRUB_ERR_NONE;

  if (append_char_to_word (ps, '\0', true) != GRUB_ERR_NONE)
    grub_fatal ("couldn't append NUL terminator to word during Xen cmdline parsing");
```

Look at `append_char_to_word (ps, '\0', true)` (`cmdline.c:63-71`):
```c
  if (ps->current_word_pos == ps->current_word_len)
    {
      char *new_word = grub_realloc (ps->current_word, ps->current_word_len * 2);

      if (new_word == NULL)
        return grub_errno;
      ps->current_word = new_word;
      ps->current_word_len *= 2;
    }
```

- Whenever a command-line word has length `32 * 2^k` (`32`, `64`, `128`, `256`, `512` bytes), `ps->current_word_pos == ps->current_word_len` when `append_word_to_list()` is called!
- `append_char_to_word (ps, '\0', true)` therefore calls `grub_realloc (ps->current_word, ps->current_word_len * 2)`.
- When that `grub_realloc()` fails (`NULL`), `append_char_to_word()` returns `grub_errno` (`GRUB_ERR_OUT_OF_MEMORY` != `GRUB_ERR_NONE`), and **`append_word_to_list()` calls `grub_fatal()` (`abort()` in the test harness; `SCHEDOP_shutdown` in Xen PV/PVH GRUB) and leaks `ps.current_word` + `ps.words[0..words_count-1]`** instead of returning `grub_errno` to `cleanup_main`!
- `lane-s1`'s fault-injection test (`tests/c2-grub-xen-cmdline-alloc/harness.c`) missed this only because its 5 hardcoded words had lengths `42`, `17`, `14`, `18`, and `90` — none equal to `32 * 2^k`.

#### Deterministic Reproducer (`/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s1/s1-02/repro_32byte_oom.c`)

Compiled with `-std=gnu11 -Wall -Wextra -Werror -O1 -g -fsanitize=address,undefined` against `lane-s1`'s post-fix `cmdline.c` (both Qubes `0301` and upstream GRUB) using a command line with a 32-byte word and a 64-byte word (`"xen_grub_env_word_len_32_bytes=1 xen_grub_env_word_len_64_bytes=123456789012345678901234567890123"`):

```text
=== qubes-0301: total allocations on 32B+64B cmdline = 12 ===
  [CRASH ON OOM] Allocation #2 exited with 134: GRUB_FATAL CALLED: couldn't append NUL terminator to word during Xen cmdline parsing
  [CRASH ON OOM] Allocation #7 exited with 134: GRUB_FATAL CALLED: couldn't append NUL terminator to word during Xen cmdline parsing
  Result for qubes-0301: 2 / 12 allocation failures crashed!
=== upstream-fixed: total allocations on 32B+64B cmdline = 12 ===
  [CRASH ON OOM] Allocation #2 exited with 134: GRUB_FATAL CALLED: couldn't append NUL terminator to word during Xen cmdline parsing
  [CRASH ON OOM] Allocation #7 exited with 134: GRUB_FATAL CALLED: couldn't append NUL terminator to word during Xen cmdline parsing
  Result for upstream-fixed: 2 / 12 allocation failures crashed!
```

### 2.2 Defect 2: `git am --whitespace=error` Failure on `qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch`

- `grub-upstream-kern-xen-cmdline-alloc-failure.patch` on upstream GRUB (`b07cc37ca`): **`git am --whitespace=error` PASS.**
- Inner `0301-kern-xen-cmdline-Fix-allocation-failure-handling.patch` on GRUB 2.12 + `0001..0300`: **`git am --whitespace=error` PASS** and **`patch -p1 --fuzz=0` PASS.**
- Outer `qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch` on `QubesOS/qubes-linux-pvgrub2` (`main` `b39598f` and `release4.3` `aef14ff`): **`git am --whitespace=error` FAILS**:
  ```text
  Applying: Fix allocation failure handling in the Xen command line parser
  Patch failed at 0001 Fix allocation failure handling in the Xen command line parser
  .git/rebase-apply/patch:47: trailing whitespace.
  ...
  error: 14 lines add whitespace errors.
  ```
  (Caused by 13 `+ \n` blank inner-diff context lines and `+-- \n` inside the newly added `0301-*.patch` file, since `qubes-linux-pvgrub2` has no `.gitattributes`.)

### 2.3 Verification of All Other NULL Checks & Frees in `S1-02`

Every other change in `S1-02` was audited line-by-line and verified sound:
- `append_char_to_word()` grows via temporary `new_word` without losing `ps->current_word` on OOM; `current_word_len * 2` cannot overflow (`GRUB_XEN_MAX_GUEST_CMDLINE == 1024`).
- `append_word_to_list()` shrinks `ps->current_word` via `word`, grows `ps->words` via `words`, increments `ps->words_count` only after `words` succeeds, transfers ownership (`ps->current_word = NULL`) before allocating the next 32-byte scratch buffer, and `cleanup_main` frees `ps.current_word`.
- `param_keys` and `param_vals` use `grub_calloc (ps.words_count, sizeof (char *))` (in GRUB's `grub-core/kern/mm.c:457-578`, `grub_calloc(0, ...)` allocates a 1-header chunk and returns non-NULL on empty command lines `ps.words_count == 0`). When `param_dict_pos = param_dict_len++` runs and either `param_keys[param_dict_pos]` or `param_vals[param_dict_pos]` fails, zero-initialization ensures `cleanup_main` safely calls `grub_free(NULL)` on unallocated slots without leaking a paired key or reading uninitialized memory.

### 2.4 Surgical Fix (Verified)

In `append_word_to_list()` (`grub-core/kern/xen/cmdline.c`):
```c
 static grub_err_t
 append_word_to_list (parser_state_t *ps)
 {
+  char *word, **words;
+  grub_err_t err;
+
   /* No-op on empty words. */
   if (ps->current_word_pos == 0)
     return GRUB_ERR_NONE;
 
-  if (append_char_to_word (ps, '\0', true) != GRUB_ERR_NONE)
-    grub_fatal ("couldn't append NUL terminator to word during Xen cmdline parsing");
+  err = append_char_to_word (ps, '\0', true);
+  if (err != GRUB_ERR_NONE)
+    return err;
```
And for `qubes-linux-pvgrub2`, generating the inner `0301-*.patch` with `-U1 --no-signature` and clean empty context lines eliminates all outer trailing-whitespace lines (including avoiding the preexisting 5-space blank line at `0300`'s `cmdline.c:326`).

Replacement patches written to and verified in `/srv/qubes-lab/runs/saturation-20261204/verify-gemini-s1/patches/`:
- `patches/grub-upstream-kern-xen-cmdline-alloc-failure.patch` -> `git am --whitespace=error` **PASS** on upstream GRUB `b07cc37ca`; **0/12** failures on 32B+64B OOM sweep; **0/31** failures on original OOM sweep.
- `patches/qubes-linux-pvgrub2-0301-cmdline-alloc-failure.patch` -> `git am --whitespace=error` **PASS** on `qubes-linux-pvgrub2` `origin/main` (`b39598f`) and `origin/release4.3` (`aef14ff`); inner `0301` passes **both** `patch -p1 --fuzz=0` and `git am --whitespace=error` on GRUB 2.12; **0/12** + **0/31** ASan/UBSan/LSan OOM failures.

---

## 3. Detailed Review of `S1-03` (`qubes-grub2` R4.3 Intel TXT ACM Processor ID List Bounds)

Verdict: **PASS.**

### 3.1 Verification Against Intel TXT Measured Launch Environment / Software Development Guide (Rev 017.4, Appendix A.1)

Checked every structure layout, scaling factor, version gate, and offset base in `include/grub/i386/txt.h` and `grub-core/loader/i386/txt/acmod.c` against the Intel TXT MLE Developer's Guide:

| Spec Table / Structure | Spec Layout & Units | GRUB Definition & Code Check | Status |
|---|---|---|---|
| **Table A-1:** `ACM Header` (`struct grub_txt_acm_header`) | 128-byte fixed prefix; `HeaderLen` (offset 4), `Size` (offset 24), `ScratchSize` (offset 124) all in **4-byte dwords**; User Area (Info Table) starts at `(HeaderLen + ScratchSize) * 4` bytes from ACM start | `sizeof(struct grub_txt_acm_header) == 128` (`GRUB_PACKED`); `is_acmod()` checks `grub_mul(acm_hdr->size, 4, &size_from_hdr)` and `acmod_size == size_from_hdr`; `get_acmod_info_table()` checks `grub_add(header_len, scratch_size)` and `grub_mul(..., 4)`. | **Exact match** |
| **Table A-4:** `Chipset ACM Information Table` (`struct grub_txt_acm_info_table`) | `UUID` (16B), `ChipsetACMType` (1B), `Version` (1B), `Length` (2B, offset 18..19), `ChipsetIDList` (4B, offset 20), ..., `ProcessorIDList` (4B, offset 40..43, **v4+**, **byte offset from ACM base**), `TPMInfoList` (4B, offset 44..47, v5+) | `sizeof == 48` (`GRUB_PACKED`); `get_acmod_info_table()` validates `length >= 20` and `fits_in_acm(hdr, user_area_off, length)`; `grub_txt_acmod_match_platform()` gates processor check on `info_table->version >= 4` (line 492); `info_table_get(info_table, processor_id_list)` checks `44 <= info_table->length` before reading offset 40..43. | **Exact match** |
| **Table A-7:** `ACM_PROCESSOR_ID_LIST` (`struct grub_txt_acm_processor_id_list`) | `Count` (`uint32_t`, 4 bytes), followed immediately by `Count` `ACM_PROCESSOR_ID` entries | `sizeof(*proc_id_list) == 4` (`GRUB_PACKED`); `fits_in_acm(hdr, info_table_get(info_table, processor_id_list), 4)` rejects `offset == 0`, `uint32_t` overflow, and `offset + 4 > acm_len`. | **Exact match** |
| **Table A-8:** `ACM_PROCESSOR_ID` (`struct grub_txt_acm_processor_id`) | `FMS` (`uint32_t`, 4B) + `FMSMask` (`uint32_t`, 4B) + `PlatformID` (`uint64_t`, 8B) + `PlatformMask` (`uint64_t`, 8B) = **24 bytes** | `sizeof(struct grub_txt_acm_processor_id) == 24` (`GRUB_PACKED`). Patch `1120` replaces `sizeof(*proc_id_list)` (4) with `sizeof(struct grub_txt_acm_processor_id)` (24) in `n_fit_in_acm()`, matching `get_acmod_chipset_list()` and the pointer stride `proc_id++` in `grub_txt_acmod_match_platform()` (line 503). | **Exact match** |

### 3.2 Integer Overflow & Boundary Audit (`s1-03/hostile_s1_03.c`)

1. **`id_entries_off` addition (`acmod.c:234`):** `id_entries_off = info_table->processor_id_list + sizeof(*proc_id_list);` cannot overflow `grub_uint32_t` because `fits_in_acm(hdr, info_table_get(info_table, processor_id_list), 4)` on lines 225-231 already proved `info_table_get(...) != 0` and `processor_id_list + 4 <= acm_len <= UINT32_MAX`. Furthermore `id_entries_off >= 4`, so `n_fit_in_acm()`'s `if (offset == 0) return NULL;` guard will not falsely reject a valid list.
2. **`count * 24` and `id_entries_off + total_size` overflows (`acmod.c:98-105`):** Checked with `grub_mul(size, count, &total_size)` and `grub_add(offset, total_size, &elem_end)` on `grub_uint32_t`, followed by `elem_end > acm_len`.
3. **Hostile 9-case ASan/UBSan test suite (`verify-gemini-s1/s1-03/hostile_s1_03.c`, `-Wall -Wextra -Werror -fsanitize=address,undefined`):**
   - `1. valid ACM (off=3000, count=2)` -> `r=1` **[PASS]**
   - `2. exact-fit end boundary (off=4044, count=2)` (`4044 + 4 + 48 == 4096`) -> `r=1` **[PASS]** (no off-by-one false rejection)
   - `3. off-by-4B past end (off=4048, count=2)` (`4048 + 4 + 48 == 4100 > 4096`) -> `r=0` (`"ACM processor ID entries out of bounds"`) **[PASS]**
   - `4. S1-03 OOB case (off=4032, count=15)` -> `r=0` (`"ACM processor ID entries out of bounds"`) **[PASS]**
   - `5. uint32_t mul overflow (count=0x15555556)` (`24 * 0x15555556 == 0x200000010`) -> `r=0` **[PASS]**
   - `6. uint32_t add overflow (count=0x0aaaaaaa)` (`3000 + 0xfffffff0` wraps `uint32_t`) -> `r=0` **[PASS]**
   - `7. count=0 at exact end (off=4092, count=0)` (`id_entries_off == 4096`, 0 loop iterations) -> `r=0` (`"processor id mismatch"`) **[PASS]**
   - `8. list header OOB (off=4094, count=1)` -> `r=0` (`"ACM processor ID list out of bounds"`) **[PASS]**
   - `9. truncated info_table length=42` (`< 44`) -> `r=0` (`"ACM processor ID list out of bounds"`) **[PASS]**

### 3.3 `git am` Cleanliness & Minor Completeness Notes

- **Inner patches (`1120` & `1121`) on GRUB 2.06 (`grub2.spec.in` `%prep` uses `git am`):** Replicated the full 96-patch `git am` setup on `grub-2.06.tar.xz`, then ran **`git am --whitespace=error`** on `1120` and `1121` -> **PASS (zero warnings/errors)**.
- **Outer patch (`qubes-grub2-r43-1120-1121-txt-acm-processor-list.patch`) on `QubesOS/qubes-grub2` `origin/release4.3` (`00e34f1`):** Plain **`git am` PASSES cleanly**. Running `git am --whitespace=error` on the outer packaging repo flags nested `git format-patch` artifacts (`+ `, `+-- `, and `space-before-tab` on `+ \t\t     proc_id_list->count` where unified diff prepends `' '` to a tab-indented context line, identical to shipped TrenchBoot patches `1111`–`1119`). Because `grub2.spec.in` `%prep` feeds `1120`/`1121` directly to `git am`, keeping standard 3-line `git format-patch` format in `qubes-grub2` is idiomatic and appropriate.
- **Minor completeness nit on `1121`:** `include/grub/i386/txt.h` has three other `(1 << 31)` definitions (`GRUB_TXT_VER_FSBIF_DEBUG_FUSE` at line 202, `GRUB_TXT_VER_QPIIF_DEBUG_FUSE` at line 204 used at `txt.c:990,997`, and `GRUB_SMX_CAPABILITY_EXTENDED_LEAFS` at line 588). Not a bug in GRUB's `-std=gnu99` build and `1121` suffices for `acmod.c` under `-fsanitize=shift`, but if `1121` is sent upstream to TrenchBoot, converting all four `(1U << 31)` constants in `txt.h` at once is cleaner.
