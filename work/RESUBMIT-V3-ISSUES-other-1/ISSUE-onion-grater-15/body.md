A compromised workstation with command access to the gateway's control port can learn which onion services other workstations on that gateway publish and which onion addresses they look up. Four opt-in profiles allow HS_DESC events: 40_bisq, 40_cwtch, 40_haveno and 40_onionshare. The default doesn't. Once the workstation subscribes to HS_DESC, onion-grater forwards events for every onion service and lookup on the gateway's Tor. This breaks isolation between workstations sharing a gateway such as sys-whonix on Qubes-Whonix. The other workstations' users see nothing. I showed this on Qubes-Whonix 18 (Qubes OS 4.3.2) with the template's own onion-grater 3:14.4-1 and 40_bisq. Workstation A received all 39 HS_DESC events caused by workstation B's new onion service and its two lookups.

### Steps to reproduce

1. On the gateway, enable a profile: `sudo onion-grater-add 40_bisq`
2. From workstation A, connect to the gateway's control port 9051 and send `SETEVENTS HS_DESC`. Keep the connection open.
3. From workstation B, connect to the same control port and send:

```
ADD_ONION NEW:ED25519-V3 Port=9999,10000
HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad
```

### Expected

A gets no events about B's onion service or lookup.

### Actual

A gets the upload events that carry the new onion address of B, and the `RECEIVED` event for the lookup of B.

A also gets `RECEIVED` when B visits an onion site over SOCKS.

### Cause

`event_cb()` passes an HS_DESC event to every client whose filter allows the event. It doesn't check whose service or lookup triggered it. For tor-browser-mode it already drops other clients' stream events this way.

https://github.com/Whonix/onion-grater/blob/347c8f0af8c7481c0ef534007ad7fddfabdb4491/usr/lib/onion-grater#L432-L454

### Fix and workaround

#16 passes a remote client only the HS_DESC events about its own onion services and its own lookups.

Until it's merged, don't enable these profiles on a shared gateway. Give the workstation that needs one its own gateway.

### Affected

onion-grater 3:14.4-1 in whonix-gateway-18 (template 4.3.0-202611100908), and master 347c8f0.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Qubes-Whonix 18 (Qubes OS 4.3.2) with the shipped onion-grater 3:14.4-1 and 40_bisq. Test clients sent the control-port commands above from two workstations on one gateway. I tested the same control commands, not Bisq 2, Haveno, Cwtch or OnionShare themselves. The gateway reached Tor relays through a SOCKS forward, so I didn't test a normal sys-net/sys-firewall uplink. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/e6bda3776427a7e9055fb846d404bca05c7996d2/proofs/Whonix__onion-grater__16/qubes-whonix/README.md).

```
## workstation B
B: ADD_ONION NEW:ED25519-V3 Port=9999,10000 -> 250-ServiceID=o6afpp7f7j4pnjjjrd2xpljl5pkbn3oahnebiivod7lq3difxncmtzyd
B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad -> 250 OK
## workstation A, subscribed to HS_DESC the whole time
A: 39 HS_DESC events received
   9.305s  650 HS_DESC UPLOAD o6afpp7f7j4pnjjjrd2xpljl5pkbn3oahnebiivod7lq3difxncmtzyd UNKNOWN ...
   9.560s  650 HS_DESC UPLOADED o6afpp7f7j4pnjjjrd2xpljl5pkbn3oahnebiivod7lq3difxncmtzyd UNKNOWN ...
```

A's `RECEIVED` line for duckduckgogg42... is in `run2/traces/shipped-bisq.txt` on the proof page. The SOCKS case is the row "B visits an onion over SOCKS that A never looked up" in the results table there.

</details>

Written with AI assistance: the AI found the bug, ran the tests on Qubes-Whonix 18 and wrote this text. No person re-ran the steps by hand.
