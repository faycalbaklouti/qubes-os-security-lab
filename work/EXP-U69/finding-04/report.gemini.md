# xen-netback reads past UDP headers on TCP-GSO packets and omits zerocopy setup on drop

A guest can attach TCP segmentation offload metadata to a UDP packet so that the network backend reads four bytes past the 8-byte UDP header and computes a wrapped segment count. On an adjacent error branch in the same block, dropping a packet without a transport header skips zerocopy setup, which would leak mapped foreign grants if reached.

This validation bug stays low priority and tracker-only. The out-of-bounds read remains inside the packet head or shared info, and `udp4_ufo_fragment()` rejects packets marked for TCP segmentation offload, so no crash or leak across objects was shown.

## Root cause

1. `xenvif_set_skb_gso()` (`drivers/net/xen-netback/netback.c:760-787`) sets the TCPv4 or TCPv6 GSO flag from guest-supplied extra info.
2. `checksum_setup()` at lines 789-809 calls `skb_checksum_setup_ip()` (`net/core/skbuff.c:5919-5946`), which accepts both TCP and UDP. For UDP, that helper pulls only the 8-byte UDP header and sets the transport header offset.
3. `xenvif_tx_submit()` (`netback.c:1252-1267`) assumes any GSO packet that passed checksum setup is TCP. It calls `skb_tcp_all_headers()`, reading the TCP data-offset byte at offset 12 past the transport header. For a 62-byte frame with a 40-byte IP header and an 8-byte UDP header, that read lands four bytes inside `struct skb_shared_info`. The following subtraction `skb->len - hdrlen` then wraps unsigned when `hdrlen` exceeds `skb->len`.
4. At `netback.c:1257-1259`, dropping a GSO packet whose transport header is unset calls `kfree_skb()` without calling `xenvif_skb_zerocopy_prepare()`, unlike the checksum error path right above at lines 1240-1241.

## Affected versions

- Linux `v6.18.68`, Linux `v7.3.9`, and `linux-next` (`3d13cb0c61f3`)

## Duplicate check

Absent from existing tracker advisories, submission records, and xenbits advisories through XSA-552.

Written with AI assistance: Gemini 4 Neon performed the static source audit of Linux 6.18.68 and 7.3.9 without running a live test.
