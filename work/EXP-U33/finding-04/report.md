# U33-F04: `xenvif` residual RX fragment leaks (`rsp->status == 0`, unterminated batch) and `1 << extra->type` shift UB

Beyond Tu Dinh's 26-patch v2 reliability series on `win-pv-devel` (`2026-12/msg00046`–`msg00072`), `xenvif` still leaks `PacketCache` buffers on zero-length RX responses (`rsp->status == 0`) or mid-packet `rsp_prod` truncation (`!EOP` / `Extra`), and computes `Info |= (1 << extra->type)` with an unchecked `uint8_t` shift exponent.

- **Affected versions:** Qubes Windows Tools 4.3.0-1 (`xenvif` pin `94853a036fb3`) and upstream `xenvif` `master` (`c042e3b5beb1`), verified residual against Tu Dinh v2 `02/26` (`msg00050.txt`, checks `status < 0` only) and `23/26` (`msg00069.txt`, guards `Packet != NULL` only inside `if (EOP && !Extra)`).
- **Attacker & boundary:** Compromised NetVM (`sys-net` / `sys-firewall`) -> Windows guest kernel (`xenvif.sys`).
- **Threat-model classification:** `bug:low` (guest memory leak / DoS and undefined shift; on x86-64 `1 << 33` wraps to `1 << XEN_NETIF_EXTRA_TYPE_GSO`, which hits the GSO path already tracked in `EXP-U11` / v2 `08/26`; `tracker-only`).
- **Root cause:**
  1. `src/xenvif/receiver.c`: `rsp->status == 0` passes `status < 0`; downstream cleanup paths (`__ReceiverRingPullupPacket`, `ReceiverRingProcessLargePacket`, `ReceiverRingProcessStandardPacket`, `ReceiverRingProcessPacket`) check `Payload.Length != 0` instead of `Payload.Mdl != NULL` and leak 0-byte MDLs permanently.
  2. When `rsp_prod` ends with `!EOP` or `Extra == TRUE`, `ReceiverRingPoll` exits with local `Packet != NULL`, leaking the chained packet in release builds.
  3. `Info |= (1 << extra->type)` shifts a signed 32-bit `1` by an attacker-controlled `uint8_t` (`0..255`).
- **Evidence tier:** Source verification against upstream `c042e3b5beb1` and `win-pv-devel` v2 `msg00050`/`msg00069`, standalone C ASan/LSan/UBSan model (`h3_xenvif_rx_tx_ctrl.c`: `4128B` LSan leaks + `shift exponent 33` UBSan failure pre-fix -> `leaked=0`, `EXIT=0` post-fix), and clean EWDK release compilation (`xenvif.sys` with `ReadUCharNoFence(&extra->u.hash.type)`).
- **Fix:** Treat `rsp->status <= 0` as error, test `Payload.Mdl != NULL` on chaining/free paths, return any unterminated `Packet` at end of batch, and set `Info` bits inside validated `extra_type` switch cases using single `ReadNoFence` loads (`patches/rfc-xenvif/0001-xenvif-Free-zero-length-and-unterminated-RX-fragment.patch`, authored by `anthropic/claude-fable-5-2`).
