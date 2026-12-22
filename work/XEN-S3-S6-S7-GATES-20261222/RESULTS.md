# Live Verification Gates: S3, S6, S7 (`XEN-S3-S6-S7-GATES-20261222`)

Internal verification record for the three live verification gates (`S3`, `S6`, `S7`) from `R/XEN-DEVEL-PLAN-FIX2-SOL/REPORTS.md`. No upstream fix patches and no public prose were produced.

## Summary Verdict Table

| Gate | Finding | Verdict | Unmodified Targets Tested | Evidence Tier |
|---|---|---|---|---|
| `S3` | Guest console output: `vlapic_ipi()` `WARN()` (`vlapic.c:511` r44/r43; `:513` staging) and compat `XENMEM_exchange` `printk()` (`compat/memory.c:193` r44/r43; `:202` staging) | **VERIFIED** | `xen44 release` (Xen 4.22.0, `debug=n`), `xen43 release` (Xen 4.19.6, `debug=n`), KSM=0, `mem-merge=off` | Live nested Xen + unprivileged XTF guests (`hvm64` with emulated xAPIC for `S3(a)`; `hvm32pae` for `S3(b)`). `pv32pae` skips (`CONFIG_PV32=n`). |
| `S6` | Public RFC `msg00882`: `xenstored` `finalize_transaction()` (`transaction.c:406-410` r44; `:404-408` r43) resurrects dead-domain permissions with `XS_PERM_IGNORE=0` and post-death `generation` | **VERIFIED** (live `xenstored` bug; hypervisor domid reuse blocked on Qubes-patched Xen by patch 1011) | `xen44 release` (Xen 4.22.0), `xen43 release` (Xen 4.19.6), KSM=0, `mem-merge=off` | Live nested Xen + unmodified C `xenstored` + real PV64 XTF domains (`s6-domA`/`B`/`C`) + read-only `gdb` DB header inspection + live `xc_domain_create` check. |
| `S7` | Public RFC `msg00880`: `xenstored` transaction records of missing nodes (`transaction.c` `access_node()`) are not charged to `ACC_MEM` | **VERIFIED** (with single-tx `ACC_TRANSNODES=1024` enforcement clarified) | `xen44 release` (Xen 4.22.0), `xen43 release` (Xen 4.19.6), KSM=0, `mem-merge=off`, stock quotas | Live nested Xen + unmodified C `xenstored` + unprivileged PV64 XTF domain + `/proc/<pid>/status`, `xenstore-control quota`, and `xenstore-control memreport`. |

## Environment and Versions

- **Host:** `aws` (`xenlab`, Intel Xeon 6527P, Linux `6.8.0-155-generic`, `host_boot_id=843bd23c-1911-4b25-977e-80b053fa9928`, `/sys/kernel/mm/ksm/run=0`).
- **QEMU:** `QEMU emulator version 8.2.2 (Debian 1:8.2.2+ds-0ubuntu1.20)`, all test VMs launched with `-machine q35,accel=kvm,mem-merge=off` and `-m 8192 -mem-prealloc`.
- **Unmodified `xen44 release` image:**
  - `xen_version`: `4.22.0` (`build_id=1732212c769a56f201d9028c8c9b09debda9d5bd`, Qubes `main` `9b0525df4bcc`, `debug=n`).
  - `image_sha512`: `78fc8a0fd36dd1abaf5d5319fa665cb21c7ac60141dcaaa7d0ea496e3f26d6d667fa7968b35e0361836481f7e69e9388bdd389bd11ac7c4a7921d5bab0e159f3`.
  - dom0: Debian 13 (`6.12.122+deb13-amd64`), `/sys/kernel/mm/ksm/run=0`, C `/usr/sbin/xenstored` (not stripped).
  - `xen_caps`: `xen-3.0-x86_64 hvm-3.0-x86_32 hvm-3.0-x86_32p hvm-3.0-x86_64` (`CONFIG_PV32=n`).
- **Unmodified `xen43 release` image:**
  - `xen_version`: `4.19.6` (`build_id=0197736936f768bd466f80b4a49c0c845a8c27c2`, Qubes `release4.3` rel 9 `60777e871b5a`, `debug=n`).
  - `image_sha512`: `6cc2b0cfaabb7ea9cc74bddde5440e81f9f60d24d671984ce773722687f448a477429def91ddf524d2cd0f7807da4fc6f18e4d322248d2cd8e06e29305c907bd`.
  - dom0: Debian 13 (`6.12.122+deb13-amd64`), `/sys/kernel/mm/ksm/run=0`, C `/usr/sbin/xenstored`.
- **KSM state:** Host `ksm/run=0`, dom0 `ksm/run=0`, QEMU `mem-merge=off` across all runs.

---

## Gate S3: `vlapic_ipi()` `WARN()` and compat `XENMEM_exchange` `printk()`

**Verdict:** `VERIFIED` (both `S3(a)` and `S3(b)` reproduced from unprivileged guests on unmodified `xen44 release` 4.22.0 and `xen43 release` 4.19.6, including under Xen's production `NDEBUG` release console thresholds `loglvl=info/info guest_loglvl=none/warning`).

### Normal-Use Controls

- `test-hvm64-example`: `SUCCESS` on `xen44` and `xen43` (0 `Xen WARN`).
- `test-hvm32pae-example`: `SUCCESS` on `xen44` and `xen43` (0 `XENMEM_exchange` lines).
- `test-pv32pae-example` and `test-pv32pae-s3-compat-xchg`: `SKIP` (`rc=3`) on both `xen44` and `xen43` because Qubes Xen disables `CONFIG_PV32` (`xen_caps` has no `xen-3.0-x86_32p`).
- Inside `test-hvm64-s3-vlapic-warn`: 5 normal 32-bit `apic_mmio_write(APIC_ICR, 0x0500)` calls (destination APIC ID `0xfe`, matching no vCPU) emitted 0 WARNs.
- Inside `test-hvm32pae-s3-compat-xchg`: 5 matching-order `(0, 0)` 0-extent `XENMEM_exchange` hypercalls returned `0` (`ctrl_ok=5/5`) and emitted 0 `xl dmesg` lines.
- Stock Intel VMX negative control (`S3S6S7-x44rel`, `dom0_boot_id=fe5e133b-e3ec-43ba-bd4b-e710aebbd935`, `APIC MMIO access virtualisation` enabled -> `p2m_mmio_direct`): `test-hvm64-s3-vlapic-warn` ran 12 `rep stosw` iterations with `SUCCESS` and **0** `Xen WARN` lines (`logs/S3-vlapic-xen44-intel-apicv.log`), confirming `hvmemul_rep_stos()` declines to batch direct APIC-access mappings on Intel CPUs exposing APIC-access virtualization.

### S3(a) `vlapic_ipi()` `WARN()` (emulated xAPIC, `p2m_mmio_dm`)

- **Command:** `bash scripts/run_s3_noapicv.sh xen44 22481` and `bash scripts/run_s3_noapicv.sh xen43 22482` (QEMU `-cpu host,+invtsc,-vmx-apicv-xapic,-vmx-apicv-register,-vmx-apicv-vid,-vmx-apicv-x2apic`, running `scripts/s3-vlapic-warn/main.c` with 12 bounded 2-element 16-bit `rep stosw` iterations to xAPIC `APIC_ICR` `0xfee00300` with `APIC_DM_INIT=0x0500`, `APIC_ICR2=0xfe000000`).
- **QEMU VMX note:** Masking `-vmx-apicv-xapic` alone while leaving `-vmx-apicv-register` / `-vmx-apicv-vid` exposed caused `test-hvm64-example` to `CRASH` under nested VMX; masking all four APICv VMX flags booted HVM cleanly (`test-hvm64-example SUCCESS`) with `APIC MMIO access virtualisation` absent from the complete L1 VMX feature list (`CONFIRMED_NO_APIC_MMIO_ACCESS_VIRT`).
- **Observed results (`logs/S3-vlapic-compat-xen44-noapicv.log`, `logs/S3-vlapic-compat-xen43-noapicv.log`):**

| Target | `dom0_boot_id` | Log levels (`xenhypfs`) | Iterations | `Xen WARN` delta (`hypervisor.log`) | Lines added (`hypervisor.log`) | Bytes added (`hypervisor.log`) | Lines/call | Guest result |
|---|---|---|---|---|---|---|---|---|
| `xen44 release` (4.22.0) | `d7e67773-1d7e-4458-855f-d4a964da5e7a` | `all/all`, `all/all` | 12 | `12` (`xl dmesg` wrapped to 5) | `+850` | `+88,079` | `~70.8` | `SUCCESS` |
| `xen44 release` (4.22.0) | `d7e67773-1d7e-4458-855f-d4a964da5e7a` | `info/info`, `none/warning` (NDEBUG release defaults) | 12 | `12` (unthrottled past burst=10) | `+842` | `+87,986` | `~70.2` | `SUCCESS` |
| `xen44 release` (4.22.0) | `d7e67773-1d7e-4458-855f-d4a964da5e7a` | `warning/info`, `none/warning` (INFO rate-limited) | 12 | `1` (truncated at burst=10 printks) | `+10` | n/a | rate-limited | `SUCCESS` |
| `xen43 release` (4.19.6) | `546deb77-7c75-4bd6-a5b3-20df7e226abb` | `all/all`, `all/all` | 12 | `12` (`xl dmesg` wrapped to 5) | `+874` | `+90,569` | `~72.8` | `SUCCESS` |
| `xen43 release` (4.19.6) | `546deb77-7c75-4bd6-a5b3-20df7e226abb` | `info/info`, `none/warning` (NDEBUG release defaults) | 12 | `12` (unthrottled past burst=10) | `+853` | `+89,167` | `~71.1` | `SUCCESS` |
| `xen43 release` (4.19.6) | `546deb77-7c75-4bd6-a5b3-20df7e226abb` | `warning/info`, `none/warning` (INFO rate-limited) | 12 | `1` (truncated at burst=10 printks) | `+10` | n/a | rate-limited | `SUCCESS` |

- **Decisive verbatim lines (`xen44 release`):**
  ```text
  (XEN) [   13.598630] Xen WARN at /usr/src/xen-4.22.0/xen/arch/x86/hvm/vlapic.c:511
  (XEN) [   13.600138] ----[ Xen-4.22.0  x86_64  debug=n  Not tainted ]----
  (XEN) [   13.602026] RIP:    e008:[<ffff82d0402ca85a>] vlapic_ipi+0x1ba/0x27d
  (XEN) [   13.603421] RFLAGS: 0000000000010206   CONTEXT: hypervisor (d3v0)
  (XEN) [   13.655645]    [<ffff82d0402ca85a>] R vlapic_ipi+0x1ba/0x27d
  (XEN) [   13.656879]    [<ffff82d0402cb007>] S vlapic_reg_write+0x3a7/0x459
  (XEN) [   13.658209]    [<ffff82d0402cb3e3>] S vlapic.c#vlapic_mmio_write+0x63/0xd1
  (XEN) [   13.664014]    [<ffff82d0402b3d50>] S emulate.c#hvmemul_rep_stos+0x250/0x3b4
  ```
- **Decisive verbatim lines (`xen43 release`):**
  ```text
  (XEN) [   14.009144] Xen WARN at /usr/src/xen-4.19.6/xen/arch/x86/hvm/vlapic.c:511
  (XEN) [   14.013410] ----[ Xen-4.19.6  x86_64  debug=n  Not tainted ]----
  (XEN) [   14.015875] RIP:    e008:[<ffff82d0402c6f1a>] vlapic_ipi+0x1da/0x2d0
  (XEN) [   14.017195] RFLAGS: 0000000000010206   CONTEXT: hypervisor (d3v0)
  ```
- **Caveats:** Emulated xAPIC was verified via nested Intel with QEMU masking APICv controls rather than bare-metal AMD (`amd1bm`). Multi-vCPU cross-domain stall latency was not tested.

### S3(b) compat `XENMEM_exchange` `printk()` (unprivileged 32-bit HVM guest)

- **Command:** `./xtf-runner --results-mode=logfile test-hvm32pae-s3-compat-xchg` (`scripts/s3-compat-xchg/main.c`: 5 control `(0,0)` calls + 15 bounded `(0,10)` 0-extent calls with `domid=DOMID_SELF`).
- **Observed results (`logs/S3-compat-xen44-rel.log`, `logs/S3-vlapic-compat-xen44-noapicv.log`, `logs/S3-vlapic-compat-xen43-noapicv.log`):**
  - Proves **unprivileged guest reachability** (not dom0-only) on Qubes-configured Xen via 32-bit HVM (`hvm32pae`, since `CONFIG_PV32=n` skips `pv32pae`).
  - `xen44 release` (`S3S6S7-x44rel`, `dom0_boot_id=fe5e133b-e3ec-43ba-bd4b-e710aebbd935`):
    - `loglvl=all/all guest_loglvl=all/all`: `ctrl_ok=5/5 e2big=15/15`, `xl dmesg` delta=`+15`, `hypervisor.log` delta=`+15` (**1.00 line/call**).
    - `loglvl=info/info guest_loglvl=none/warning` (production `NDEBUG` release defaults): `ctrl_ok=5/5 e2big=15/15`, `xl dmesg` delta=`+15`, `hypervisor.log` delta=`+15` (**1.00 line/call, NOT rate-limited past `printk_ratelimit_burst=10`**).
    - `loglvl=warning/info guest_loglvl=none/warning`: `xl dmesg` delta=`+10` (rate-limited at burst 10).
  - `xen43 release` (`dom0_boot_id=546deb77-7c75-4bd6-a5b3-20df7e226abb`, `loglvl=info/info guest_loglvl=none/warning`): `ctrl_ok=5/5 e2big=15/15`, `hypervisor.log` delta=`+15` (**1.00 line/call, unthrottled**).
- **Decisive verbatim lines:**
  ```text
  [2026-12-22 18:50:37] Environment: HVM 32bit (PAE 3 levels)
  [2026-12-22 18:50:37] s3-compat-xchg: ctrl_ok=5/5 e2big=15/15
  [2026-12-22 18:50:37] Test result: SUCCESS
  after: xl_dmesg=30 (delta=15) hypervisor_log=30 (delta=15)
  (XEN) [  319.215153] Cannot translate compatibility mode XENMEM_exchange extents (0,10)
  ```

---

## Gate S6: `xenstored` stale permissions resurrected across transaction commit (`msg00882`)

**Verdict:** `VERIFIED` for the live `xenstored` `finalize_transaction()` bug on unmodified `xen44 release` (4.22.0) and `xen43 release` (4.19.6); hypervisor-level `domid` reuse by Domain C is **blocked on Qubes-patched Xen** by Qubes patch 1011 (`domid.c`/`domctl.c`), as verified live below.

### Commands and Test Design

- Built unprivileged PV64 XTF guest `scripts/s6-xs-peer/main.c` (`has_xenstore = true`) supporting real XenStore `XS_READ`, `XS_TRANSACTION_START`, `XS_WRITE` (in-transaction), and `XS_TRANSACTION_END`.
- Executed `scripts/s6_run.sh` on unmodified `xen44 release` (`S3S6S7-x44rel`, `dom0_boot_id=fe5e133b-e3ec-43ba-bd4b-e710aebbd935`) and unmodified `xen43 release` (`S3S6S7-x43rel`, `dom0_boot_id=8425bf8e-471d-4e82-b3c4-dfcb9fc28f54`).
- Read-only `gdb` inspection of live `xenstored`'s `nodes` hashtable (`struct node_hdr`: offset 0 `generation`, offset 8 `num_perms`, offset 16 `xs_permissions[]`, `XS_PERM_IGNORE = 0x10`) and global `generation` at each step.
- Explicit domid creation test `scripts/s6_domid_check.c` calling `xc_domain_create(xch, &dead_domid, &cfg)` on unmodified `xen44 release` (skipped on `xen43` to avoid triggering known Qubes `release4.3` patch 1011 `domctl_lock` leak `#226`).

### Observed Results (`logs/S6-xen44-rel.log`, `logs/S6-xen43-rel.log`)

#### Unmodified `xen44 release` (`Xen 4.22.0`, `s6-domA=15`, `s6-domB=16`, `s6-domC=17`)

| Step | `global_generation` | Control node `s6ctrl` (no tx) | Transaction node `s6node` | Observed outcome |
|---|---|---|---|---|
| 1. Before `domB=16` destroyed | `6576` | `(n15,r16)`, `gen=6559`, `perm[1]: id=16 perms=0x1 (XS_PERM_IGNORE=0)` | `(n15,r16)`, `gen=6564`, `perm[1]: id=16 perms=0x1 (XS_PERM_IGNORE=0)` | `domB` reads both: `OK:ctrl-secret`, `OK:v1` |
| 2. `domA=15` opens `tx=1`, writes `s6node=v2` | - | unchanged | transaction shadow holds `r16` | `txstart: OK:1`, `txwrite: OK` |
| 3. `xl destroy s6-domB` (while `tx=1` open) | `6734` | **`(n15)`**, `gen=6559`, `num_perms=1` | **`(n15)`**, `gen=6564`, `num_perms=1` | `domain_tree_remove_sub()` strips `r16` from both live nodes without bumping `hdr.generation` |
| 4. `domA=15` commits `tx=1` (`txend T`) | `6739` | **`(n15)`**, `gen=6559`, `num_perms=1` (control stays clean) | **`(n15,r16)`**, **`gen=6737`** (`> 6734`), **`perm[1]: id=16 perms=0x1 (XS_PERM_IGNORE=0)`** | Commit succeeds (`OK`, no `EAGAIN`); `finalize_transaction()` (`transaction.c:406-410`) bypasses `domain_adjust_node_perms()`, **resurrecting `r16` with post-death generation and `XS_PERM_IGNORE=0`** |
| 4b. Direct non-tx `xenstore-write s6node v3` (`write_node_raw()`) | `6740` | unchanged | `gen=6740`, **`perm[1]: id=16 perms=0x11 (XS_PERM_IGNORE=1)`** | Contrasts `write_node_raw()` (calls `domain_adjust_node_perms()`) against `finalize_transaction()` (`db_write()` directly) |
| 5–6. Create `s6-domC` + explicit `xc_domain_create(16)` | - | `domC=17` gets `ERR:EACCES` | `domC=17` gets `ERR:EACCES` | `xl create` assigned monotonic `domid=17`; `xc_domain_create(explicit_domid=16)` returned `rc=-1 errno=17 (File exists)` |

#### Unmodified `xen43 release` (`Xen 4.19.6`, `s6-domA=1`, `s6-domB=2`, `s6-domC=3`)

- `r43`'s `domain_tree_remove_sub()` lacks commit `cdbcfd5d0552` (non-owner cleanup), so after `xl destroy s6-domB` (`global_generation=702`) both `s6ctrl` (`gen=527`) and `s6node` (`gen=532`) keep `r2` (protected against domid reuse only by XSA-322's `chk_domain_generation()`).
- When `s6-domA` commits `tx=1` (`OK`), `finalize_transaction()` (`transaction.c:404-408`) overwrites `s6node` with **`hdr.generation=705`** (`> 702`, post-death) and **`perm[1]: id=2 perms=0x1 (XS_PERM_IGNORE=0)`**, defeating XSA-322's generation check on `r43` as well. Direct non-tx `xenstore-write` flips `perm[1]` to `0x11 (XS_PERM_IGNORE=1)`.

### Honest Evidence Tier and Domid-Reuse Assessment

- **What was proven live:** On unmodified `xen44 release` and `xen43 release` with real `xenstored` and real PV64 XTF domains, `finalize_transaction()` commits stale dead-domain permissions straight to the live database via `db_write()` with `XS_PERM_IGNORE=0` and a freshly incremented post-death `hdr.generation` (and on `xen44`, actively resurrects `r<domB>` after `domain_tree_remove_sub()` removed it).
- **What Qubes blocks vs upstream Xen:** On unmodified Qubes-patched `xen44` (`r44/xen/common/domid.c:35-37, 60-66`) and `xen43` (`r43/xen/common/domctl.c:660-668`), Qubes patch 1011 explicitly refuses non-zero explicit domids (`xc_domain_create(16) -> -1 EEXIST`) and refuses domid wraparound at `DOMID_FIRST_RESERVED` (`domctl: out of available domid values, reboot the system`). Therefore, live `XS_READ` by a new Domain C reusing `domB`'s domid cannot occur on Qubes-patched Xen without removing patch 1011; it applies to **upstream Xen** (where `domid_alloc()` accepts explicit domid hints and wraps around `[1..DOMID_FIRST_RESERVED-1]`, creating Domain C with `d->generation <= post_commit_generation`).

---

## Gate S7: `xenstored` missing-node transaction records not charged to `ACC_MEM` (`msg00880`)

**Verdict:** `VERIFIED` live on unmodified `xen44 release` (4.22.0) and `xen43 release` (4.19.6), `KSM=0`, stock quotas (`nodes=1000`, `memory=2621440` (2.5 MiB hard / 2.0 MiB soft), `transactions=10`, `transaction-nodes=1024`, `path-max=2048`, `node-size=2048`).

### Commands and Test Design

- Built unprivileged PV64 XTF guest `scripts/s7-xs-quota/main.c` (`has_xenstore = true`) and ran `scripts/s7_run.sh` on unmodified `xen44 release` (`S3S6S7-x44rel`, `dom0_boot_id=fe5e133b-e3ec-43ba-bd4b-e710aebbd935`, `s7-dom=19`) and unmodified `xen43 release` (`S3S6S7-x43rel`, `dom0_boot_id=0b3589a8-e260-4f37-a6c9-d36a2190474a`, `s7-dom=1`).
- Captured `/proc/<xenstored_pid>/status` (`VmSize`, `VmRSS`, `RssAnon`, `VmData`), `xenstore-control memreport` (exact live `talloc` bytes), `xenstore-control quota <domid>`, and `journalctl -u xenstored` BEFORE, DURING, and AFTER each phase.

### Observed Results (`logs/S7-xen44-rel.log`, `logs/S7-xen43-rel.log`)

#### Unmodified `xen44 release` (`Xen 4.22.0`, `xenstored` pid 672, unprivileged PV64 `Domain 19`)

| Phase | Guest operation | Guest outcome | `xenstored` `VmRSS` | `xenstored` `VmData` | Live `talloc` (`memreport`) | `quota 19` `memory` (limit `2,621,440`) |
|---|---|---|---|---|---|---|
| Baseline before | idle | - | `3,364 kB` | `1,616 kB` | `165,634 B` | `740 B` |
| **A1 Control (existing)** | 1 tx reading 1,030 dom0-owned existing nodes (`/s7ctrl/n0000..1029`) | `ok=1023/1030`, `first_err=ENOSPC at=1023` | `3,364 kB` | `1,616 kB` | `370,768 B` (`struct transaction`: `102,380 B`) | **`69,603 B`** (`+68,863 B` charged; drops to `1,006 B` on abort) |
| **A2 Control (writes)** | 1 tx writing new nodes `data/w0000..1029` | `ok=330/1030`, `first_err=ENOSPC at=330` (`ACC_NODESZ=2048` on `data` children) | `3,364 kB` | `1,616 kB` | `235,808 B` (`struct transaction`: `32,642 B`) | **`27,217 B`** (`+26,211 B` charged; drops to `1,006 B` on abort) |
| **B Single tx missing** | 1 tx reading 2,000 distinct 1,900-byte missing paths | `enoent=1022/2000`, `first_other=ENOSPC at=1022` (`ACC_TRANSNODES=1024` enforced!) | `3,364 -> 4,264 kB` (`+900 kB`) | `1,616 -> 2,540 kB` (`+924 kB`) | `62,953 -> 2,095,109 B` (`+2,032,156 B`, `struct transaction`: `2,031,919 B`) | `1,006 -> 1,210 B` (**`+204 B` only**; missing-node records **uncharged**) |
| **C Multi-tx missing (5×1000)** | 5 open txs × 1,000 distinct 1,900-byte missing paths = **5,000 records** (within `ACC_TRANS=10`) | `total_enoent=5000`, `other_err=0` | **`3,380 -> 12,720 kB` (`+9,340 kB` = `+9.12 MiB`)** | **`1,632 -> 11,004 kB` (`+9,372 kB` = `+9.15 MiB`)** | **`62,953 -> 10,004,811 B` (`+9,941,858 B` = `+9.48 MiB`, 3.79× hard quota)** | **`1,006 -> 1,784 B`** (**`+778 B`**, `0.068%` of 2.5 MiB hard quota; **9,941,080 B unaccounted**) |
| After abort 5 txs | `XS_TRANSACTION_END("F")` × 5 | `ABORTED:5` | `10,724 kB` (glibc arena) | `8,976 kB` | **`62,953 B`** (all 5 tx trees freed) | `1,006 B` |
| After domain destroy | guest `quit` | exited cleanly | `3,380 kB` | `1,632 kB` | `54,168 B` | domain gone |

#### Unmodified `xen43 release` (`Xen 4.19.6`, `xenstored` pid 678, unprivileged PV64 `Domain 1`)

- **A1 Control (existing):** `ok=1024/1030`, `first_err=ENOSPC at=1024`, `quota 1 memory` jumped `727 -> 68,629 B` (`+67,902 B` charged).
- **A2 Control (writes):** `ok=330/1030`, `first_err=ENOSPC at=330`, `quota 1 memory` jumped `989 -> 26,538 B` (`+25,549 B` charged).
- **B Single tx missing:** `enoent=1023/2000`, `first_other=ENOSPC at=1023`, `talloc` jumped `63,154 -> 2,095,248 B` (`+2,032,094 B`), `quota 1 memory` moved only `989 -> 1,191 B` (`+202 B`).
- **C Multi-tx missing (5×1000 = 5,000 records):** `total_enoent=5000 other_err=0`, `VmRSS` jumped **`3,540 -> 12,888 kB` (`+9,348 kB` = `+9.13 MiB`)**, `RssAnon` **`1,660 -> 11,008 kB`**, `VmData` **`1,628 -> 11,000 kB`**, `talloc` jumped **`63,154 -> 9,994,992 B` (`+9,931,838 B` = `+9.47 MiB`, `3.79x` the 2.5 MiB hard quota; 5 × `1,986,181 B`)**, while `quota 1 memory` moved only **`989 -> 1,757 B` (`+768 B`, `0.067%` of hard quota)** with **0** soft/hard quota warnings in `journalctl -u xenstored`!

### Key Technical Clarification on S7

- `tools/xenstored/transaction.c:251` (`domain_max_chk(conn, ACC_TRANSNODES, trans->nodes + 1)`) **does** enforce the 1,024 per-transaction node limit on missing-node reads inside a single transaction (`ENOSPC` after 1,022–1,023 missing paths).
- The actual quota bypass (`msg00880`) is against **`ACC_MEM`** (`2.5 MiB` hard / `2.0 MiB` soft): missing-node `accessed_node` + `trans_name` allocations bypass `write_node_raw()` / `domain_memory_add()`, so holding 5 bounded concurrent transactions (out of `ACC_TRANS=10`) with 1,000 × 1,900-byte missing paths each pins **~9.5 MiB** of real `xenstored` talloc heap (`~9.1 MiB` RSS delta, `3.79×` the hard `ACC_MEM` limit) while charging `0 bytes` for the missing-node records; scaling to all 10 allowed transactions reaches ~19–20 MiB uncharged per unprivileged guest.

---

## Cleanup Verification

All `xenlab` VMs and overlays started by this lane (`S3S6S7-x44rel`, `S3S6S7-x43rel`, `S3S6S7-xen44-noapicv`, `S3S6S7-xen43-noapicv`) were stopped and deleted:
- `xenlab list --running`: `running 0/8; MemAvailable 100 GB; 767 GB free disk; ksm/run 0`
- `pgrep -af S3S6S7`: no processes running
- `vm-tmp/` removed; no `disk.qcow2` overlays left under `/srv/qubes-lab/xenlab/run/S3S6S7*`.
