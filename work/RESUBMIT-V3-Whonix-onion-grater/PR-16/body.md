A compromised Whonix-Workstation can learn which onion services the other workstations behind the same Whonix-Gateway publish and look up, using only its own filtered connection to the control port. That breaks the isolation between workstations that share a gateway. This was shown on a Whonix 18 gateway with 40_bisq: workstation A received 37 `HS_DESC` events about workstation B's new onion service and lookups.

This needs one of the opt-in profiles that allow `HS_DESC`: 40_bisq, 40_cwtch, 40_haveno or 40_onionshare. Whonix merges them into one filter for every workstation. The default profile allows neither `HS_DESC` nor `HSFETCH`. Tor sends every `HS_DESC` event to all subscribers, and onion-grater forwarded them all.

A remote client now gets upload events only for services it added with `ADD_ONION`. It gets lookup events only for addresses it fetched with an `HSFETCH` that Tor accepted. The reason determines who gets `FAILED`. Tor uses `UNEXPECTED` for both operations, so both the owner and the lookup client get it. Loopback clients and `--complain` are unchanged. Keeping the state in the session needs no lock or new option.

Bisq 2, Haveno and OnionShare wait for the results of their own uploads or lookups, and Cwtch doesn't wait for `HS_DESC` at all.

Tor doesn't say which connection caused a lookup. A workstation that looked up an address also sees other workstations' later lookups of it, including after `SIGNAL NEWNYM` clears the descriptor cache.

Please check whether the session should drop `HS_DESC` events that arrive before it reads Tor's reply, as it does here. The apps' events come after a network round trip. Only `REQUESTED` accompanies Tor's reply, and no shipped profile passes it.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on the Whonix version <version> KVM images with one gateway and two workstations, Tor <version>, and onion-grater running as the image's systemd service. With 40_bisq, A received 37 and 38 events about B's onion and lookups on `master`, none with this commit, and 37 and 39 with it reverted. With 40_onionshare the counts were 34, 0 and 34. With the fix, B still got its own `UPLOADED`, `RECEIVED` and `FAILED`, stem's `await_publication=True` (the call OnionShare makes) finished in about 3 s, and browsing worked from both workstations. I didn't test Qubes-Whonix with this commit, or the real Bisq 2, Haveno, Cwtch and OnionShare apps. Full logs are on the [proof page](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/135db2a497d959ad5d386cb022ae6d722ccfc8f8/proofs/Whonix__onion-grater__16-r2/README.md).

</details>

<details><summary>Decisive lines</summary>

```
# master 347c8f0, profile 40_bisq
B: ADD_ONION NEW:ED25519-V3 Port=9999,10000 -> 250-ServiceID=yagba4bjpil5...
B: HSFETCH duckduckgogg42... result event: RECEIVED
B: HSFETCH am55b27ihv7c... result event: FAILED
A: 37 HS_DESC events received

# this commit, same case
B: own UPLOADED seen: True
B: HSFETCH duckduckgogg42... result event: RECEIVED
B: HSFETCH am55b27ihv7c... result event: FAILED
A: 0 HS_DESC events received

# this commit reverted
A: 37 HS_DESC events received

# profile 40_onionshare, B publishes with await_publication=True
master:    B: await_publication completed after 3.2s    A: 34 HS_DESC events received
commit:    B: await_publication completed after 3.2s    A: 0 HS_DESC events received
reverted:  B: await_publication completed after 3.4s    A: 34 HS_DESC events received
```

</details>

Fixes #15

Written with AI assistance: AI agents found the bug, wrote the patch and this text, and ran the tests on a real Whonix 18 gateway with two workstations, with nothing checked by hand.
