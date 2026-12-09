# Lane 08 Cross-Boundary Program Counter (`PC` / `RIP`) Control Proof

- **Lane:** `lane-08-11331-dom0-xen-devs-qrexec`
- **Upstream Issue & Scope:** `#11331` (`11331a` `qrexec-daemon`, `11331b` `xen-gntalloc`, `11331c` `xen-gntdev`, `11331d` `xen-evtchn` / `events_base`, `11331e` `xen-privcmd`, `11331f` `xen-pciback`, `11331g` `xen-scsiback`), plus Advisory `31-MEDIUM` companions (`11327b` `libxenvchan`, `m2-04` `vchan-socket-proxy`, `libxl-qmp-01` `libxl_qmp`, and `11330c` `pacat-simple-vchan` cross-checked with Lane 10) and Advisory `16-LOW` (`qrexec` smaller C fixes).
- **Overall Verdict:** **`ZERO_CROSS_BOUNDARY_PC_CONTROL_CONFIRMED_PRE_AND_POST_FIX`** (`PC_CONTROLLED == 0` and `canary_hits == 0` across all 12 subtests pre-fix and post-fix).

---

## 1. Plain-English Summary & Boundary Classification Matrix

None of the defects in Advisories `28-HIGH-LOCAL`, `31-MEDIUM`, or `16-LOW` allow a compromised guest qube or stubdomain to hijack the Program Counter (`PC` / `RIP`) of `dom0` or another qube:

| Finding | Component | Boundary Class | Cross-Qube Trust Boundary? | Why `PC` / `RIP` Control Was Not Observed on Tested Binaries & Paths | Verified Fix |
|---|---|---|---|---|---|
| **`11331a` (`QREXEC-01`)** | `qrexec-daemon` (`policy_pending[256]`, `reap_children`) | **Class A1** (read-only `.bss` OOB + slot leak) | Yes (guest fills slots via signal-killed policy helpers; local dom0 client sends `MSG_SERVICE_CONNECT`) | `struct _policy_pending` (40 bytes) and adjacent `.bss` `clients[256]` contain **zero pointers and zero function pointers**; `qrexec-daemon` `.text` (4,919 instructions) has **zero dynamic indirect calls**. Pre-fix `i == 256` performs a 1-time read-only `.bss` load into `qrexec_log()` and closes the client fd. | `11331a-qubes-core-qrexec-daemon-safety-{main,r43}.patch` |
| **`11331a` (`QREXEC-02`)** | `qrexec-daemon` (`handshake_and_go`, `send_service_refused`) | **Class A** (deterministic NULL data load) | Yes on upstream `main` (R4.4 only; absent in Qubes 4.3.2 `4.3.15`) | Dereferences `cmd->cmdline` (`NULL + 0x8`) inside the **forked per-request child**, raising `SIGSEGV` at `addr=0x8` with `RIP` inside `.text` (`pc_in_rx_text=1, ind_br_fault=0`). Parent daemon continues unaffected. | `11331a-qubes-core-qrexec-daemon-safety-main.patch` |
| **`16-LOW` (C items)** | `qrexec-agent` (`handle_service_refused`), `libqrexec` (`load_service_config`) | **Class A1** (read-only format over-read / `EOF` fd close) | Yes (`dom0` -> VM `qrexec-agent`) | 32-byte `params.ident` over-reads into `LOG("%s")` or treats `sscanf` `EOF` (`-1`) as truthy `close(socket_fd)`; `load_service_config()` `free(user)` is uncalled dead code (`0` indirect calls). | `patches/qubes-core-qrexec.patch` |
| **`11331b` (`W2-4-01`)** | `xen-gntalloc.ko` (`gntalloc_vma_close` vs `gntalloc_mmap`) | **Class B** (no cross-qube boundary) | **No** (`/dev/xen/gntalloc` is `0660 root:qubes` local to the domain; `%qubes` already has `NOPASSWD: ALL` by default) | Requires local `qubes`-group fd access inside the same domain (no remote guest trigger). `xen-gntalloc.ko` has **0 dynamic indirect calls** across all 24 symbols. | `11331b-linux-xen-gntalloc.patch` |
| **`11331c` (`W2-4-02..04`)** | `xen-gntdev.ko` (`mremap` `find_normal_page`, `unmap_data`, `dmabuf`) | **Class B** (no cross-qube boundary) | **No** (`/dev/xen/gntdev` is `0660 root:qubes` local to the domain) | Requires local `qubes`-group fd access inside the same domain. `xen-gntdev.ko` has **0 dynamic indirect calls** across all 98 symbols. | `11331c-linux-xen-gntdev.patch` |
| **`11331d` (`W2-4-05..06`)** | `xen-evtchn.ko` & `events_base.o` (`BIND_STATIC`, `refcnt`, `eoi_list`) | **Class B** (no cross-qube boundary) | **No** (`/dev/xen/evtchn` is `0660 root:qubes` local to the domain) | Requires local `qubes`-group fd access inside the same domain. `evtchn_ioctl`, `evtchn_bind_to_user`, `lateeoi_list_add/del`, `delayed_free_irq`, and `evtchn_make_refcounted` have **0 dynamic indirect calls**. | `11331d-linux-xen-evtchn.patch` |
| **`11331e` (`W2-4-07`)** | `xen-privcmd.ko` (`privcmd_ioctl_mmap_resource`, `privcmd_close`) | **Class B** (no cross-qube boundary) | **No** (`/dev/xen/privcmd` is `0660 root:qubes` local to the domain; `W2-4-08` `CONFIG_XEN_PRIVCMD_EVENTFD` is disabled) | Requires local `qubes`-group fd access inside the same domain. `xen-privcmd.ko` has **0 dynamic indirect calls** across all 58 symbols. | `11331e-linux-xen-privcmd.patch` |
| **`11331f` (`M4-02`)** | `xen-pciback.ko` (`xen_pcibk_disconnect`) | **Class C** (no direct PC control; stubdom disconnect spin) | Yes (stubdomain `sys-net-dm`/`sys-usb-dm` -> `dom0`, not HVM) | `xen_pcibk_disconnect`, `xen_pcibk_do_op`, and `xen_pcibk_handle_event` have **0 dynamic indirect calls**; hostile review refuted `lateeoi` UAF on `WQ_PERCPU` and confirmed `xenwatch` disconnect deadlock (DoS). | `11331f-linux-xen-pciback.patch` |
| **`11331g` (`M4-05`)** | `xen-scsiback.ko` (`scsiback_gnttab_data_map`, `scsiback_disconnect`) | **Class B** (unloaded `=m` module) | **No** (never loaded in Qubes OS 4.3.2) | Module is `=m` and never loaded in Qubes OS 4.3.2; furthermore, `xen-scsiback.ko` has **0 dynamic indirect calls** across all 92 symbols. | `11331g-linux-xen-scsiback.patch` |
| **`11327b` (`M2-03`)** | `libxenvchan` (`init.c`, `io.c`) | **Class B** (local init error) | **No** (local XenStore/gntshr init failure freeing local `malloc` arena) | `struct libxenvchan` has **0 function pointers**; uninitialized local heap pointer passed to `free()` triggers deterministic allocator abort (`SIGABRT`, `pc_in_rx_text=1, PC_CONTROLLED=0`). | `11327b-xen-419-libxenvchan-init-cleanup.patch` |
| **`m2-04` (`M2-04`)** | `vchan-socket-proxy` (`data_loop`) | **Class B** (`AF_UNIX` `EAGAIN`) / **Class A** (stubdom `0x01` marker) | Local `AF_UNIX` only for `insiz=-1`; stubdomain `0x01` causes `EBADF` only | Cross-domain stubdomain `0x01` reconnect marker causes zero memory corruption (`EBADF` double-close + retained `outbuf`); `EAGAIN` `insiz = -1` requires local `AF_UNIX` `input_fd`. | `m2-04-xen-419-vchan-socket-proxy.patch` |
| **`libxl-qmp-01` (& `11330c`)** | `libxl_qmp.c` (`virtxend`), `pacat-simple-vchan.c` | **Class A** (deterministic `SIGABRT` DoS) | Yes (stubdomain -> `virtxend`; guest -> `pacat`) | Pipelined QMP reply with predictable ID `0x786c7101` hits `assert(!ev->tx_buf)` -> `SIGABRT` inside `libc` (`pc_in_rx_text=1, PC_CONTROLLED=0`). Guest-alone `11330c` hits `pa_stream_is_corked(NULL)` `SIGABRT` (cross-checked in Lane 10). | `libxl-qmp-01-xen-419-qmp-txbuf-guard.patch`, `11330c-*.patch` |

---

## 2. Static ELF Hardening, Struct Geometry & Disassembly Proofs

### 2.1 `qrexec-daemon` & `libqrexec-utils.so.4` (`#11331a`, `16-LOW`)

Inspected pre-built binaries:
- `/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/qrexec-daemon` (`SHA-256: f3dc2e9c610c95d64f245da689ee9c08cb0457fc9140c0c6c52ab64ea6c7d81e`)
- `/srv/qubes-lab/runs/live-dom0-daemons/bin/qrexec-daemon.fc41` (unstripped symbol peer, `SHA-256: 7603b28e44ff5ef47fdbe6739200277ec70a2bcb7a4ecd9e16abfced902fa5aa`)
- `/srv/qubes-lab/runs/live-dom0-daemons/stage/dom0-bin/libqrexec-utils.so.4` (`SHA-256: 0df92088d82d42062e62672e5fb8d88cdc50c91a5a606fc83b2b1eb131b713e4`)

1. **ELF Hardening (`readelf -h -l -d -Ws`):**
   - **PIE:** `Type: DYN (Position-Independent Executable file)`, `FLAGS_1: NOW PIE`
   - **NX:** `GNU_STACK` flags `RW` (non-executable stack)
   - **Full RELRO:** `GNU_RELRO` (`0xca98..0xd000` covering `.init_array`, `.fini_array`, `.data.rel.ro`, `.dynamic`, `.got`) + `FLAGS: BIND_NOW`
   - **Stack Protector:** `__stack_chk_fail@GLIBC_2.4` (`0x11a0`) enforcing `%fs:0x28` stack canaries across 20 functions (`stack_chk=20`).

2. **Exact `struct _policy_pending` & `.bss` Layout (`daemon/qrexec-daemon.c:77-99` + `nm -n`):**
   ```c
   struct service_params {
       char ident[32];          /* +0x04..+0x23: 32-byte ASCII array */
   };
   struct _policy_pending {
       pid_t pid;                          /* +0x00..+0x03: 4-byte signed integer */
       struct service_params params;       /* +0x04..+0x23: 32-byte char array */
       enum policy_response response_sent; /* +0x24..+0x27: 4-byte enum integer */
   }; /* sizeof == 40 bytes (0x28) — ZERO function pointers, ZERO data pointers */
   ```
   Exact `.data`/`.bss` symbol map in `qrexec-daemon.fc41`:
   - `0x0000d008 d policy_pending_max` (initialized to `-1` = `0xffffffff`)
   - `0x0000d580 b used_vchan_ports` (`int[256]`, `0x400` bytes)
   - `0x0000d980 b policy_pending` (`struct _policy_pending[256]`, `256 * 0x28 = 0x2800` bytes: `0xd980..0x10180`)
   - `0x00010180 b clients` (`struct _client[256]` where `struct _client { int state; int version; }`: `0x10180..0x10980`)
   - `0x00010980 b sigchld` (`int`), `0x00010984 b local_pid` (`pid_t`), `0x00010988 b local_stdout_fd` (`int`)

   When pre-fix `handle_cmdline_body_from_client()` misses all 256 occupied `policy_pending` entries (`i == 256`), `policy_pending[256].params.ident` resolves to `0x10184` (`&clients[0].version`), performing a **read-only** `%s` load of integer `.bss` slots into `qrexec_log()` and jumping directly to `terminate:`.

3. **CFG & Disassembly Verification (`elf_cfg_check.py` + `objdump -d`):**
   - **Entire `qrexec-daemon` `.text` (`0x1600..0x6bc2`, 4,919 instructions): `dyn_indirect_calls = 0`!**
   - `handle_execute_service` (`0x4960`, 530 insns, `dyn_indirect_calls=0`, `stack_chk=1`): inlines `find_policy_pending_slot()` (`0x49c0: add $0x1,%r13d; add $0x28,%rax; cmp $0x100,%r13d; je 4cd0`), bounding slot allocation strictly to `0..255` and refusing slot `256` at `0x4cd0`.
   - `signal_handler` (`0x3e10`, 10 insns, `dyn_indirect_calls=0`) & `sigchld_handler` (`0x5540`, 3 insns, `dyn_indirect_calls=0`): store literal `$0x1` into `terminate_requested` (`0xd168`), `child_exited` (`0xd16c`), or `sigchld` (`0x10980`) and execute `ret`.
   - `main` (`0x1780`, 1,922 insns, `dyn_indirect_calls=0`, `stack_chk=1`): inlines `reap_children()` (`0x1e1f: call waitpid@plt`) and `handle_cmdline_body_from_client()` (`0x3808: call strcmp@plt; add $0x28,%rbx`).
   - `send_service_refused` (`0x3f20`, 59 insns, `dyn_indirect_calls=0`, `stack_chk=1`): tests `%rdi` (`vchan != NULL`) at `0x3f39` before `libvchan_send@plt`.
   - `handshake_and_go` (`0x6730`, 119 insns, `dyn_indirect_calls=0`, `stack_chk=1`): on R4.3 (`4.3.15`) does not even dereference `cmd->cmdline` on `prepare_ret != 0`; on upstream `main` (R4.4), patch `11331a` guards `cmd ? cmd->cmdline : "(unparsed)"`.

### 2.2 Linux `6.18.64` / `6.18.65` Xen Kernel Modules (`#11331b..g`)

Inspected pre-built kernel objects under `/srv/qubes-lab/runs/wave3-linux-kernel/out/ko/`:
- **`xen-gntalloc.ko`** (`SHA-256: b6d66655...`, 24 functions): **`0` dynamic indirect calls** (`--assert-zero-indirect-calls` PASS). `gntalloc_vma_close` (`0x170`) iterates `0..priv->count - 1` loading `priv->grefs[i]` (`mov 0x8(%rbp,%rax,8),%rdi`), calling `__del_gref` (`0x60`) directly, and returning via `__x86_return_thunk`.
- **`xen-gntdev.ko`** (`SHA-256: 58270c3d...`, 98 functions): **`0` dynamic indirect calls** (`--assert-zero-indirect-calls` PASS). `gntdev_vma_find_normal_page` (`0x10`) checks `map != NULL`, `map->count > 0`, `addr >= map->pages_vm_start`, and `pgnr < map->count` (`0x3d: cmp %rdx,%rsi; jae 52`) before indexing `map->pages[pgnr]`.
- **`xen-evtchn.ko`** (`SHA-256: bc0888c3...`, 24 functions) & **`events_base.o`** (`SHA-256: 38fbe0b5...`): **`0` dynamic indirect calls** across `evtchn_ioctl`, `evtchn_bind_to_user`, `evtchn_read`, `evtchn_write`, `evtchn_open`, `evtchn_release`, `lateeoi_list_add`, `lateeoi_list_del`, `delayed_free_irq`, `irq_from_evtchn`, and `evtchn_make_refcounted` (`--assert-zero-indirect-calls` PASS).
- **`xen-privcmd.ko`** (`SHA-256: f1e270f8...`, 58 functions): **`0` dynamic indirect calls** (`--assert-zero-indirect-calls` PASS).
- **`xen-pciback.ko`** (`SHA-256: b64f9b48...`, 228 functions): **`0` dynamic indirect calls** in `xen_pcibk_disconnect` (`0x4970`: sets `_PDEVF_disconnecting` via `lock orb $0x8,0x70(%rbx)`, calls `disable_irq`, calls `flush_work`, then calls `unbind_from_irqhandler` and stores `-1` into `pdev->evtchn_irq`), `xen_pcibk_do_op` (`0x47f0`), and `xen_pcibk_handle_event` (`0x4860`).
- **`xen-scsiback.ko`** (`SHA-256: fafc730c...`, 92 functions): **`0` dynamic indirect calls** across the entire module (`--assert-zero-indirect-calls` PASS), and `xen-scsiback` is never loaded in Qubes OS 4.3.2.

---

## 3. Executable C + Python Verification Suite Results

Files in `tests/`:
- `tests/test_pc_11331_qrexec_and_xendevs.c` — 12-subtest C harness (`#include "../../common/pc_guard.h"`, `-O2 -g -Wall -Wextra -Werror`, ASan+UBSan and native `ucontext_t` `REG_RIP` modes, pre-fix vs `-DFIX_APPLIED` post-fix) poisoning adjacent and freed buffers with `&pc_canary_observer`.
- `tests/run_test.py` — standalone portable runner executing static ELF proofs, `selftest_pc_guard.c` positive/negative calibration, CFG verification on compiled harness functions, and all 4 execution matrices (cleaning up `/tmp/pc_lane08_*` automatically).

### Matrix Summary (from `results.log`)

| Build & Mode | Compiler Flags | Subtests | Non-Zero Exits / Faults Caught | `canary_hits` | `PC_CONTROLLED` | Result |
|---|---|---:|---:|---:|---:|---|
| **`selftest_pc_guard`** | `-O2 -g -Wall -Wextra -Werror` | 6 | Positive calibration hits (`PC_CONTROLLED=1` on callback, canonical wild-IP, non-canonical `#GP(0)`) & negative (`PC_CONTROLLED=0` on NULL data & `ud2`) | 1 (expected) | 3/3 pos, 0/3 neg | **PASS** |
| **`PRE_FIX` + ASan/UBSan** | `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined` | 12 | **12 / 12** (`global-buffer-overflow`, `SIGSEGV` at `0x8`, 5x `heap-buffer-overflow`, 3x `heap-use-after-free`, invalid-free `SIGSEGV`, `assert` `SIGABRT`) | **0** | **0** | **PRE-FIX FAIL REPRODUCED (0 PC CONTROL)** |
| **`POST_FIX` + ASan/UBSan** | `-O2 -g -Wall -Wextra -Werror -fsanitize=address,undefined -DFIX_APPLIED` | 12 | **0 / 12** (`0` ASan/UBSan/LSan errors) | **0** | **0** | **POST-FIX PASS** |
| **`PRE_FIX` + Native `pc_guard`** | `-O2 -g -Wall -Wextra -Werror` | 12 | 4 (`11331a` NULL `sig=11 addr=0x8 pc_in_rx_text=1`, `16-LOW` `sscanf` `EOF` `exit=34`, `11327b` `munmap_chunk` `sig=6 pc_in_rx_text=1`, `libxl-qmp-01` `assert` `sig=6 pc_in_rx_text=1`) | **0** | **0** | **PC INVARIANCE VERIFIED (`PC_CONTROLLED=0`)** |
| **`POST_FIX` + Native `pc_guard`** | `-O2 -g -Wall -Wextra -Werror -DFIX_APPLIED` | 12 | **0 / 12** (all `exit=0`) | **0** | **0** | **POST-FIX PASS** |

### Reproducing

```bash
python3 reproducers/pc-control-proofs/lane-08-11331-dom0-xen-devs-qrexec/tests/run_test.py
```
