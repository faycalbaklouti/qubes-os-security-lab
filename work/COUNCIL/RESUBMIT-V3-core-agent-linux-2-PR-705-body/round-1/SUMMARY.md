# Council RESUBMIT-V3-core-agent-linux-2-PR-705-body, round 1 (prose, QubesOS/qubes-core-agent-linux), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r1.md: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 50 s |
| reader body-r1.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 46 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r1.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-agent-linux-2-PR-705-body/round-1/cut-body-r1.md` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "That includes a VPN tunnel, a second NIC, a container bridge, and in sys-net, traffic between wired Ethernet and Wi-Fi." WITH "In sys-net, for example, this allows forwarding between wired Ethernet and Wi-Fi."
- REPLACE "The forward chain of the qubes table has policy accept and drops only traffic towards vifs." WITH "The qubes forward chain accepts by default and drops only traffic towards vifs."
- DELETE ", so nothing else stops it"
- REPLACE "This change sets the policy of that chain to drop, for IPv4 and IPv6." WITH "The chain now drops by default for IPv4 and IPv6."
- REPLACE "After the existing rules, the chain accepts new connections only from downstream qubes (group 2), from interfaces that NetworkManager shares (group 3), and from bridges in group 0 such as Docker, Podman or libvirt." WITH "After the existing rules, it accepts new connections only from downstream qubes (group 2), interfaces shared by NetworkManager (group 3) and bridges in group 0."
- REPLACE "It moves the interface back to group 0 when sharing stops or the device goes down." WITH "It restores group 0 when sharing stops or the device goes down."
- REPLACE "After this change, forwarding an incoming connection from the uplink to another interface needs a rule in the custom-forward chain. A published container port is one example." WITH "Forwarding from the uplink to another interface, including a published container port, now requires a custom-forward rule for new connections."
- REPLACE "A bridge in group 0 is still accepted whatever it is used for, because nftables can't tell a container bridge from a bridge over a NIC." WITH "All group 0 bridges qualify because nftables can't distinguish a container bridge from a bridge over a NIC."
- REPLACE "Without the commit, pings from the uplink to each of the three got 4/4 replies, and with it they got 0/4." WITH "Pings from the uplink to each destination got 4/4 replies before the change and 0/4 after."
- REPLACE "That interface moved between group 3 and group 0 as I switched sharing on and off with nmcli." WITH "The interface switched between groups 3 and 0 as I toggled sharing with nmcli."
- REPLACE "`./run-tests` and the CI shellcheck check pass." WITH "`./run-tests` and CI's shellcheck pass."

### Reader

1. This tightens forwarding in net qubes so that new connections from the uplink are blocked by default. It keeps forwarding working for downstream qubes, NetworkManager connection sharing and bridges.

2. Users with multiple network interfaces in a net qube can unintentionally forward traffic between networks. For example, sys-net can forward new connections from wired Ethernet to Wi-Fi. Published container ports can also be reachable from the uplink.

3. The IPv4 and IPv6 forward chains drop by default. New connections are allowed from downstream qubes, shared interfaces and group 0 bridges. The NetworkManager hook tracks which interfaces are shared. Incoming connections from the uplink now need an explicit `custom-forward` rule.

4. The hook reads the applied connection because runtime changes can differ from the saved profile. All group 0 bridges qualify because nftables can't distinguish container bridges from bridges over physical interfaces.

5. I'd check whether an uplink on a group 0 bridge defeats the restriction, whether sharing only IPv4 also permits IPv6 forwarding, and whether the hook restores the correct group after sharing stops. I'd also check existing `custom-forward` rules and return traffic.

6. I would have skimmed these sentences:
   > qubes-firewall accepts everything that doesn't come from a vif.

   > Written with AI assistance: AI models found the bug in an automated audit, wrote the patch and this description, and ran the live tests on bare-metal Qubes OS 4.3.2 and the repository's tests in a container, with nothing checked by hand.

7. Yes. Changing the default forwarding policy can break existing network setups. I'd want to see which configurations were tested, particularly NetworkManager sharing, container networking and bridges over physical interfaces.
