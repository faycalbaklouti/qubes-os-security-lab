<!-- source: https://github.com/mirage/mirage-net-xen/issues/122 -->
# checksum considerations

From the outside perspective: a checksum will only prevent you from bit flips on the network (or bad network equipment - see [https://hannes.robur.coop/Posts/BadRecordMac](https://hannes.robur.coop/Posts/BadRecordMac)). An active attacker who's on the wire will be able to compute the right checksum if they manage to modify a packet.

So, if there's someone else (the network card?) already checking checksums (checksum offloading) -- great, we don't need to do this anymore. If on the send path the network card does checksumming, that's as well great since we don't need to do this anymore. If a VM says they'll do the checksumming, that's great.

In qubes-mirage-firewall, since we're doing NAT we need to re-compute the checksum (unless we can say "we already checked it" to our other VMs / the network card will compute it (checksum offloading).

In ancient times, xen didn't care about checksums (as far as I understand), that's why mirage-tcpip doesn't check IP checksum (but computes it for good behaviour).
