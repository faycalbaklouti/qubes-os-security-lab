# xen-netback: a TCP GSO type on a UDP packet makes netback read a stray header byte [bug:low]

A frontend can attach TCP segmentation metadata to a UDP packet. netback then computes the packet's segment count from a byte that isn't a TCP header field. The read stays inside the packet's own buffer and the UDP segmentation code later rejects the packet, so this is a validation gap with no effect outside the sending qube's own packet.

## Where it is

Identical in Linux 6.18.68 and 7.3.9 (`drivers/net/xen-netback/netback.c`):

- `xenvif_set_skb_gso()` sets `SKB_GSO_TCPV4` or `SKB_GSO_TCPV6` from the frontend's extra info without looking at the packet.
- `checksum_setup()` accepts TCP and UDP, so a UDP packet passes and its transport header points at the 8-byte UDP header.
- `xenvif_tx_submit()` then calls `skb_tcp_all_headers()`, which reads the TCP data-offset byte 12 bytes past the transport header. For short packets that byte lies in the unused tail of the head buffer of the skb. The result only feeds `gso_segs`.

The earlier report also flagged the branch that frees a GSO packet without a transport header without `xenvif_skb_zerocopy_prepare()`. That branch looks unreachable: for a GSO packet `checksum_setup()` always ends in `skb_checksum_setup()`, which sets the transport header through `skb_partial_csum_set()` or fails, and the failure path does call the prepare function.

## What a fix has to do

Check in `xenvif_set_skb_gso()` (or right after `checksum_setup()`) that a TCP GSO type is used only on TCP packets, and drop the packet otherwise, like other malformed frontend input. No patch was written for this note.

Written with AI assistance: Gemini 4 Neon found the gap by source review, and Claude Opus 5.5 re-read the code, checked which branches can run and wrote this note. Nothing was run.
