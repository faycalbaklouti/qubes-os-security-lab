1. This advisory describes how a compromised workstation can learn about other workstations’ onion services through a shared Whonix-Gateway. It also covers a Tor denial of service and several separate fixes in onion-grater, sdwdate and qubes-whonix.

2. Users sharing a gateway with the Bisq, Cwtch, Haveno or OnionShare profile enabled can expose which onion services they publish and which addresses they look up. The Bisq profile also lets one workstation disable Tor for everyone sharing that gateway. The default `sys-whonix` configuration is unaffected.

3. Upstream PR #16 restricts onion-service events to services each client added and addresses it looked up. Clients can still see subsequent lookups of the same address by others. The repository’s patch offers a profile option, but its exact behavior and the other patches’ changes are not stated in the visible text.

4. Tor doesn’t identify which connection caused a lookup, which explains the remaining privacy limitation. Why the repository’s patch uses a profile option while upstream #16 does not is not stated.

5. I’d check whether the affectedness test detects the privacy leak independently of Bisq’s `DisableNetwork` setting. I’d also ask which patch received live before-and-after testing, whether legitimate applications still work with the filtering, and what the unnamed second refuted finding was.

6. I would have skimmed these sentences:

   > The opt-in requirement explains this classification.

   > The onion-grater and qubes-whonix files were rebased in place on 5 December 2026.

   > No tested Whonix or Kicksecure issue gave a workstation control of its gateway's instruction pointer (`RIP`) or shell execution there, before or after the fixes (`PC_CONTROLLED = 0`).

   > The check covered onion-grater, sdwdate, `whonix-firewall`, `tirdad`, `replace-ips` and `qubes-core-admin-addon-whonix`, with static analysis of the code and binaries.

   > Upstream status added 17 December 2026: `onion-grater#15` and `#16`.

7. Yes, but there’s no collapsed “Testing and verification” section in this rendering. I’d open “What each patch changes” and follow the build summary link. The visible text establishes that the leak was reproduced live, but I’d want to see whether the fix stopped it in the same setup.
