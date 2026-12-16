# Council RESUBMIT-V3-ISSUES-other-2-qusal-147, round 3 (prose, ben-grande/qusal), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 2 cuts applied, 0 not found | - | - | 27 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 41 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 41 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qusal-147/round-3/cut-title.txt` (2 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "unvalidated Endpoint" WITH "unchecked Endpoint"
- REPLACE ", plus SshAgent and audiovm policy gaps" WITH "; SshAgent and audiovm policy gaps"

### Reader

1. The issue reports two problems with `sys-wireguard` and policy gaps affecting `SshAgent` and `audiovm`. The title gives the consequences of the WireGuard problems but leaves the other two unexplained.

2. Without `DNS=`, all new client connections drop. An unchecked `Endpoint` can make the dom0 firewall rule broader than intended. The impact of the `SshAgent` and `audiovm` policy gaps is not stated.

3. Not stated.

4. Not stated.

5. I'd ask whether these four problems share a cause, what the intended policies are, and how each failure was reproduced. I'd also check that valid WireGuard configurations still work and that the firewall permits only the intended traffic.

6. None. I read the entire title.

7. Yes. I'd want to see separate evidence for each claim, especially the firewall rule before and after the change. No such section is visible in the supplied text.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qusal-147/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- DELETE "Three other problems are listed with it."
- REPLACE "`qvm-wireguard` puts the endpoint that `sys-wireguard` returns into a dom0 firewall rule without checking it." WITH "`qvm-wireguard` uses the unchecked endpoint from `sys-wireguard` in a dom0 firewall rule."
- REPLACE "An IPv6 endpoint makes the script fail with `line 55: ip: unbound variable`." WITH "An IPv6 endpoint triggers `line 55: ip: unbound variable`."
- REPLACE "This drops every new connection from client qubes, not only DNS." WITH "This drops all new client connections, not just DNS."
- REPLACE "The `sys-audio` and `sys-usb` policies don't let the audio qube receive the events that report changes to a qube's `audiovm` property." WITH "The `sys-audio` and `sys-usb` policies block the audio qube from receiving `audiovm` change events."
- REPLACE "In the WireGuard qube, as root, add a stand-in tunnel: a dummy `wg0` with a route to 10.201.0.0/24." WITH "As root in the WireGuard qube, create a dummy `wg0` and route 10.201.0.0/24 through it."
- REPLACE "In the WireGuard qube, add nft counters in a postrouting chain for client packets that leave through `wg0`." WITH "In the WireGuard qube, add nft postrouting counters for client packets leaving through `wg0`."
- REPLACE "None of the pings or TCP packets leave through the tunnel interface. With no qusal rules loaded, 3 of each leave." WITH "No pings or TCP packets leave through `wg0`. Without qusal rules, 3 of each leave."

### Reader

1. This reports four problems in qusal, with the reproduction focused on `sys-wireguard` blocking all new client connections when the configuration omits `DNS=`. PR #148 addresses three of them and leaves SSH agent filtering open.

2. WireGuard clients lose connectivity when `DNS=` is absent. An unchecked endpoint can also produce an overly permissive firewall rule in dom0, and IPv6 endpoints trigger a script error. SSH agent clients can affect keys shared with other clients. The audio qube misses `audiovm` change events.

3. #148 limits the endpoint rule to one host and one port and reportedly fixes the connectivity and audio policy problems. The specific changes for IPv6, missing DNS and audio events are not stated.

4. Endpoint validation limits how broad a firewall rule `sys-wireguard` can request, although it still chooses the endpoint. Ben recommended handling SSH agent filtering through a proxy in Debian and Fedora. The rationale for the other implementation choices is not stated.

5. I'd check that configurations without `DNS=` still block DNS while forwarding other traffic, and that configured DNS still works. I'd also want to see the IPv6 result and a test showing that the audio qube receives change events. What exact counter rules does step 5 require, and how do I read them?

6. “The proof page's `run.sh` has every command.”

   “Written with AI assistance: AI models found these bugs, ran items 1 and 3 on Qubes OS 4.3.2 and wrote this text, without a manual re-run.”

7. There’s no “Testing and verification” section in the rendered text. I’d open “Decisive lines” to see the packet counters and check whether the results include the patched configuration as well as the baseline without qusal rules.
