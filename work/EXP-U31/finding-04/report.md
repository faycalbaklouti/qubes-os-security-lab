# EXP-U31-04: Compiled-In `xen-netfront` Availability and Memory-Leak Fixes Missing in R4.3 `Linux 6.6.44` (`CVE-2026-99057`, plus `XSA-522` and `XSA-465`)

## Summary

Exhaustive function-level audit of `drivers/net/xen-netfront.c` across `v6.6.44..v6.6.164` (`poc/01_netfront-diffs.txt`) and compiled `vmlinux` disassembly (`poc/binary-disasm-checks.log`) identified four security/CVE commits in `xen-netfront.c`:

1. **`CVE-2026-99057` (`5051df031144`, `v6.6.160`, upstream `93ccaf1c26e2`) — `xen/netfront: don't leak the skb when xennet_fill_frags() fails` (Reachable from net qube, DoS / stubdomain memory exhaustion)**:
   - In `v6.6.44` `xen-netfront.c`, `xennet_get_responses()` (line 1021) computes `max = MAX_SKB_FRAGS + (rx->status <= RX_COPY_THRESHOLD)` (`17 + 1 = 18` when slot 0 is `<= 256` bytes, or `17` when slot 0 is `> 256` bytes). When a compromised net qube sends an overflowing multi-slot RX response chain where `xennet_fill_frags()` hits `skb_shinfo(skb)->nr_frags >= MAX_SKB_FRAGS` (`-ENOENT`, lines 1177–1182), `xennet_poll()` (line 1348) jumps to `goto err;` **after** `skb` has already been dequeued from `tmpq`.
   - Every overflowing RX chain leaks the `struct sk_buff` plus all pages already attached to `skb_shinfo(skb)->frags[]`. Because a stubdomain has only `128–144 MiB` of RAM (`CONFIG_PANIC_ON_OOPS=y`), repeated overflowing chains from a compromised net qube can exhaust the stubdomain's memory and kill the paired HVM qube (per-HVM DoS).
   - Fixed in rebuilt `6.6.164` (`__skb_queue_head(&tmpq, skb)` before `goto err;`) and on `main` (`6.18.62`).
2. **`XSA-522` / `CVE-2026-98375` (`0542d213253e`, `v6.6.160`, upstream `089e58805c45`) — `xen/netfront: drop RX packets with a short Ethernet header` (Already reported in `EXP-U24-01`)**:
   - If the net qube's `xen-netback` places `< 14` bytes (`ETH_HLEN`) in the first RX ring slot with additional slots following, `skb_headlen(skb) < ETH_HLEN` while `skb->len >= ETH_HLEN`, triggering `BUG()` inside `__skb_pull()` in `eth_type_trans()` (stubdomain kernel panic -> per-HVM DoS; note that a normal `AF_PACKET` `send()` of 6 bytes inside a Linux net qube is rejected by `xenvif_start_xmit` / `AF_PACKET` with `EINVAL`, as recorded in `evidence/logs/netqube-4arm-u31.log`, so triggering requires kernel/ring control in the net qube). Machine-code fix (`mov $0xe, %edx` before `pskb_may_pull`) verified in `k66164` `vmlinux`.
3. **`XSA-465` / `CVE-2024-53240` (`fe9a8f5250ae`, `v6.6.67`, upstream `f9244fb55f37`) — `xen/netfront: fix crash when removing device` (Already reported in `EXP-U24-01`)**:
   - Null-pointer dereference in `xennet_destroy_queues()` if queues were not recreated before removal. Machine-code fix (`cmpq $0x0, 0x20(%rdi); je <ret>` at `0xffffffff81201778`) verified in `poc/binary-disasm-checks.log`.
4. **`CVE-2025-37820` (`cefd8a2e2de4`, `v6.6.89`) — `xen-netfront: handle NULL returned by xdp_convert_buff_to_frame()` (Unreachable in stubdomain)**:
   - `xennet_run_xdp()` is dead code in the stubdomain because `# CONFIG_BPF_SYSCALL is not set` prevents loading or attaching any XDP program (`queue->xdp_prog` is permanently `NULL`).

## Classification & Duplicate Check

- Overlaps `EXP-U24-01` (which documented `XSA-522` and `XSA-465`, and `EXP-U24-ver` noted `CVE-2026-99057` by count); per-HVM availability/DoS only under the Qubes OS threat model (`[bug:low]`, `tracker-only`, resolved completely by the tested `6.6.164` bump).
