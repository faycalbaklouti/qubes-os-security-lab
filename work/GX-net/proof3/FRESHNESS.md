# Upstream freshness and overlap check (12 Dec 2026)

Each tree was fetched at the branch head below; `drivers/net/xen-netfront.c` and
`drivers/net/xen-netback/netback.c` were taken from it, and `git apply --check` was run with both patches
(`logs/upstream-freshness-check.log`).

| Tree | Head | xen-netfront patch | xen-netback patch |
|---|---|---|---|
| torvalds/linux master | `368c8aaaef5e` | applies, second `RING_COPY_RESPONSE(&queue->rx, ++cons, &rx)` still in `xennet_fill_frags()` | applies, no producer check in `xenvif_ctrl_action()` |
| netdev/net main | `035e85510185` | applies | applies |
| netdev/net-next main | `82560a7ce5dd` | applies | applies |
| xen/tip linux-next | `1c440400250c` | applies | applies |

The tested base `c7e6e95444f8` has the same code in both functions.

Overlap:

- XSA-544 (`drivers/xen/events/events_base.c`) and XSA-546 (xen-netback multicast list, `netback.c` around line
  840, `interface.c`, `common.h`) are already in `c7e6e95444f8`. The netback patch touches `xenvif_ctrl_action()`
  and `xenvif_ctrl_irq_fn()` (around line 1700) and applies on top.
- Earlier RFCs from this audit: xen-netback 1/2 (xdp-headroom) and 2/2 (`hash.c`, `interface.c`), xen-blkfront,
  xen-blkback, gntalloc, x86/xen. None touches these two functions.
- netdev patchwork (`logs/patchwork-netdevbpf-2026-12-12.txt`, latest xen-netfront and xen-netback patches):
  no pending patch for either issue.
