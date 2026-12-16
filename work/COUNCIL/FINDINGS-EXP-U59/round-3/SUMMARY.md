# Council FINDINGS-EXP-U59, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs-prose.patch: openai/gpt-6.3-astra | 30 cuts applied, 0 not found | - | - | 47 s |
| reader docs-prose.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs-prose.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U59/round-3/cut-docs-prose.patch` (30 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The Whonix bug is one case of two requests that are open upstream already, and the two failure cases have issues of their own." WITH "Two open upstream requests cover the Whonix bug. Both failure cases have their own issues."
- REPLACE "That audit's traffic test of firewall qubes from the minimal templates was inconclusive, and it left out the Whonix templates." WITH "Its minimal-template firewall test was inconclusive, and it omitted Whonix."
- REPLACE "Workstation traffic reached the network in no run." WITH "No workstation traffic reached the network."
- REPLACE "The two cases of that issue here are tagged below it:" WITH "Both cases here have a lower rating:"
- REPLACE "A drop-in for the uplink unit in the gateway template skips the uplink when the Whonix firewall left its failure marker in the same boot." WITH "A gateway template drop-in skips uplink setup if the Whonix firewall left a failure marker during that boot."
- REPLACE "The failure cases on the minimal templates" WITH "Minimal-template failures"
- REPLACE "That fix stops before the IPv6 forwarding switch as well, so it would cover the IPv6 part of these numbers." WITH "That fix also stops before enabling IPv6 forwarding, so it would cover the IPv6 leaks."
- DELETE "Its results stand."
- REPLACE "The first run counted the forward chain of `qubes-firewall` in sys-whonix as part of what keeps workstation traffic in." WITH "The first run credited the `qubes-firewall` forward chain in sys-whonix with helping block workstation traffic."
- REPLACE "A second run of the failure cases on the minimal templates. The second run checked their counts in the raw summaries." WITH "A repeat of the minimal-template failures. The second run only checked counts against the raw summaries."
- REPLACE "The tests ran on bare-metal Qubes OS 4.3.2 with KSM off, which matters because restart counts depend on timing." WITH "Tests ran on bare-metal Qubes OS 4.3.2 with KSM off because restart counts depend on timing."
- REPLACE "These lines are from its state 15 seconds after the start, in" WITH "State 15 seconds after startup, from"
- REPLACE "The first line gives the states of four services, starting with `qubes-firewall`." WITH "The first line lists four service states, `qubes-firewall` first."
- REPLACE "The client sent five rounds of the same flows as in normal use above." WITH "The client sent five rounds of the normal-use flows."
- REPLACE "Counts come from `uplink` captures, counting duplicate tcpdump entries once." WITH "Counts exclude duplicate tcpdump entries in `uplink` captures."
- REPLACE "A repeat of these tests. The second audit run only rechecked the counts against the raw summaries." WITH "A repeat of these tests. The second run only checked counts against the raw summaries."
- REPLACE "The templates were recorded as installed, before any update." WITH "Inventories were taken before any updates."
- REPLACE "The file-name table of both Whonix 18 templates has 116,248 code points, the larger table of Debian 13." WITH "Both Whonix 18 templates use Debian 13's larger file-name table of 116,248 code points."
- REPLACE "Neither run had a display. FeatherPad didn't start, but handler selection doesn't require a display." WITH "Neither run had a display, so FeatherPad didn't start. Handler selection needs no display."
- REPLACE "Workstations behind sys-whonix lose their Tor connection, but none of their test traffic reached the uplink in any run." WITH "Workstations lose their Tor connection, but no workstation test traffic reached the uplink in any run."
- REPLACE "This record is tagged below that label because the case crosses no qube boundary: the path from a workstation to the network stayed closed in every run." WITH "This case has a lower rating because it crosses no qube boundary: workstation traffic stayed blocked in every run."
- DELETE "So the lockdown needs a working `nft`."
- REPLACE "The live unit graph of the test gateway shows this in" WITH "The test gateway's live unit graph is in"
- REPLACE "asks to not start networking when the Whonix firewall fails to load." WITH "asks to keep networking off if the Whonix firewall fails to load."
- REPLACE "The second line also prints `inet filter missing` when `nft` can't run at all, and `nft --version` shows which case it is." WITH "The second line also prints `inet filter missing` if `nft` can't run. Check with `nft --version`."
- REPLACE "With the drop-in the uplink starts after the Whonix firewall, and not at all when the marker exists." WITH "The drop-in starts the uplink after the Whonix firewall unless the marker exists."
- REPLACE "So after such a failure, a new attach probably leaves `eth0` down until sys-whonix reboots, even if the firewall was fixed in between." WITH "Reattaching after such a failure probably leaves `eth0` down until sys-whonix reboots, even if the firewall was fixed."
- REPLACE "Every capture holds the 6 ping requests that `uplink` sent to `gateway` during the run, which shows that it was live." WITH "All captures include the 6 pings from `uplink` to `gateway`, confirming they were live."
- REPLACE "The second run corrected two claims of the first, and its results stand:" WITH "The second run corrected two claims from the first:"
- REPLACE "In A3 that table was missing too, and the result was still 0, so forwarding being off is what keeps it in." WITH "In A3 no workstation packet escaped even without that table. Disabled forwarding was enough."

### Reader

1. The audit found that sys-whonix can bring up its network connection without Tor protection if both its firewall and fallback fail at boot. It also confirmed two known firewall failures on minimal templates and found no demonstrated security impact under the tested conditions.

2. Programs running inside sys-whonix can send traffic outside Tor after the double failure. Workstations behind it lose connectivity but don't leak traffic. On Debian 13 and Fedora 44 minimal firewall templates, clients can send forbidden IPv4 and IPv6 traffic when `qubes-firewall` fails to start or briefly during a restart. The audit found no way for clients to trigger those failures.

3. It adds an audit report, two proof pages and further template comparisons. It documents a tested workaround that prevents sys-whonix from configuring its uplink after a firewall failure at boot. It doesn't change the shipped software.

4. The workaround uses the firewall's existing failure marker. A stronger systemd dependency previously broke networking during package upgrades. The findings stay in the audit repository because existing upstream requests cover them, and the tests didn't demonstrate an attacker crossing a trust boundary.

5. I'd check three things before merging:

   - Does the systemd dependency graph support the explanation? The text says the Whonix firewall wants the target, then describes the firewall appearing under `WantedBy` of that target. I'd check the direction of that dependency.
   - Does “one low-priority bug” mean one *new* bug? Four findings carry `bug:low`, including the previously known file-name problem.
   - Do the records justify saying no client qube *can* cause either minimal-template failure, or only that the audit found no way for one to do so? I'd also check that readers can distinguish packets captured at the test uplink from packets reaching the Internet.

6. I skimmed these sentences:

   > This follows the [Debian 13, GNOME and minimal template audit](exp-u40-2026-12-14.md) of 14 December 2026.

   > The audit ran twice, with different models.

   > KSM was off.

   > The first line lists four service states, `qubes-firewall` first.

   > The table script wrote the [nine-template table](difference-tables-nine-templates.generated.md).

   > That qube is named `workstation` there, and the short tag of these runs reads `tst`.

   > Work directories and the names of test systems were replaced in the same way.

   > Nothing else changed.

   > Adjust the names in scripts that select qubes by name.

7. Yes. I'd want to check that the workaround blocks gateway traffic during the double failure without disrupting normal boot or firewall restarts. There is no collapsed “Testing and verification” section in the supplied text; the proof pages already show those results.
