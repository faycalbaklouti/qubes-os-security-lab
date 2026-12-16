# Council RESUBMIT-V3-ben-grande-qusal-PR-148-body, round 2 (prose, ben-grande/qusal), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2-input.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 38 s |
| reader body-r2-input.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2-input.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ben-grande-qusal-PR-148-body/round-2/cut-body-r2-input.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Fix three problems from #147, one commit each." WITH "Three fixes for #147, one per commit."
- REPLACE "When `wireguard.conf` has no `DNS=`, the net qube drops every new connection from its clients, not only DNS." WITH "Without `DNS=` in `wireguard.conf`, the net qube drops all new client connections, not just DNS."
- REPLACE "`admin.Events` silently filters the `audiovm` property events the audio qube should receive about its clients." WITH "`admin.Events` silently filters out clients' `audiovm` property events for the audio qube."
- REPLACE "Like wireguard-tools, `qvm-wireguard` strips whitespace and comments starting at `#`. It lowercases the first `Endpoint`." WITH "Like wireguard-tools, `qvm-wireguard` strips whitespace and `#` comments. It lowercases the first `Endpoint`."
- REPLACE "The host may only contain letters, digits, dots and dashes, or hex digits and colons inside brackets." WITH "Hosts allow only letters, digits, dots and dashes, or bracketed hex digits and colons."
- REPLACE "They use the same `custom-dnat` chain and match as the DNAT rules used with `DNS=`." WITH "The drops use the same `custom-dnat` chain and match as DNAT with `DNS=`."
- REPLACE "The network hook that `qvm-wireguard` runs doesn't flush `custom-forward`, so drops accumulated and blocked DNS even after `DNS=` was added." WITH "The `qvm-wireguard` network hook doesn't flush `custom-forward`, so drops accumulated and still blocked DNS after `DNS=` was added."
- REPLACE "The posted version accepted multiline replies because `grep` checked each line separately. `qvm-firewall` then refused the value, but only after the qube had been paused and its firewall emptied." WITH "The posted version's `grep` checked each line separately and accepted multiline replies. `qvm-firewall` rejected them only after the qube was paused and its firewall emptied."
- REPLACE "The `bitcoin-clinet` typo fix is dropped because it isn't part of #147." WITH "Dropped the unrelated `bitcoin-clinet` typo fix from #147's scope."
- REPLACE "The host check only checks characters. `qvm-firewall` parses the address, even if the allowed characters form a malformed host." WITH "The script checks only characters, so `qvm-firewall` can still get a malformed host to parse."
- REPLACE "I ran this on bare-metal Qubes OS 4.3.2 with throwaway qubes. I compared `main`, the posted head, this branch, and this branch with each commit reverted." WITH "On bare-metal Qubes OS 4.3.2, I used throwaway qubes to compare `main`, the posted head, this branch and each single-commit revert."
- REPLACE "and the stand-ins I used instead are described with the full logs on" WITH "and the stand-ins and full logs are documented at"

### Reader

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
