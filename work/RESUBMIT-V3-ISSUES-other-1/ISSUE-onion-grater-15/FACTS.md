# Facts for Whonix/onion-grater#15 (checked 16 Dec 2026 on master 347c8f0)

This text replaces the body of our own open issue #15 (no comments). The repository has no issue template; follow the examples' plain style. Title stays: "Opt-in profiles let a workstation see other workstations' onion services [sec:mid]". The issue now covers only the HS_DESC problem. The other three items of the earlier body (regex anchoring, onion ownership and DisableNetwork under opt-in profiles, merger crash) are dropped from it: none was shown to have an effect on a real gateway, and the claim that a workstation can list other workstations' onions was wrong, since Tor answers `GETINFO onions/current` with the asking control connection's onions only and onion-grater opens one Tor connection per client. Don't mention the dropped items. Our PR #16 (open) carries the fix; the issue stays short and points to it.

- What the user sees: nothing. A workstation on the same gateway silently learns the onion address of every onion service the other workstations publish, and every onion address they look up.
- Security grounds: the attacker is a compromised Whonix-Workstation on a gateway that also serves other workstations. With an opt-in profile that allows HS_DESC events (40_bisq, 40_cwtch, 40_haveno, 40_onionshare; the default profile doesn't), it subscribes to HS_DESC, and onion-grater passes it the events for every onion service and lookup on the gateway's Tor. That crosses the separation between workstations that share a gateway (sys-whonix on Qubes-Whonix). Precondition: the gateway serves two or more workstations and one of those profiles is enabled with onion-grater-add; opt-in, not the default. Shown on Qubes-Whonix 18 (Qubes OS 4.3.2) with the template's own onion-grater 3:14.4-1 and 40_bisq: workstation A received all 39 HS_DESC events caused by workstation B's new onion service and its two lookups.
- Steps (as the test did; the proof's og_client.py sends these control-port commands): 1. On the gateway, enable a profile: `sudo onion-grater-add 40_bisq`. 2. From workstation A, connect to the gateway's control port 9051 and send `SETEVENTS HS_DESC`; keep the connection open. 3. From workstation B, send `ADD_ONION NEW:ED25519-V3 Port=9999,10000`, then `HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad`.
- Expected: A gets no events about B's onion service or B's lookup.
- Actual: A gets B's `UPLOAD` and `UPLOADED` events (with B's new onion address) and the `RECEIVED` event for B's lookup.
- Also: when B only visits an onion site over SOCKS, A gets the `RECEIVED` event for it (same run, with the code before the fix).
- Cause permalink (one): event_cb() in usr/lib/onion-grater passes an HS_DESC event to every client whose filter allows the event, without checking whose service or lookup it is; it already drops other clients' stream events this way for tor-browser-mode (client_streams). https://github.com/Whonix/onion-grater/blob/347c8f0af8c7481c0ef534007ad7fddfabdb4491/usr/lib/onion-grater#L432-L454
- Fix: PR #16 (open) passes a remote client only the HS_DESC events about its own onion services and its own lookups. #16 has the tests and the proof.
- Workaround: don't enable those profiles on a gateway that serves more than one workstation; give the workstation that needs one its own gateway.
- Affected: onion-grater 3:14.4-1 in whonix-gateway-18 (template 4.3.0-202611100908) and master 347c8f0.
- Decisive lines for one fold (Qubes-Whonix 18 on Qubes OS 4.3.2, shipped onion-grater 3:14.4-1, profile 40_bisq, run 2):
  ## workstation B
  B: ADD_ONION NEW:ED25519-V3 Port=9999,10000 -> 250-ServiceID=o6afpp7f7j4pnjjjrd2xpljl5pkbn3oahnebiivod7lq3difxncmtzyd
  B: HSFETCH duckduckgogg42xjoc72x3sjasowoarfbgcmvfimaftt6twagswzczad -> 250 OK
  ## workstation A, subscribed to HS_DESC the whole time
  A: 39 HS_DESC events received
     9.305s  650 HS_DESC UPLOAD o6afpp7f7j4pnjjjrd2xpljl5pkbn3oahnebiivod7lq3difxncmtzyd UNKNOWN ...
     9.560s  650 HS_DESC UPLOADED o6afpp7f7j4pnjjjrd2xpljl5pkbn3oahnebiivod7lq3difxncmtzyd UNKNOWN ...
  (the RECEIVED line for duckduckgogg42... is also in A's list; see the trace file on the proof page: run2/traces/shipped-bisq.txt)
- Proof page: https://github.com/faycalbaklouti/qubes-os-security-lab/blob/d6b9a4618e18182c8dc6d745dcd107cac27d72a1/proofs/Whonix__onion-grater__16/qubes-whonix/README.md
- Not tested: a normal sys-net/sys-firewall uplink for the gateway (Tor reached its relays through a SOCKS forward); real Bisq 2, Haveno, Cwtch or OnionShare applications (the test clients send the same control commands).
- Disclosure sentence (last line, true): "Written with AI assistance: the AI found the bug, ran the tests on Qubes-Whonix 18 and wrote this text. No person re-ran the steps by hand."
