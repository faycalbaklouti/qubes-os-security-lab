A compromised workstation with command access to the gateway's control port can learn which onion services other workstations on that gateway publish and which onion addresses they look up. This needs an opt-in profile that allows HS_DESC events: 40_bisq, 40_cwtch, 40_haveno or 40_onionshare. The default profile doesn't allow them. Once the workstation subscribes to HS_DESC, onion-grater forwards events for every onion service and lookup on the gateway's Tor. This breaks isolation between workstations sharing a gateway such as sys-whonix on Qubes-Whonix. The other workstations' users see nothing.  Workstation A received all 39 HS_DESC events caused by workstation B's new onion service and its two lookups.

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

A gets upload events with B's new onion service address and the `RECEIVED` event for B's lookup.

A also gets the `RECEIVED` event when B merely visits an onion site over SOCKS.

### Cause

`event_cb()` passes an HS_DESC event to every client whose filter allows the event. It doesn't check whose service or lookup triggered it. For tor-browser-mode it already drops other clients' stream events this way.

https://github.com/Whonix/onion-grater/blob/347c8f0af8c7481c0ef534007ad7fddfabdb4491/usr/lib/onion-grater#L432-L454

### Fix and workaround

#16 passes a remote client only the HS_DESC events about its own onion services and its own lookups. The tests and the proof are in that PR.

Until it's merged, don't enable these profiles on a shared gateway. Give the workstation that needs one its own gateway.

### Affected

onion-grater 3:14.4-1 in whonix-gateway-18 (template 4.3.0-202611100908), and master 347c8f0.

[collapsed: Testing and verification]

Written with AI assistance: the AI found the bug, ran the tests on Qubes-Whonix 18 and wrote this text. No person re-ran the steps by hand.
