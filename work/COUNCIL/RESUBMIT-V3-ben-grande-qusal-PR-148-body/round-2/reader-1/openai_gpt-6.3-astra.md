1. This PR addresses three parts of #147: WireGuard endpoint validation, client connectivity when no DNS server is configured, and audio qube event permissions. Each fix has its own commit. The SshAgent item is out of scope.

2. A sys-wireguard qube can supply an endpoint that opens its firewall to every host and port. Users with valid endpoints written without spaces or with bracketed IPv6 addresses can also hit script errors. Without `DNS=`, client qubes lose all new connections. Audio qubes miss `audiovm` property events, which may leave `pacat-simple-vchan` running after a client leaves.

3. The script checks the entire endpoint reply before pausing the qube or changing its firewall. Without `DNS=`, the network rules drop only client traffic to TCP and UDP port 53. The sys-audio and sys-usb policies permit four `audiovm` property events under the existing domain event restrictions.

4. Checking the entire reply prevents a valid line from hiding an invalid one. Using `custom-dnat` ensures reloads remove stale DNS drops. The old audio qube needs the pre-set event because it loses its tag before the set event is filtered.

5. I'd check whether a malformed host that passes the character check can still leave the firewall empty. I'd also confirm the intended behavior without `DNS=`, test adding and removing it across reloads, and verify that moving or resetting a client's `audiovm` actually stops the old audio process. The description leaves that last result uncertain.

6. I would have skimmed these sentences:

   > Three fixes for #147, one per commit.

   > The policy arguments use `_` where the event name has `:`.

   > Dropped the unrelated `bitcoin-clinet` typo fix from #147's scope.

   > Written with AI assistance: AI models found these bugs, wrote the patch and this text, reviewed both and ran the tests on bare-metal Qubes OS 4.3.2, and the proof page lists the model for each step.

7. Yes. I'd want to see whether the tests confirmed audio process cleanup or just event delivery, and whether they covered firewall state after a rejected endpoint and DNS behavior across reloads.
