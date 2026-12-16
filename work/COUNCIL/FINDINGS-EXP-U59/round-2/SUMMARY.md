# Council FINDINGS-EXP-U59, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 36 cuts applied, 0 not found | - | - | 64 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U59/round-2/cut-docs-prose.patch` (36 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This audit found one low-priority bug, and none of its findings showed a security impact." WITH "The audit found one low-priority bug and no demonstrated security impact."
- DELETE "The Whonix bug is one case of two requests that are open upstream already, and the two failure cases have issues of their own."
- REPLACE "The audit continues the [audit of the Debian 13, GNOME and minimal templates](exp-u40-2026-12-14.md) of 14 December 2026." WITH "This follows the [Debian 13, GNOME and minimal template audit](exp-u40-2026-12-14.md) of 14 December 2026."
- REPLACE "In a normal qube, the uplink unit waits for the base firewall of Qubes OS. Qubes-Whonix switches that firewall off and puts the Whonix firewall in its place, but nothing makes the uplink wait for the Whonix firewall." WITH "Qubes-Whonix replaces the base Qubes firewall but leaves the uplink waiting for neither firewall."
- REPLACE "It worked in the failure and left a normal boot and two firewall restarts at run time alone." WITH "It blocked the uplink on failure without affecting a normal boot or two runtime firewall restarts."
- REPLACE "The table counts the forbidden packets that arrived upstream." WITH "Counts are forbidden packets received upstream."
- REPLACE "The failed start is the case of the [forwarding record][fw], which holds a fix tested on a full template." WITH "The [forwarding record][fw] covers the failed start and a fix tested on a full template."
- DELETE "Its results stand."
- REPLACE "In run A3 that table was missing as well, and no workstation packet got out. So forwarding being off is enough." WITH "In A3 no workstation packet escaped even without that table. Disabled forwarding was enough."
- REPLACE "The capture was empty, even of Tor traffic, so it proved nothing." WITH "The empty capture lacked even Tor traffic and proved nothing."
- REPLACE "The second run sent the requests again in a capture shown to be live, and none reached the network." WITH "The second run repeated the requests with a verified live capture. None reached the network."
- REPLACE "Firewall qubes built from the Debian 13 and Fedora 44 minimal templates apply the firewall rules of their clients like the full templates do, for IPv4 and IPv6." WITH "Debian 13 and Fedora 44 minimal firewall qubes enforce client IPv4 and IPv6 rules like full templates."
- REPLACE "As on full templates, only two of five failures let forbidden packets through: `qubes-firewall` failing to start and `qubes-firewall` restarts." WITH "As on full templates, only two of five failures let forbidden packets through: failed starts and restarts of `qubes-firewall`."
- DELETE "This record adds minimal-template and IPv6 results."
- REPLACE "The tests ran on Qubes OS 4.3.2 on bare metal with KSM off. That matters because restart counts depend on timing." WITH "The tests ran on bare-metal Qubes OS 4.3.2 with KSM off because restart counts depend on timing."
- REPLACE "In F1 to F5 the client sent a continuous stream, about ten rounds a second, of three allowed and six forbidden kinds of packets." WITH "In F1 to F5 the client continuously sent about ten rounds per second of three allowed and six forbidden packet types."
- REPLACE "In F5 the firewall qube was destroyed at once, and no forbidden packet arrived after its restart either." WITH "In F5 the firewall qube was destroyed immediately. No forbidden packet arrived after restart."
- REPLACE "In the Fedora run the DNS queries didn't leave the net qube. That qube runs systemd-resolved, and the namespace offered it no DNS server, which is probably why. So the Fedora run says nothing about DNS forwarding." WITH "Fedora's DNS queries stayed in the net qube, probably because systemd-resolved had no DNS server in the namespace. DNS forwarding remains untested there."
- REPLACE "The counts come from the captures of `uplink`, with packets that tcpdump listed twice counted once." WITH "Counts come from `uplink` captures, counting duplicate tcpdump entries once."
- REPLACE "Nothing else was changed, so a script that selects qubes by name needs the names adjusted." WITH "Only names changed. Adjust them in scripts that select qubes by name."
- REPLACE "A later audit used the same scripts on four more templates and tested live how a Whonix 18 workstation qube opens a desktop entry." WITH "The audit reused the scripts on four more templates and tested desktop entries live in a Whonix 18 workstation."
- REPLACE "The templates were recorded as installed, before any update." WITH "The inventories predate all template updates."
- REPLACE "Their names ended in .desktop, .DESKTOP and .kdelnk." WITH "The extensions were .desktop, .DESKTOP and .kdelnk."
- REPLACE "Neither run had a display, so FeatherPad itself didn't start, but the choice of handler doesn't depend on that." WITH "Neither run had a display. FeatherPad didn't start, but handler selection doesn't require a display."
- REPLACE "This is a low-priority bug (`bug:low`) with no security impact shown. It takes `nft` itself failing inside sys-whonix at boot." WITH "This low-priority bug (`bug:low`) requires `nft` to fail in sys-whonix at boot. No security impact was shown."
- REPLACE "A typo in a Whonix firewall configuration file doesn't lead here, because the lockdown catches it." WITH "The lockdown catches a Whonix firewall configuration typo."
- REPLACE "This is the boot order of A1 and four of its probe packets, as the uplink saw them:" WITH "A1 boot order and four probes captured at the uplink:"
- REPLACE "In a normal qube the uplink unit `qubes-network-uplink@eth0` requires `network-pre.target`. That target in turn requires the base firewall, `qubes-iptables`." WITH "Normally `qubes-network-uplink@eth0` requires `network-pre.target`. The target requires the base firewall, `qubes-iptables`."
- REPLACE "So the target is reached when the Whonix firewall fails, and the uplink comes up." WITH "The target and uplink therefore start even if the Whonix firewall fails."
- REPLACE "Nothing was sent upstream for this record, because the request is already open there." WITH "Nothing was sent upstream because the request is already open."
- REPLACE "As root in the `whonix-gateway-18` template, add a drop-in that makes the uplink skip its start when the Whonix firewall failed earlier in the same boot:" WITH "As root in the `whonix-gateway-18` template, add this drop-in to skip uplink setup after a firewall failure in the same boot:"
- REPLACE "To check that the drop-in is in place, run `systemctl cat qubes-network-uplink@eth0` in sys-whonix." WITH "Check the drop-in with `systemctl cat qubes-network-uplink@eth0` in sys-whonix."
- REPLACE "With the drop-in the uplink starts after the Whonix firewall and is skipped when that file exists, so `eth0` got no address in run B1. A normal boot was unchanged (B0)." WITH "The drop-in starts the uplink after the Whonix firewall unless the marker exists. B1 left `eth0` unaddressed; B0 booted normally."
- REPLACE "The second run corrected two claims of the first, and its results stand:" WITH "The second run corrected two claims from the first:"
- REPLACE "The capture was empty, even of Tor traffic, so it proves nothing." WITH "The empty capture lacked even Tor traffic and proves nothing."
- REPLACE "Run A1 repeated the requests in a capture shown to be live, and none of them reached the uplink." WITH "A1 repeated the requests with a verified live capture. None reached the uplink."

### Reader

1. The audit found that sys-whonix can bring up its network connection without a working firewall, allowing programs in the gateway to bypass Tor. It also confirmed that two known firewall failures affect Debian and Fedora minimal templates. Neither finding demonstrated an attack by an untrusted qube.

2. Programs running in sys-whonix can send traffic outside Tor if both the firewall and its fallback lockdown fail at boot. Workstations behind it lose connectivity instead. On minimal templates, client qubes can send forbidden IPv4 and IPv6 traffic when the firewall service fails to start or restarts.

3. It adds an audit report, test records and a tested workaround that prevents sys-whonix from bringing up its uplink after a firewall failure at boot. It also updates the earlier template comparison and corrects two conclusions from the first audit run. It doesn't change the shipped software.

4. The workaround checks the firewall's failure marker because making the uplink depend directly on the firewall service previously broke networking during package upgrades. The audit documents the findings without opening new upstream reports because existing requests already cover them.

5. I'd ask what justifies the absolute claim that the lockdown covers every failure except a broken `nft`. The configuration typo demonstrates one recoverable failure. I'd also check whether the proposed diagnostic distinguishes a missing firewall table from an `nft` command that cannot run, and whether the desktop-entry summary accurately reflects that FeatherPad never started.

6. I would have skimmed these sentences:

   > The audit ran twice, with different models.

   > The files name the test qubes by role, as above, and the two template clones are `template-d13min` and `template-f44min`.

   > A short tag in file names, flag files and network namespaces reads `tst`, and work directories were replaced the same way.

   > The files name the test qubes by role: `gateway`, `workstation`, `uplink` and `gateway-template`, plus `workstation-template` in the first run.

   > A short tag in file names, flag files and test host names reads `test` in the second run and `tst` in the first.

   > Work directories and the names of test systems were replaced in the same way.

7. There is no “Testing and verification” fold in the supplied text. I'd open one if it contained the relevant evidence. Here, the visible results tables already show the failure and workaround, so I'd go directly to the linked logs to check the packet counts and boot order.
