# PATCH-SPEC for EXP-U69-04 (for Claude patch writer)

Read `drivers/net/xen-netback/netback.c` (`xenvif_set_skb_gso`, `checksum_setup`, `xenvif_tx_submit`) and `net/core/skbuff.c` (`skb_checksum_setup_ip`).

## Required fix (in words)
- In `xenvif_tx_submit()` (`drivers/net/xen-netback/netback.c:1252-1267`), verify that a `SKB_GSO_TCPV4` packet actually has `skb->protocol == htons(ETH_P_IP)` and `ip_hdr(skb)->protocol == IPPROTO_TCP` (and similarly `ETH_P_IPV6` + TCP transport header for `SKB_GSO_TCPV6`), or ensure `pskb_may_pull(skb, skb_transport_offset(skb) + sizeof(struct tcphdr))` and `hdrlen <= skb->len` before computing `gso_segs`. Drop invalid packets cleanly.
- On every drop path in `xenvif_tx_submit()` after `xenvif_fill_frags()` and before line 1279 (including line 1258 and any new GSO-protocol drop path), ensure `if (skb_shinfo(skb)->destructor_arg) xenvif_skb_zerocopy_prepare(queue, skb);` is called before `kfree_skb(skb)` (for example via a shared `drop:` label or helper matching line 1240).
