# `xen-netback` multi-queue race: live NetVM panic before fix; two additional model-only candidates

> **10 December 2026 upstream Linux mainline update (`XSA-546` & `XSA-547`):** Linus Torvalds' mainline tree (`torvalds/linux.git` `master` `07aa4b02beee`, 9 December 2026) now fixes the live-reproduced multi-queue multicast list race (`11328a`) as **XSA-546** in commit `eefd1a52182c` (`xen-netback: serialise multicast filter list updates across queues`, `Cc: stable`) and the control-ring hash-cache `BUG_ON` (`11328c`) as **XSA-547** in commit `d369d8cad458` (`xen-netback: reset the hash configuration when the control ring goes away`, `Cc: stable`), while the `xdp-headroom` bound (`11328b`) remains unpatched upstream ([full mainline cross-check](../../verification/verified-patches/linux-upstream-mainline-2026-12-10.md)). Neither XSA commit is yet in `v6.18.66`/`v6.18.67` (`qubes-linux-kernel` `stable-6.18`), on 10 December 2026 (following PR [`qubes-linux-kernel#1427`](https://github.com/QubesOS/qubes-linux-kernel/pull/1427)) `@marmarek` **applied XSA-546 directly** to `qubes-linux-kernel` `main` (`ecc055857f`, `7.3.7-2`) and `stable-6.18` (`57f9b7d155`, `6.18.66-2`), while DoS-only XSA-547 (`Cc: stable`) follows normal Linux `stable` updates (mitigate until updated to `>= 6.18.66-2` with `xen_netback.max_queues=1`). This page makes no claim about who reported XSA-546 or XSA-547.

> **Evidence correction (2 December 2026) & live post-fix update (3 December 2026):** The [verbatim pre-fix lab log](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt) **does** show a guest-triggered `M4-01` NetVM kernel panic. For the old withdrawn Patch 16, the only stored “postfix” log was a *single monitor baseline line*; it did **not** show 10,000 rounds, an injector completion, or a live negative regression, so that earlier **“10,000 clean post-fix rounds” statement is withdrawn** and Patch 16 remains **WITHDRAWN — DO NOT APPLY**. **3 December 2026 live post-fix verification:** Split replacement patches `11328a`–`11328c` were compiled into `xen-netback.ko` and tested live on the same `m401-test` → `m502-test` pair, surviving `2 x 10,000` two-queue rounds cleanly (`finished rc=0`, unmodified `m401_monitor count=0`, `3/3` ICMP OK in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)). `M4-03`/`M4-04` remain supported by source/ASan harnesses here, not live crash traces. The historical CRITICAL filename is retained so public links do not break; demonstrated impact is a NetVM availability loss, **not** RCE or a dom0 escape.

A purpose-built guest module triggered a **real pre-fix NetVM `list_del` kernel panic** (`M4-01`) on Qubes OS 4.3.2 Linux `6.18.64-1.qubes` in an isolated `m401-test` → `m502-test` pair ([Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)), and a rebuilt `xen-netback.ko` with split fixes `11328a`–`11328c` later survived `2 x 10,000` live two-queue rounds cleanly ([Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)). Source/ASan checks describe two *other candidate* failures (`M4-03` and `M4-04`), but no live guest-triggered effect or live post-fix NetVM result for either is published here.

| | |
|---|---|
| **Finding IDs** | `M4-01` (CRITICAL — lockless multi-queue `xenvif_mcast_{add,del}` double-free / UAF / cap bypass) + `M4-03` (HIGH — `xdp-headroom == 4096` Ring-0 infinite loop & permanent `xenwatch` deadlock) + `M4-04` (HIGH — multi-queue reconnect without `ctrl-ring-ref` -> `BUG_ON(vif->hash.cache.count)` full kernel panic) |
| **Severity** | **CRITICAL** (`M4-01` CRITICAL in `sys-firewall` / `sys-net` Ring 0; `M4-03` & `M4-04` HIGH in `sys-firewall` / `sys-net` Ring 0; **bare-metal `dom0` is unaffected** because default `dom0` hosts no guest VIFs) |
| **Packages / Versions tested** | Unpatched `kernel-6.18.64-1.qubes.fc41.x86_64`: live `m401-test` → `m502-test` panic for `M4-01` ([Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)); source/disassembly for `M4-03`/`04`. Split replacement patches (`11328a..c`) compiled into `xen-netback.ko` with `-Werror` and verified live across `2 x 10,000` rounds in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt). |
| **Threat-model placement** | **Inside the Qubes threat model (QSB / Linux CVE candidates)** — crosses the unprivileged AppVM/DispVM -> NetVM (`sys-firewall` / `sys-net` / `sys-whonix`) Ring-0 kernel isolation boundary on every default 2-vCPU Qubes OS 4.3.2 installation. |
| **Reporting posture** | `M4-01` has a **live pre-fix NetVM panic** ([Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)) and a standalone ASan/TSan model ([Trace 19](../../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt)); post-fix `xen-netback.ko` (`11328a..c`) survived `2 x 10,000` live two-queue rounds with `m401_monitor` `count=0` and `3/3` ICMP in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt). `M4-03`/`04` are verified via real-source ASan/UBSan harnesses (`11328b`/`11328c`), not live triggers. No Ring-0 code execution, controlled memory reclamation, or `dom0` escape was demonstrated. |
| **Proof method** | Live `6.18.64-1.qubes` `xen-netback.ko` `objdump` disassembly (`xenvif_tx_build_gops`, `read_xenbus_frontend_xdp`, `xenvif_disconnect_ctrl`, `xenvif_deinit_hash`, `xenvif_init_hash`) + live `sys-firewall`/`sys-net` parameter inspection (`max_queues=2`, `provides_xdp_headroom=Y`, `feature-ctrl-ring=1`, `panic_on_oops=1`) + live `6.18.64-1.qubes` `M4-01` **pre-fix panic** ([Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)) + live 3-Dec **post-fix `2 x 10,000`-round pass** on `11328a`–`11328c` `xen-netback.ko` ([Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)) + standalone ASan/UBSan/TSan models ([Trace 19](../../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt)). |
| **Hostile reviewer** | Hunter [`w1-m4-kernel-backends`](../../verification/adversarial-review/fourth-pass/w1-m4-kernel-backends-result.json) -> Hostile verifier [`v-w1-m4-kernel`](../../verification/adversarial-review/fourth-pass/v-w1-m4-kernel-verdict.json) (`CONFIRMED_WITH_CORRECTIONS` for `M4-01`, `CONFIRMED_WITH_NUANCE` for `M4-03`, `CONFIRMED_WITH_CORRECTION` for `M4-04`; all three `01-in-qubes-threat-model-qsb`) |
| **Defensive test** | `test_m4_01_netback_mcast_race.c`, `test_m4_03_netback_xdp_headroom.c`, `test_m4_04_netback_hash_cache_bugon.c` (ASan/UBSan/TSan/LSan) in [`reproducers/fourth-pass/`](../../reproducers/fourth-pass/) + live `6.18.64-1.qubes` `M4-01` pre-fix panic ([Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)) & post-fix `11328a`–`11328c` `2 x 10,000`-round pass ([Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)) |
| **Traces** | [25: genuine pre-fix NetVM panic](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt) ([source and safety notes](../../reproducers/fourth-pass/linux-xen-backends/m401-live/README.md)); [19: standalone model](../../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt); **[27: new 3-Dec live post-fix 10,000-round `m401-test` -> `m502-test` verification](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)** (`queue 0 sent=10000`, `queue 1 sent=10000`, `finished rc=0`, unmodified `m401_monitor` `count=0`, `3/3` ICMP OK). |
| **Verified split Linux 6.18.65 `xen-netback` patches** | [`11328a-linux-xen-netback-mcast-locking.patch`](../../patches/verified/linux-kernel/11328a-linux-xen-netback-mcast-locking.patch), [`11328b-linux-xen-netback-xdp-headroom-bounds.patch`](../../patches/verified/linux-kernel/11328b-linux-xen-netback-xdp-headroom-bounds.patch), & [`11328c-linux-xen-netback-hash-safety.patch`](../../patches/verified/linux-kernel/11328c-linux-xen-netback-hash-safety.patch) (Kbuild `xen-netback.ko` `-Werror` + real-source ASan/UBSan `PRE FAIL -> POST PASS` + hostile review PASS: [index & logs](../../patches/verified/linux-kernel/README.md)). Replaces [WITHDRAWN patch 16 — do not apply](../../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch) ([archived original](../../patches/fourth-pass/withdrawn/16-UNSAFE-linux-xen-netback-mcast-xdp-hash-fixes.patch)). |
| **Master ledger** | [`09-fourth-pass-memory-corruption-ledger.md`](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) |

*(None of the advisories in this repository is an official Qubes Security Bulletin, and nothing here is submitted to the Qubes or Linux security teams without meeting full verification standards. Note: `M4-02` (`xen-pciback` teardown) and `M4-05` (`xen-scsiback`, unused in default Qubes) were separated into Folder 02 following hostile review in `v-w1-m4-kernel`.)*

## How a Qubes OS user is affected

Every networked Qubes OS 4.3.2 qube connects to its upstream NetVM (`sys-firewall`, `sys-net`, or `sys-whonix`) through a virtual network interface served by `xen-netback.ko` in that NetVM's Linux `6.18.64-1.qubes` kernel. By default, `sys-firewall` and `sys-net` run with **2 vCPUs** (`multi-queue-max-queues=2`), advertise `feature-xdp-headroom=1` and `feature-ctrl-ring=1`, and enforce `CONFIG_PANIC_ON_OOPS=y` (`panic_on_oops=1`).

Any single compromised networked qube can abuse three separate `xen-netback` defects against its NetVM's Ring-0 kernel *(note: on bare-metal default Qubes OS 4.3.2, `dom0` hosts no guest VIFs and is **not** affected)*:

1. **`M4-01` (CRITICAL) — Lockless multi-queue `xenvif_mcast_{add,del}` -> `kmalloc-64` double-free, UAF write, cap bypass (`63 -> 65`), live-proven **pre-fix** kernel panic ([Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt)), and live **post-fix** `2 x 10,000`-round pass on `11328a`–`11328c` ([Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)):**
   - `xenvif_mcast_add()` and `xenvif_mcast_del()` (`drivers/net/xen-netback/netback.c:842-881`) mutate the shared per-VIF list `vif->fe_mcast_addr` and counter `vif->fe_mcast_count` with **zero locking**, relying on an obsolete single-queue comment claiming NAPI poll serializes callers. Multi-queue `xen-netback` registers an independent `struct napi_struct` per queue (`interface.c:726`), and `xenvif_tx_build_gops()` (`netback.c:974-996`) dispatches `XEN_NETIF_EXTRA_TYPE_MCAST_{ADD,DEL}` unconditionally — even when `request-multicast-control=0`! *(Missed by CVE-2026-100081 / XSA-527 commit `34f0f63`.)*
   - **Verified 2-vCPU Qubes IRQ affinity bypass (`v-w1-m4-kernel`):** Without `irqbalance`, default split event channels bind `q0-tx=CPU0, q0-rx=CPU1, q1-tx=CPU0, q1-rx=CPU1`, which happens to serialize default Linux `xen-netfront` TX NAPIs on CPU 0. **However**, `connect_data_rings()` (`xenbus.c:903-916`) allows any unprivileged guest to request a **single combined `event-channel` per queue** in its own guest-writable XenStore frontend directory (`/local/domain/<domid>/device/vif/0/queue-{0,1}`, permissions `n<domid>,r<backend>`). With 1 IRQ per queue, `select_target_cpu()` (`events_base.c:1824-1845`) deterministically pins `queue-0` to CPU 0 and `queue-1` to CPU 1, achieving true concurrent cross-CPU `xenvif_poll` execution on default 2-vCPU `sys-firewall` and `sys-net`.
   - **Exact memory-corruption & hardening behavior:**
     - **Double-free & UAF (`kmalloc-64`, `sizeof(struct xenvif_mcast_addr) == 40`):** Concurrent `MCAST_DEL` on the same node can both pass `__list_del_entry_valid_or_report()` before either writes `LIST_POISON2`, queueing duplicate `kvfree_call_rcu()` into distinct per-CPU RCU bulk-free caches (`krcp`); concurrent adjacent `MCAST_DEL(A) + MCAST_DEL(B)` pass `DEBUG_LIST` cleanly while leaving `head->next == B` (freed) and `head->prev == A` (freed) -> genuine `kmalloc-64` UAF read/write. Any race timing caught by `CONFIG_DEBUG_LIST=y` triggers an instant Ring-0 `BUG()` kernel panic under `CONFIG_PANIC_ON_OOPS=y` (demonstrated live below).
     - **Corrected `fe_mcast_count` cap bypass (`v-w1-m4-kernel`):** Underflowing `0 -> 0xFFFFFFFF` wraps back to `0` on the next `MCAST_ADD` (so it does *not* bypass the cap permanently). The real permanent bypass of `vif->fe_mcast_count == XEN_NETBK_MCAST_MAX` (`64`) occurs via **two concurrent `MCAST_ADD` calls at `fe_mcast_count == 63`**: both evaluate `63 == 64` as false and increment `63 -> 64 -> 65`, permanently overshooting `64` and enabling unbounded `kmalloc-64` allocations (up to ~4.29 billion entries).
2. **`M4-03` (HIGH) — `xdp-headroom = 4096` unbreakable Ring-0 infinite loop & permanent `xenwatch` deadlock:**
   - `read_xenbus_frontend_xdp()` (`xenbus.c:398-414`) reads the guest-writable `xdp-headroom` XenStore key (on connect or live via `XenbusStateReconfiguring`) and clamps it only to `XEN_NETIF_MAX_XDP_HEADROOM` (`0x7FFF = 32767`), not `< XEN_PAGE_SIZE` (`4096`).
   - When the guest sets **`xdp-headroom = 4096`**, `xenvif_rx_data_slot()` initializes `offset = 4096`, `xenvif_rx_next_chunk()` evaluates `min_t(size_t, frag_len, XEN_PAGE_SIZE - offset) == 0`, and `xenvif_rx_skb()` loops forever (`pkt.remaining_len` never decreases) inside `vifX.Y-qN-guest-rx`, issuing `gnttab_batch_copy()` hypercalls every 64 iterations and never checking `kthread_should_stop()`. When the guest disconnects or `qvm-kill` runs, `xenvif_disconnect_queue()` (`interface.c:673-676`) calls `kthread_stop_put(queue->task)` from `xenwatch` while holding `xenwatch_mutex`, permanently deadlocking all XenBus operations in `sys-firewall` or `sys-net`. *(Additionally, `xdp-headroom == 4095` causes `xenvif_update_needed_slots()` to severely underestimate required RX ring slots.)*
   - **Important nuance verified by `v-m4-kernel`:** Values **`4097..32767` do NOT cause memory corruption or an infinite loop** — C unsigned wraparound is clamped to `frag_len` and safely rejected by Xen `GNTTABOP_copy` with `GNTST_bad_copy_arg` (harmless packet drop only). Only `xdp-headroom == 4096` triggers the infinite loop and `xenwatch` deadlock.
3. **`M4-04` (HIGH) — Multi-queue (`>= 2`) reconnect without `ctrl-ring-ref` -> deterministic `BUG_ON(vif->hash.cache.count)` full NetVM kernel panic:**
   - `xenvif_disconnect_ctrl()` (`interface.c:817-830`) calls `xenvif_deinit_hash(vif)` only when `vif->ctrl_irq != 0`, and `xenvif_deinit_hash()` (`hash.c:464-467`) never resets `vif->hash.alg`, `vif->hash.flags`, or `vif->hash.size`. Because `online=1` keeps `struct xenvif` alive across guest reconnects, a guest can: (1) connect with `ctrl-ring-ref` and enable Toeplitz IPv4 hashing, (2) disconnect, delete `ctrl-ring-ref`, and reconnect with **`multi-queue-num-queues >= 2`** (`ctrl_irq == 0`), (3) trigger one IPv4 packet so `xenvif_select_queue()` populates `vif->hash.cache.count >= 1`, (4) disconnect (`ctrl_irq == 0` skips `xenvif_deinit_hash()`), and (5) reconnect with `ctrl-ring-ref` -> `xenvif_init_hash()` immediately executes `BUG_ON(vif->hash.cache.count)` (`ud2`), causing an instant full kernel panic of `sys-firewall` or `sys-net` under `panic_on_oops=1` (and leaking `struct xenvif_hash_cache_entry` slab memory if removed while `ctrl_irq == 0`).
   - **Precision caveat verified by `v-m4-kernel`:** Because `net/core/dev.c:4702-4706` (`netdev_core_pick_tx`) skips `ndo_select_queue` when `dev->real_num_tx_queues == 1`, `M4-04` specifically requires `multi-queue-num-queues >= 2` on reconnect (1-vCPU NetVMs with `max_queues=1` are not affected). Default Qubes OS 4.3.2 `sys-firewall` and `sys-net` run with 2 vCPUs (`multi-queue-max-queues=2`).

## Am I affected?

Run this read-only check inside `sys-firewall` (or `sys-net`; does not trigger any bug or modify anything):

```bash
uname -r
nproc
cat /sys/module/xen_netback/parameters/max_queues \
    /sys/module/xen_netback/parameters/provides_xdp_headroom \
    /sys/module/xen_netback/parameters/hash_cache_size \
    /proc/sys/kernel/panic_on_oops
```

These settings match the **reported prerequisites** for the three code paths; they do not show that all three are live exploitable. The only published live trigger is the `M4-01` pre-fix NetVM panic in a dedicated lab pair.

## Defensive Verification (Pre-Fix -> Post-Fix)

### 1. Live Qubes OS 4.3.2 **pre-fix** `M4-01` panic (`6.18.64-1.qubes.fc41.x86_64`)

On an isolated two-VM lab pair (`m401-test` guest -> `m502-test` NetVM running stock `6.18.64-1.qubes.fc41.x86_64`), racing two combined-channel TX queues deterministically panicked the unpatched NetVM kernel (`M4-01` live evidence):

```text
[   64.745501] list_del corruption, ffff888011cad440->prev is LIST_POISON2 (dead000000000122)
[   64.749453] kernel BUG at lib/list_debug.c:59!
[   64.754917] RIP: 0010:__list_del_entry_valid_or_report+0x92/0xe0
[   64.766320]  xenvif_tx_build_gops.constprop.0+0x58b/0x8f0 [xen_netback]
[   64.766993]  xenvif_tx_action+0x67/0xf0 [xen_netback]
[   64.767605]  xenvif_poll+0x2b/0x80 [xen_netback]
[   64.980843] Kernel panic - not syncing: Fatal exception in interrupt
```

**Old Patch 16 post-fix result remains retracted; superseded by Trace 27 on split patches `11328a`–`11328c`:** The old 2-Dec `m4-01-postfix-clean.txt` log for withdrawn Patch 16 contained only `[  176.337496] m401_monitor: baseline dev=vif109.0 domid=109 count=0 tx_queues=2` — do **not** call Patch 16 a live-verified fix. On 3 December 2026, the split replacement patches `11328a`–`11328c` were compiled into `xen-netback.ko` and verified live on `m401-test` → `m502-test` with module checksum, completed guest injector (`queue 0 sent=10000`, `queue 1 sent=10000`, `finished rc=0`), unmodified `m401_monitor count=0`, and ordinary `3/3` ICMP networking in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt).

### 2. Live `6.18.64-1.qubes` `objdump` & ASan/UBSan/TSan harnesses (`Trace 19`)

- **`M4-01`:** Live `xen-netback.ko` `xenvif_tx_build_gops.constprop.0` (`0x3012..0x3101`) confirms zero locking; standalone harness fails pre-fix with ASan `heap-use-after-free in list_del_rcu / xenvif_mcast_del` -> passes post-fix under ASan/UBSan and TSan (0 races, 0 double-frees, exact count).
- **`M4-03`:** Live `xen-netback.ko` `read_xenbus_frontend_xdp.isra.0` (`0x48e4..0x48f4`) confirms `cmp $0x7fff, %ax; cmova %edx, %eax; mov %ax, 0x2a(%rbx)`; standalone harness catches the `xdp-headroom == 4096` infinite loop pre-fix -> passes cleanly post-fix under Clang ASan/UBSan/unsigned-integer-overflow.
- **`M4-04`:** Live `xen-netback.ko` confirms `xenvif_disconnect_ctrl` (`0x74da..0x7538`), `xenvif_deinit_hash` (`0x87a0..0x87b8`), and `ud2` (`BUG_ON`) at `xenvif_init_hash` `0x8781`; standalone harness hits `BUG_ON(vif->hash.cache.count == 1)` + 64-byte LSan leak pre-fix -> passes post-fix with 0 `BUG_ON` and 0 leaks.

The genuine pre-fix kernel log is in [Trace 25](../../traces/25-live-netback-m4-01-pre-fix-kernel-panic.txt), the live post-fix `11328a`–`11328c` `xen-netback.ko` verification (`2 x 10,000` rounds clean) is in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt), and the **separate user-space model** is in [Trace 19](../../traces/19-asan-linux-61864-xen-netback-pciback-scsiback.txt).

## Immediate Workaround / Mitigation

> **2026-12-02 SOURCE AUDIT CORRECTION:** Earlier versions of this section claimed `xen_netback.provides_xdp_headroom=0` disables guest `xdp-headroom` (`M4-03`). **That claim is FALSE and retracted:** in `drivers/net/xen-netback/xenbus.c`, `provides_xdp_headroom` only controls advertising `feature-xdp-headroom` (`xenbus.c:1075`), while `read_xenbus_frontend_xdp()` (`xenbus.c:398-414`, called unconditionally at lines `441` and `981`) ignores `provides_xdp_headroom` and still accepts `xdp-headroom = 4096`.

**Candidate load-time exposure reduction for `M4-01` and `M4-04` only (not `M4-03`, and not verified by a live post-mitigation run):** because `CONFIG_XEN_NETDEV_BACKEND=m` (`xen-netback.ko`), adding `xen_netback.max_queues=1 xen_netback.hash_cache_size=0` to NetVM kernel options (`sys-firewall`, `sys-net`, `sys-whonix`) from `dom0` gates `M4-01` (`xenbus.c:741`) and `M4-04` (`hash.c:90,101,125,455`) at module load after restarting the NetVM:

```bash
# In dom0 — inspect current kernelopts first:
qvm-prefs sys-firewall kernelopts
qvm-prefs sys-net kernelopts

# Append load-time xen_netback.max_queues=1 xen_netback.hash_cache_size=0 (preserving existing options):
# - max_queues=1 gates M4-01 (single TX/RX queue per VIF) and M4-04
# - M4-03 (xdp-headroom=4096) is NOT disabled by module parameters and requires a kernel patch
```

*Trade-off:* `xen_netback.max_queues=1` limits each guest VIF to a single TX/RX queue. **Patch 16 (`16-linux-xen-netback-mcast-xdp-hash-fixes.patch`) is WITHDRAWN — DO NOT APPLY**; use the split, Kbuild `-Werror` + live-tested replacements [`11328a`](../../patches/verified/linux-kernel/11328a-linux-xen-netback-mcast-locking.patch), [`11328b`](../../patches/verified/linux-kernel/11328b-linux-xen-netback-xdp-headroom-bounds.patch), and [`11328c`](../../patches/verified/linux-kernel/11328c-linux-xen-netback-hash-safety.patch) ([Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt)).

## Technical Details

### Verified upstream locations (Linux `6.18.63` / live `6.18.64-1.qubes`)

- **`M4-01`:** `drivers/net/xen-netback/netback.c:842-881` (`xenvif_mcast_add`, `xenvif_mcast_del`), `netback.c:974-996` (`xenvif_tx_build_gops`), `common.h:225-231, 285-286`, `interface.c:726` (per-queue `netif_napi_add`), `xenbus.c:903-916` (`connect_data_rings` combined event-channel selection).
- **`M4-03`:** `drivers/net/xen-netback/xenbus.c:398-414, 440-443` (`read_xenbus_frontend_xdp`), `rx.c:42-56, 355-435, 461-487` (`xenvif_rx_data_slot`, `xenvif_rx_next_chunk`, `xenvif_rx_skb`), `interface.c:673-676` (`xenvif_disconnect_queue` -> `kthread_stop_put` under `xenwatch_mutex`).
- **`M4-04`:** `drivers/net/xen-netback/interface.c:817-830` (`xenvif_disconnect_ctrl`), `hash.c:245-288, 453-467` (`xenvif_init_hash` `BUG_ON`, `xenvif_deinit_hash`), `xenbus.c:250-280, 451-452, 684-724`, `net/core/dev.c:4702-4706` (`netdev_core_pick_tx`).

### Fix status: split verified patches (`11328a`–`11328c`) replace withdrawn bundle 16

**DO NOT APPLY [old patch 16](../../patches/fourth-pass/16-linux-xen-netback-mcast-xdp-hash-fixes.patch)** (`SHA-256: 0bd498996605dcf22b55b26c764dee4d2c58161eb91c901e6ce24fdf39e3540a`, which deleted `common.h`, deadlocked readers, and mis-clamped headroom). Use the three standalone verified replacements in [`patches/verified/linux-kernel/`](../../patches/verified/linux-kernel/README.md) (`11328a` RCU/spinlock multicast synchronization verified live across `2 x 10,000` rounds in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt), `11328b` XDP headroom bounds, and `11328c` hash cache teardown).

The three split patches (`11328a`–`11328c`) implement those separate, compile-tested fixes for each subcase (`11328a` preserves the lockless RCU read path, balances writer and teardown locks on every return, and survived the real two-queue guest trigger in [Trace 27](../../traces/27-live-netback-m4-01-post-fix-10000-rounds.txt) with captured guest completion, backend health, and ordinary networking). See also [Advisory 39](../02-outside-threat-model-worth-fixing/39-MEDIUM-linux-618-usbip-host-uaf-pciback-netback-v4l2loopback-and-oot.md) for subsequent `xen-netback` control-ring and Toeplitz hash-mapping fixes (`S3b-01`/`S3b-02`).

## Program Counter (`PC` / `RIP`) control proof & verification

- **Cross-boundary `PC` / `RIP` verdict:** Class A1 / Class C (`0` indirect calls in `xen-netback.ko`, deterministic `CONFIG_LIST_HARDENED` `ud2` trap pre-fix, `PC_CONTROLLED = 0` pre & post)
- **What the proof shows:** In plain English: an untrusted guest could crash its network qube, not run code in it. Disassembly across three compiled `xen-netback.ko` binaries (`24`–`26` multicast, RX/XDP headroom, and Toeplitz hash functions) proves **`0` dynamic indirect calls and `0` dynamic indirect jumps**. DWARF and `kvfree_call_rcu` inspection ([Proof 17b](../../verification/pc-control-proofs/proofs/lane-17-obscure-m4b-m5-kernel-slub-callbacks.md) `M5`) confirm `kfree_rcu(mcast, rcu)` passes the compile-time byte offset `+0x10 < 4096` and **never** calls `rcu.func` as a function pointer, while `CONFIG_LIST_HARDENED=y` (`__list_del_entry_valid_or_report`) executes a deterministic `ud2` (`0f 0b`) trap in static `.text` *before* writing `next->prev` or `prev->next` (`PC_CONTROLLED = 0`). With `11328a`–`11328c` applied, `2,000` concurrent `pc_guard` rounds + XDP/Toeplitz bounds tests pass with `exit = 0, canary_hits = 0, PC_CONTROLLED = 0`.
- **Proof artifacts & recorded trace:** [`lane-03-11328-netback.md`](../../verification/pc-control-proofs/proofs/lane-03-11328-netback.md) (JSON verdict: [`lane-03-11328-netback.json`](../../verification/pc-control-proofs/verdicts/lane-03-11328-netback.json); obscure-mechanism matrix `M1`–`M12`: [`verification/pc-control-proofs/README.md`](../../verification/pc-control-proofs/README.md); verbatim run: [`Trace 46`](../../traces/46-pc-register-control-absence-and-boundary-proofs.txt)).
- **Reproduce from a clone of this repository:**
  ```bash
PYTHONDONTWRITEBYTECODE=1 python3 -B reproducers/pc-control-proofs/lane-03-11328-netback/tests/run_test.py
  ```

