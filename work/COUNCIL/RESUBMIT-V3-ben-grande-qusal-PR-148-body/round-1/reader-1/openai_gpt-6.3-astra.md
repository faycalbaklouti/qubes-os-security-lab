1. This fixes three problems from #147: unchecked WireGuard endpoints, a firewall rule that blocks all new client connections when DNS is unset, and missing audio qube notifications. Each fix has its own commit. The SshAgent issue is left out.

2. A compromised sys-wireguard can supply an endpoint that opens its firewall to every host and port. Users with valid endpoints written without spaces or with bracketed IPv6 addresses also hit errors. Client qubes lose connectivity when `DNS=` is absent, and an audio qube misses notifications when its clients change their `audiovm` property. The user-visible consequence of the missing notifications is not stated.

3. `qvm-wireguard` checks the entire endpoint reply before pausing the qube or changing its firewall. Without `DNS=`, the firewall drops only TCP and UDP traffic to port 53 and clears those rules on reload. The sys-audio and sys-usb policies allow four `audiovm` property events under the existing domain event restrictions.

4. Checking the whole reply prevents a valid line from hiding an invalid one. Using `custom-dnat` makes the existing reload logic remove obsolete DNS drops. Allowing `property-pre-set` matters because the old audio qube loses its client tag before `property-set` is filtered.

5. I’d check whether a malformed host that passes the character check can still leave the qube paused with an empty firewall. I’d also confirm the intended behavior without `DNS=`, test reloads in both directions, and verify that changing or resetting `audiovm` actually stops the old audio stream without exposing unrelated clients’ events.

6. I skimmed the contribution checklist and these sentences:

   > Lacking to check any of the above can result in the rejection of the contribution without no further comment.

   > It lowercases the first `Endpoint`.

   > The policy arguments use `_` where the event name has `:`.

   > The `bitcoin-clinet` typo fix is dropped because it isn't part of #147.

   > Written with AI assistance: AI models found these bugs, wrote the patch and this text, reviewed both and ran the tests on bare-metal Qubes OS 4.3.2, and the proof page lists the model for each step.

7. Yes. I’d want to see which endpoint failures were tested before the firewall changed, whether DNS recovered after a reload, and whether the audio test observed the stream stopping or only the event arriving.
