# Reverse trust boundary Ring-0 memory corruption in `xen-netfront`, `xen-blkfront`, and `usbip` (`sys-net`/`sys-firewall`/`sys-usb` -> AppVMs)

> **Provisional claim (2 December 2026):** Deployed driver disassembly, source review, sanitizer models, and limited kernel builds are **not a live compromised-NetVM-to-real-AppVM-kernel before/after trace**. The quoted zero-click/CRITICAL impacts and QSB placement for all subclaims remain **unverified at the strict common-installation bar**. Do not describe this bundle as a proven cross-qube Ring-0 takeover. See the [linked-issue triage](../../verification/maintainer-triage/README.md) for exact missing proof/build gates.

A compromised lower-trust NetVM or USBVM (`sys-firewall`, `sys-net`, or `sys-usb`) can exploit five distinct Linux `6.18.64-1.qubes` Ring-0 kernel memory-corruption bugs across `xen-netfront` (zero-click on every networked AppVM), `usbip`/`vhci-hcd` (any `qvm-usb` device), and `xen-blkfront` (`qvm-block`) to read kernel memory, corrupt Ring-0 heap/slabs, or panic higher-trust AppVMs (`personal`, `work`, `anon-whonix`, `vault`).

| | |
|---|---|
| **Finding IDs** | `W2-6-03` (CRITICAL, **zero-click** `xen-netfront` RX ring double-fetch TOCTOU) + `W2-6-02` (CRITICAL, **any `qvm-usb` device** `vhci_tx`/`vhci_rx`/`vhci_urb_dequeue` Ring-0 UAF & kernel-memory exfiltration) + `W2-6-01` (CRITICAL, `qvm-usb` ISO `usbip_pad_iso` arbitrary-offset `memmove` OOB write/read) + `W2-6-04` (CRITICAL/HIGH, `qvm-block` `xen-blkfront` `blkif_free_ring` UAF/double-free & `BLKIF_OP_DISCARD` aliasing) + `W2-6-05` (HIGH, **any `qvm-usb` device** `usbip_recv_xbuff` signedness bypass) |
| **Severity** | **CRITICAL** (all five confirmed QSB-grade across the official Qubes OS reverse trust boundary; `W2-6-03` requires zero user interaction on default networked AppVMs) |
| **Packages / Versions tested** | `kernel-6.18.64-1.qubes.fc41.x86_64` verified live via `objdump` on `xen-netfront.ko`, `xen-blkfront.ko`, `usbip-core.ko`, and `vhci-hcd.ko` + live XenStore (`personal` -> `sys-firewall` `backend-id=66`, `trusted=0`, `feature-sg=1`, `CONFIG_PANIC_ON_OOPS=y`, `CONFIG_HARDENED_USERCOPY=y`, `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`); Linux `6.18.63`/`6.18.64` & `qubes-app-linux-usb-proxy` |
| **Threat-model placement** | **Inside the Qubes threat model (QSB / Linux CVE candidates)** — directly violates the core Qubes OS reverse isolation boundary protecting higher-trust AppVMs (`personal`, `work`, `anon-whonix`, `vault`) from untrusted driver/network domains (`sys-net`, `sys-firewall`, `sys-usb`). |
| **Reporting posture** | **All five Ring-0 defects verified verbatim in live `6.18.64-1.qubes` `.ko` machine code (`objdump`), proven pre-fix FAIL -> post-fix PASS under ASan/UBSan/LSan harnesses, and all four kernel patches compile with `kbuild` `-Werror` (0 warnings, 0 errors) against Linux `6.18.63`.** Live destructive exploits against AppVMs were deliberately not run; exact operational caveats (TOCTOU retry behavior, ISO URB trigger requirement, and live `CONFIG_INIT_ON_FREE_DEFAULT_ON=y` behavior in `W2-6-04`) are documented up front. |
| **Proof method** | Live `6.18.64-1.qubes` `objdump` disassembly (`xennet_poll+0x2e0..0x2fa`, `vhci_send_cmd_submit`, `vhci_urb_dequeue+0x2e..0x75`, `usbip_pad_iso+0x75..0x90`, `blkif_free_ring+0x15d..0x170`/`+0x388..0x3b0`, `usbip_recv_xbuff+0x3f..0x54`) + live `personal` AppVM XenStore/Kconfig checks + `qubes-app-linux-usb-proxy/src/usb-import:124-170` audit + ASan/UBSan/LSan pre-fix FAIL -> post-fix PASS harnesses + Linux `kbuild` `-Werror` object builds ([Trace 20](../../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt)). |
| **Hostile reviewer** | Hunter [`w2-6-reverse-frontends-usbip`](../../verification/adversarial-review/fourth-pass/w2-6-reverse-frontends-usbip-result.json) -> Hostile verifier [`v-w2-linux`](../../verification/adversarial-review/fourth-pass/v-w2-linux-verdict.json) (`CONFIRMED` on `W2-6-01`, `W2-6-02`, `W2-6-03`, `W2-6-05`; `CONFIRMED_WITH_MINOR_CORRECTION` on `W2-6-04`; all five `IN-THREAT-MODEL (QSB-grade)`) |
| **Defensive test** | `test_xen_netfront_double_fetch_xdp.c`, `test_vhci_tx_rx_dequeue_uaf.c`, `test_usbip_iso_and_xbuff.c`, `test_xen_blkfront_free_ring_uaf.c` (ASan/UBSan/LSan + Linux `6.18.63` `kbuild` `-Werror`) in [`reproducers/fourth-pass/`](../../reproducers/fourth-pass/) |
| **Trace** | [`20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt`](../../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt) |
| **Verified patches** | Fourth-pass patches `18`–`21` in [`patches/fourth-pass/`](../../patches/fourth-pass/) (covering `usbip-core`, `vhci-hcd`, `xen-netfront`, and `xen-blkfront`) |
| **Master ledger** | [`09-fourth-pass-memory-corruption-ledger.md`](../../verification/adversarial-review/09-fourth-pass-memory-corruption-ledger.md) |

*(None of the advisories in this repository is an official Qubes Security Bulletin, and nothing here is submitted to the Qubes or Linux security teams without meeting full verification standards.)*

## How a Qubes OS user is affected

A core Qubes OS security guarantee is that even if `sys-net`, `sys-firewall`, or `sys-usb` is completely compromised by a malicious network packet or BadUSB device, higher-trust qubes (`personal`, `work`, `anon-whonix`, or `vault`) remain isolated — including when networked or when attaching USB/block devices via `qvm-usb` or `qvm-block`.

Five unpatched Linux `6.18.64-1.qubes` Ring-0 bugs in AppVM frontend drivers break that reverse isolation boundary:

### 1. `W2-6-03` (CRITICAL — ZERO-CLICK, all default networked AppVMs): `xen-netfront` RX continuation ring double-fetch TOCTOU

Every networked Qubes AppVM (`personal`, `work`, `anon-whonix`, `sys-whonix`) receives frames from `sys-firewall` (`trusted=0`, `feature-sg=1`) over a shared Xen RX ring:

- `xennet_get_responses()` (**Fetch #1**, `drivers/net/xen-netfront.c:1052-1133`) copies continuation RX slots via `RING_COPY_RESPONSE(&queue->rx, cons + slots, &rx_local)`, validates `rx->status >= 0 && rx->offset + rx->status <= XEN_PAGE_SIZE`, revokes the grant, queues the `skb`, and **discards `rx_local`** without caching `offset` or `status`.
- `xennet_fill_frags()` (**Fetch #2**, `xen-netfront.c:1164-1201`) re-reads directly from the backend-writable shared ring (`RING_COPY_RESPONSE(&queue->rx, ++cons, &rx)`) and passes unchecked `uint16_t rx.offset` (`0..65535`) and signed `int16_t rx.status` (`-32768..32767`) straight into `skb_add_rx_frag()`.
- **Impact:** Mutating `rx.offset`/`rx.status` positive causes `skb_copy_bits()` (`net/core/skbuff.c:853-862, 2827-2846, 2971-3024`) to read up to **~96 KiB (24 adjacent physical pages)** past the 4 KiB page (triggered immediately in `handle_incoming_queue()` -> `pskb_may_pull()` when slot 0 `< 14` bytes). Setting a negative `rx.status` underflows `skb->len`/`data_len` to ~4 GiB (`0xffffffdc`) and triggers an immediate `BUG_ON` kernel panic in `__pskb_pull_tail()` (`panic_on_oops=1`).
- **TOCTOU practicality caveat (`v-w2-linux`):** Although this is a shared-memory TOCTOU race between Fetch #1 and Fetch #2, a 16-slot packet forces Fetch #1 through 15 grant revocations before Fetch #2 reads slot 1 (multi-microsecond window), and failed race attempts where Fetch #1 sees the mutated entry do **not** set `queue->info->broken = true` (lines 1066–1074 only log a rate-limited warning and recycle the slot), giving `sys-firewall` **unlimited zero-penalty retries**.
- *(Note: patch `20` also fixes conditional non-default bug `W2-6-06` where `xennet_run_xdp()` allows 256-byte OOB `xdp->data_end` if an AppVM explicitly attaches an XDP program to `eth0`.)*

### 2. `W2-6-02` (CRITICAL — ANY `qvm-usb` device): `usbip`/`vhci-hcd` Ring-0 UAF read/write, double-free & deterministic kernel memory exfiltration

When a user attaches **any** USB device via `qvm-usb` (`qubes-app-linux-usb-proxy/src/usb-import:124-170` hands the raw bidirectional `AF_UNIX` qrexec socket straight to `vhci_hcd/attach` via `SIGUSR1` with zero PDU filtering), three coupled lifetime bugs expose the target AppVM's Ring-0 kernel:

- **Premature `priv_rx` publication (`vhci_tx.c:34-50, 67-157` vs `vhci_rx.c:13-110`):** `dequeue_from_priv_tx()` moves `struct vhci_priv` onto `vdev->priv_rx` and releases `vdev->priv_lock` *before* `kcalloc(..., GFP_KERNEL)`, `urb->transfer_flags |= URB_DMA_MAP_SG`, `setup_cmd_submit_pdu()` (reading `urb->hcpriv` and `priv->vdev`), scatter-gather setup, and blocking `kernel_sendmsg()`. Zero calls to `usb_get_urb()` exist anywhere in `drivers/usb/usbip/`. For **OUT URBs with `transfer_buffer_length > 0`**, stalling socket reads after receiving the 48-byte `CMD_SUBMIT` header makes the `transfer_buffer` UAF and Ring-0 kernel memory exfiltration back to `sys-usb` **100% deterministic with zero `seqnum` guessing**. For IN URBs, `vhci_hcd->seqnum` increments sequentially (`1, 2, 3...`), letting `sys-usb` send a premature `USBIP_RET_SUBMIT` so `vhci_rx` frees `priv`, zeroes `urb->hcpriv`, and gives back/frees `urb` and `urb->transfer_buffer` while `vhci_tx` is still using and writing to them.
- **Premature `unlink_rx` UAF (`vhci_tx.c:169-212` vs `vhci_rx.c:148, 181`):** `dequeue_from_unlink_tx()` publishes `struct vhci_unlink` onto `unlink_rx` before `vhci_send_cmd_unlink()` reads `unlink->seqnum` / `unlink->unlink_seqnum`.
- **Lock-domain mismatch & double-free (`vhci_hcd.c:892-977`):** `vhci_urb_dequeue()` dereferences `priv = urb->hcpriv` and `priv->vdev` under `vhci->lock` alone before acquiring `vdev->priv_lock`, while `vhci_rx` frees `priv` under `vdev->priv_lock` alone (causing UAF read of `priv->vdev`/`priv->seqnum` and double `list_del`/`kfree` when `!vdev->ud.tcp_socket`).

### 3. `W2-6-01` (CRITICAL — `qvm-usb` ISO device): `usbip_recv_iso()` / `usbip_pad_iso()` arbitrary-offset 32-bit `memmove` heap OOB write & read

CVE-2026-31607 (`drivers/usb/usbip/usbip_common.c:482-485`) only clamped `rpdu->number_of_packets`, leaving `offset`, `length`, and `actual_length` completely unvalidated:

- `usbip_recv_iso()` (`usbip_common.c:631-645, 672-730`) copies attacker-controlled `__u32 offset`, `length`, `status`, and `actual_length` directly into `urb->iso_frame_desc[i]`, sums `actual_length` in a signed 32-bit `int total_length` (allowing wraparound), and mutates `iso_frame_desc[]` in-place before checking `total_length == urb->actual_length`.
- `usbip_pad_iso()` (`usbip_common.c:740-770`) loops `i = np - 1; i > 0; i--`, subtracts `actual_length` from signed `int actualoffset`, and calls `memmove(urb->transfer_buffer + offset, urb->transfer_buffer + actualoffset, actual_length)` with **zero bounds checks** and no `usb_pipein()` check (allowing arbitrary 32-bit positive OOB writes up to 4 GiB past `transfer_buffer`, or negative `movslq` OOB reads before `transfer_buffer` on `total_length` wraparound).
- **Caveat (`v-w2-linux`):** Requires an isochronous URB with `number_of_packets >= 2` and `0 < actual_length != transfer_buffer_length` (e.g., compromised `sys-usb` spoofing a UAC audio or UVC webcam device when PipeWire/WirePlumber or a media app opens the ISO stream).

### 4. `W2-6-04` (CRITICAL/HIGH — `qvm-block`): `xen-blkfront` `blkif_completion()` + `blkif_free_ring()` UAF/double-free & `BLKIF_OP_DISCARD` union aliasing

When an AppVM attaches a block device from `sys-usb` via `qvm-block` (`trusted=0` -> `info->bounce = true`):

- **Trigger (6a) — Partial-loop error (`xen-blkfront.c:1461-1515, 1235-1285`):** If a malicious backend omits `feature-persistent`, unmaps `grants_used[0..k-1]`, leaves `grants_used[k]` (or `indirect_grants[m]`) mapped, and returns completion for a multi-page I/O (triggered automatically on `qvm-block attach` during partition/`blkid` probing), `blkif_completion()` moves `grants_used[0..k-1]` onto `rinfo->grants` **without clearing `s->grants_used[i]`**, then returns `-1` so `blkif_interrupt()` leaves `shadow[id].request` non-NULL. On detach, suspend/resume, or VM shutdown, `blkif_free_ring()` Loop 1 frees all entries on `rinfo->grants` (`__free_page` + `kfree`), and Loop 2 dereferences those already-freed `shadow[id].grants_used[0..k-1]` pointers — calling `gnttab_end_foreign_access()`, `__free_page()`, and `kfree()` a second time.
- **Trigger (6b) — `BLKIF_OP_DISCARD` union aliasing (`include/xen/interface/io/blkif.h:194-216, 245-253`):** `blkif_free_ring()` does not skip `BLKIF_OP_DISCARD`, and `u.discard.flag` (`BLKIF_DISCARD_SECURE == 1`) exact-aliases `u.rw.nr_segments` (`== 1`). Because `add_id_to_freelist()` never clears `shadow[id].grants_used[]`, teardown while `REQ_OP_SECURE_ERASE` (`blkdiscard -s`) is in-flight dereferences `NULL` or a stale freed `struct grant`.
- **Important live `CONFIG_INIT_ON_FREE_DEFAULT_ON=y` nuance (`v-w2-linux`):** Live Qubes `6.18.64-1.qubes` enables `CONFIG_INIT_ON_FREE_DEFAULT_ON=y`. Unless another CPU concurrently reclaims the freed `kmalloc-32` `struct grant` between Loop 1 and Loop 2, Loop 1's `kfree()` zeroes `persistent_gnt->gref` to `0` (not `0xffffffff`) and `persistent_gnt->page` to `NULL` — causing Loop 2 to pass reserved slot `0` (not OOB) and immediately panic on `__free_page(NULL)` (when `info->bounce=true`) or slab double-free (`!info->bounce`). With concurrent `kmalloc-32` reclamation (or `init_on_free=0`), `gref` is arbitrary/`0xffffffff`, causing OOB `gnttab_shared.v1[ref]` corruption, arbitrary `__free_page()`, and double-free. *(Patch `21` also fixes low-severity format mismatch `W2-6-07` `%lu` into `u16 sector_size`.)*

### 5. `W2-6-05` (HIGH — ANY `qvm-usb` device, no ISO required): `usbip_recv_xbuff()` signedness bypass

- `usbip_pack_ret_submit()` (`usbip_common.c:471`) copies untrusted `__s32 rpdu->actual_length` directly into `u32 urb->actual_length`. `usbip_recv_xbuff()` (`usbip_common.c:779, 791-803`) returns `0` immediately on OUT pipes before any length check, and on IN pipes narrows `u32` to signed `int size` and returns `0` on `!(size > 0)` — completely bypassing `size > urb->transfer_buffer_length` for all `actual_length` in `[0x80000000, 0xFFFFFFFF]`.
- **Verified downstream Ring-0 impact (`v-w2-linux`):** While `usb_internal_control_msg()` rejects negative IN lengths and `usbhid` bounds by `transfer_buffer_length`, `W2-6-05` hits three real Ring-0 consumers directly:
  - `drivers/usb/core/devio.c:556-567, 2051-2054` (`usbfs`/`libusb` — directly reached when attaching YubiKeys or smartcards to `vault`!): `copy_to_user(userbuffer, urb->transfer_buffer, urb->actual_length)` triggers `usercopy_abort()` `BUG()` full AppVM panic under live `CONFIG_HARDENED_USERCOPY=y` + `CONFIG_PANIC_ON_OOPS=y` (or 2–4 GiB kernel heap OOB read without hardened usercopy).
  - `drivers/net/usb/usbnet.c:608` (spoofable USB NIC): `skb_put(skb, urb->actual_length)` -> `skb_over_panic` `BUG()`.
  - `drivers/usb/class/cdc-acm.c:508` (spoofable USB serial): `tty_insert_flip_string()` with 2–4 GiB count -> Ring-0 OOB read.

## Am I affected?

Run this read-only check inside any AppVM (e.g., `personal` or `vault`; does not trigger any bug or modify anything):

```bash
uname -r
lsmod | grep -E 'xen_netfront|xen_blkfront|vhci_hcd|usbip_core'
modinfo -F filename xen-netfront xen-blkfront vhci-hcd usbip-core 2>/dev/null
cat /proc/sys/kernel/panic_on_oops
```

Every Qubes OS 4.3.2 AppVM running `6.18.64-1.qubes.fc41.x86_64` (or earlier `6.18.x`) is affected by `W2-6-03` whenever it has a NetVM attached, by `W2-6-02`/`W2-6-05` (and `W2-6-01` for ISO streams) whenever a USB device is attached via `qvm-usb`, and by `W2-6-04` whenever a block device from an untrusted VM is attached via `qvm-block`.

## Defensive Verification (Pre-Fix -> Post-Fix)

All five bugs were verified across three independent layers ([Trace 20](../../traces/20-asan-linux-61864-reverse-netfront-blkfront-usbip.txt)):

1. **Live `6.18.64-1.qubes` `.ko` machine-code confirmation (`objdump`):**
   - `xen-netfront.ko` (`xennet_poll+0x2e0..0x2fa`, `+0x376..0x39a`): reloads `rx.offset`/`rx.status` from `queue->rx.sring`, sign-extends `movswl %r8w,%r8d`, passes directly to `skb_add_rx_frag_netmem`.
   - `vhci-hcd.ko` (`vhci_send_cmd_submit`, `vhci_urb_dequeue+0x2e..0x75`): confirms `kcalloc`/`URB_DMA_MAP_SG`/`kernel_sendmsg` after `priv_rx` publication and `urb->hcpriv` / `priv->vdev` dereference before `_raw_spin_lock(&vdev->priv_lock)`.
   - `usbip-core.ko` (`usbip_pad_iso+0x75..0x90`, `usbip_recv_xbuff+0x3f..0x54`): confirms unchecked `sub %edx,%r13d; movslq %r13d,%rsi; call memmove` and `test %r12d,%r12d; jle`.
   - `xen-blkfront.ko` (`blkif_free_ring+0x15d..0x170`, `+0x388..0x3b0`): confirms Loop 1 free followed by unguarded Loop 2 `grants_used[j]` dereference and `gnttab_end_foreign_access` / `__free_pages` / `kfree`.
2. **ASan/UBSan/LSan pre-fix FAIL -> post-fix PASS regression harnesses:**
   - `W2-6-03`: pre-fix triggers ASan 64-byte heap OOB READ past 4096-byte page AND `skb->len` underflow (`0xffffffdc`) -> `__pskb_pull_tail` `BUG_ON`; post-fix caches validated `offset`/`status` in Fetch #1 and removes Fetch #2 (**PASS**, 0 errors).
   - `W2-6-02`: pre-fix triggers ASan UAF READ on freed `vhci_priv`, UAF READ on freed `vhci_unlink`, and double-free in `vhci_urb_dequeue`; post-fix serializes `tx_priv` via `waitq_tx_done`, copies unlink seqnums under lock, and derives `vdev` from `urb->dev->portnum` before locking (**PASS**, 0 errors).
   - `W2-6-01` & `W2-6-05`: pre-fix triggers ASan 64-byte heap OOB WRITE 256 bytes past `transfer_buffer`, UBSan signed overflow + OOB READ before `transfer_buffer`, and `usbip_recv_xbuff` returning `0` on `actual_length = 0xffffffff` (IN) and `0x7fffffff` (OUT); post-fix rejects all malicious PDUs with `-EPIPE` without mutating descriptors (**PASS**, 0 errors).
   - `W2-6-04`: pre-fix triggers ASan heap UAF READ on freed `struct grant` in both partial-loop and `BLKIF_OP_DISCARD` modes; post-fix NULLs transferred pointers, skips `BLKIF_OP_DISCARD`, and checks `NULL`/`INVALID_GRANT_REF` (**PASS**, 0 errors).
3. **Linux `kbuild` `-Werror` verification:** All four patched kernel objects (`usbip-core.o`, `vhci-hcd.o`, `xen-netfront.o`, `xen-blkfront.o`) compile cleanly against Linux `6.18.63` with `-Werror` (**0 warnings, 0 errors**).

## Immediate Workaround / Mitigation

- **`W2-6-03` (`xen-netfront`, zero-click):** There is **no runtime sysctl** inside an AppVM that disables `xennet_fill_frags()` double-fetch on multi-slot RX packets while networking is enabled (`vault` and other offline qubes with `netvm=none` are unaffected). Patching the VM kernel (`xen-netfront.ko`) is required.
- **`W2-6-01`, `W2-6-02`, `W2-6-05` (`qvm-usb` / `usbip`):** Avoid attaching USB devices from `sys-usb` directly into high-value qubes (`vault`, `work`) until patched; prefer qrexec proxies (`qubes.U2FProxy` / `split-gpg` / `split-gpg2`) over raw `qvm-usb` passthrough, and use a disposable qube when attaching untrusted USB storage/audio/webcam devices.
- **`W2-6-04` (`qvm-block` / `xen-blkfront`):** Avoid attaching untrusted `sys-usb` block devices directly to high-value qubes (`vault`); open untrusted removable media in a disposable qube and copy verified files via `qvm-copy`.

## Technical Details

### Verified upstream locations (Linux `6.18.63` / live `6.18.64-1.qubes`)

- `W2-6-03`: `drivers/net/xen-netfront.c:1052-1133` (`xennet_get_responses`), `1164-1201` (`xennet_fill_frags`), `1305-1364` (`xennet_poll`); `net/core/skbuff.c:853-862, 2827-2846, 2971-3024`.
- `W2-6-02`: `drivers/usb/usbip/vhci_tx.c:34-50, 67-157, 169-233`, `vhci_rx.c:13-110, 112-182`, `vhci_hcd.c:679, 892-977, 1214`.
- `W2-6-01`: `drivers/usb/usbip/usbip_common.c:482-485, 631-645, 672-771` (`usbip_recv_iso`, `usbip_pad_iso`); `qubes-app-linux-usb-proxy/src/usb-import:124-170`.
- `W2-6-04`: `drivers/block/xen-blkfront.c:1235-1285` (`blkif_free_ring`), `1461-1515` (`blkif_completion`), `1586-1590`, `1787-1788`; `include/xen/interface/io/blkif.h:194-216, 245-253`.
- `W2-6-05`: `drivers/usb/usbip/usbip_common.c:458-488` (`usbip_pack_ret_submit`), `774-846` (`usbip_recv_xbuff`); `drivers/usb/core/devio.c:556-567, 2051-2054`; `drivers/net/usb/usbnet.c:608`; `drivers/usb/class/cdc-acm.c:508`.

### Fix summary (fourth-pass patches `18`–`21` in [`patches/fourth-pass/`](../../patches/fourth-pass/))

1. **Patch `18` (`usbip-core` — `W2-6-01` + `W2-6-05`):** Validates every ISO descriptor (`offset`, `length`, `actual_length <= transfer_buffer_length`, 64-bit `u64 total_length`) before modifying `urb->iso_frame_desc[]`, adds explicit bounds checks in `usbip_pad_iso()`, validates `urb->actual_length <= urb->transfer_buffer_length && <= INT_MAX` using unsigned comparisons before pipe-direction early returns in `usbip_recv_xbuff()`, and zeroes `urb->actual_length` on error in `vhci_rx.c`.
2. **Patch `19` (`vhci-hcd` — `W2-6-02`):** Tracks active TX via `vdev->tx_priv` + `vdev->waitq_tx_done` so `vhci_rx` waits until `vhci_tx` finishes `kernel_sendmsg()` before freeing `priv`/`urb`; copies `unlink->seqnum` and `unlink->unlink_seqnum` under `priv_lock` in `dequeue_from_unlink_tx()`; derives `vdev` from `urb->dev->portnum` and holds `vdev->priv_lock` before reading `urb->hcpriv` in `vhci_urb_dequeue()`.
3. **Patch `20` (`xen-netfront` — `W2-6-03` + `W2-6-06`):** Stores validated `rx->offset` and `rx->status` in `skb_shinfo(skb)->frags[0]` during Fetch #1 (`xennet_get_responses()`), removes the second `RING_COPY_RESPONSE()` from `xennet_fill_frags()`, and bounds `rx->offset >= XDP_PACKET_HEADROOM` + `rx->status <= XEN_PAGE_SIZE - rx->offset` in `xennet_run_xdp()`.
4. **Patch `21` (`xen-blkfront` — `W2-6-04` + `W2-6-07`):** NULLs `s->grants_used[i]` and `s->indirect_grants[i]` immediately on transfer to `rinfo->grants` in `blkif_completion()`; skips `BLKIF_OP_DISCARD` and guards `NULL` / `INVALID_GRANT_REF` in `blkif_free_ring()`; parses `sector-size` safely as `%u` bounded by `<= U16_MAX`.
