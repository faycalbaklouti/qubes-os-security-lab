# Council RESUBMIT-V3-ben-grande-qusal-PR-148-body, round 1 (prose, ben-grande/qusal), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ben-grande-qusal-PR-148-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The audio qube never receives the `audiovm` property events about its clients. `admin.Events` filters them and logs nothing." WITH "`admin.Events` silently filters the `audiovm` property events the audio qube should receive about its clients."
- REPLACE "`qvm-wireguard` reads the first `Endpoint` the way wireguard-tools does, with whitespace stripped and the comment cut at `#`, and lowercases it." WITH "Like wireguard-tools, `qvm-wireguard` strips whitespace and comments starting at `#`. It lowercases the first `Endpoint`."
- REPLACE "The checks are `case` patterns on the whole string, as in `qvm-port-forward`, so a reply of several lines is refused too." WITH "Like `qvm-port-forward`, it checks the whole string with `case`, rejecting multiline replies."
- REPLACE "The rules go in `custom-dnat`, with the same chain and match as the DNAT rules used when `DNS=` is set." WITH "They use the same `custom-dnat` chain and match as the DNAT rules used with `DNS=`."
- REPLACE "`60-sys-wireguard-nat` flushes that chain on every reload, so the rules don't pile up, and they go away once `DNS=` is added." WITH "`60-sys-wireguard-nat` flushes the chain on reload, preventing duplicate drops and removing them once `DNS=` is set."
- REPLACE "`property-pre-set` is needed because core-admin moves the `audiovm-<name>` tag before `property-set` is filtered. So when a qube leaves an audio qube, only `property-pre-set` reaches the old one." WITH "core-admin moves the `audiovm-<name>` tag before filtering `property-set`, so only `property-pre-set` reaches the old audio qube when a client leaves."
- REPLACE "From reading its code, I think `qvm-start-daemon` uses that event to stop the qube's `pacat-simple-vchan`." WITH "The code suggests `qvm-start-daemon` uses that event to stop the qube's `pacat-simple-vchan`."
- REPLACE "The DNS drops moved from `custom-forward` to `custom-dnat`. The network hook that `qvm-wireguard` runs doesn't flush `custom-forward`, so the old rules piled up and kept blocking DNS after `DNS=` was added." WITH "The `qvm-wireguard` network hook doesn't flush `custom-forward`, so drops accumulated and blocked DNS even after `DNS=` was added."
- REPLACE "The posted version checked the endpoint with `grep`, one line at a time, so it accepted a reply of several lines." WITH "The posted version accepted multiline replies because `grep` checked each line separately."
- DELETE "The `case` checks refuse it before that point."
- REPLACE "The host check is a character allow-list and doesn't parse the address. A malformed host made of allowed characters is passed on to `qvm-firewall`, which parses it." WITH "The host check only checks characters. `qvm-firewall` parses the address, even if the allowed characters form a malformed host."
- REPLACE "On your DNS thread: without `DNS=`, the net qube now drops only DNS from its clients and forwards everything else. Please check that this is the behaviour you want." WITH "Without `DNS=`, should the net qube drop only DNS from clients and forward everything else?"

### Reader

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
