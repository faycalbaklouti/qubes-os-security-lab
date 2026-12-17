A compromised Whonix-Workstation can learn which onion services the other workstations behind the same Whonix-Gateway publish and look up, using only its own filtered connection to the control port. On a Whonix 18 gateway with two workstations and the 40_bisq profile, workstation A received 37 `HS_DESC` events about B's new onion service and B's lookups.

This needs one of the opt-in profiles that allow `HS_DESC`: 40_bisq, 40_cwtch, 40_haveno or 40_onionshare. Whonix merges them into one filter for every workstation. The default profile allows neither `HS_DESC` nor `HSFETCH`. Tor sends every `HS_DESC` event to every connection that subscribed to it, and onion-grater passed them all on.

With this commit, a remote client gets the upload events of an onion service only if it added that service with `ADD_ONION`. It gets lookup events only for addresses it fetched with an `HSFETCH` that Tor accepted. A `FAILED` event is routed by its reason, and `UNEXPECTED` goes to both the owner and the client that looked it up, because Tor uses it for both. Loopback clients and `--complain` are unchanged. The state lives in the session next to `client_streams`, so the change needs no lock and no new option.

The apps only wait for their own events. Bisq 2, Haveno and OnionShare wait for the results of their own uploads or lookups, and Cwtch doesn't wait for `HS_DESC` at all.

One limit remains. Tor doesn't say which connection caused a lookup. So a workstation that looked up an address also sees later lookups of it by other workstations, for example after `SIGNAL NEWNYM` clears the descriptor cache.

This single commit replaces the PR's two earlier commits. The earlier version also changed regex anchoring, `DEL_ONION` and `GETINFO onions/current` handling, `SETCONF DisableNetwork`, filter matching and `onion-grater-merger`. Those changes aren't needed for this fix, so I left them out.

Fixes #15.

Please check one choice: the session drops an `HS_DESC` event that arrives before it has read Tor's reply to the command. The apps' events come after a network round trip. The only event Tor writes together with a reply is `REQUESTED`, and no shipped profile passes it.

<details><summary><strong>Testing and verification</strong></summary>

I ran this on Whonix <version> KVM images with one gateway and two workstations, Tor <version>, and onion-grater running as the image's systemd service. With 40_bisq, A received 37 and 38 events about B's onion and lookups on `master`, none with this commit, and 37 and 39 with it reverted. With 40_onionshare the counts were 34, 0 and 34. With the fix, B still got its own `UPLOADED`, `RECEIVED` and `FAILED`, stem's `await_publication=True` (the call OnionShare makes) finished in about 3 s, and browsing worked from both workstations. I didn't test Qubes-Whonix with this commit, or the real Bisq 2, Haveno, Cwtch and OnionShare apps. Full logs are on the [proof page](PROOF_URL).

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
