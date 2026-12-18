# Council DOCS-ADV-02-2-A2-44, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 37 s |
| reader 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-44/round-3/cut-44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md` (8 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The firewall fix is an open pull request, and no workaround is needed for the IPv6 packets."
- REPLACE "The gateway's `forward` chain in `sys-whonix` already drops clearnet packets by default, so no finding leaks clearnet traffic out of Qubes OS, as the hostile review found." WITH "The `forward` chain in `sys-whonix` drops clearnet packets by default, so none of these bugs leaks clearnet traffic out of Qubes OS."
- DELETE "They are still worth fixing: the workstation firewall should reject what it means to reject, a FIFO can stop a workstation from booting, and `tirdad` stalled 19 of 40 SYN-cookie connections."
- REPLACE "`whonix-workstation-firewall` used `ip protocol != tcp` in its `inet` output chain. That rule matches only IPv4." WITH "`whonix-workstation-firewall` used the IPv4-only rule `ip protocol != tcp` in its `inet` output chain."
- REPLACE "With the fixed package of the pull request, the sends failed locally with" WITH "With the package from the PR, sends failed locally with"
- REPLACE "The workstation still reached check.torproject.org over Tor with the fix." WITH "The workstation still reached check.torproject.org over Tor."
- REPLACE "If the output has a line with `ip protocol != tcp`, the firewall still has the IPv4-only rule." WITH "`ip protocol != tcp` in the output means the IPv4-only rule is still in place."
- REPLACE "To re-run it from a clone of this repository:" WITH "Rerun from a clone of this repository:"

### Reader

1. This advisory covers seven Whonix and Kicksecure fixes, including a gap in the workstation's IPv6 firewall, stalled TCP connections and unsafe file handling at boot. The gateway still blocks clearnet traffic, and none of the findings demonstrated a breach of Qubes isolation.

2. Whonix-Workstation users can send IPv6 UDP and ICMPv6 packets as far as the gateway. TCP connections using SYN cookies can stall with `tirdad` loaded. An unprivileged workstation user can also cause `replace-ips` to modify a root-owned file or block boot. The remaining findings concern local sockets, private key permissions and stale Kicksecure tags in dom0.

3. The patches filter both IP versions, make TCP timestamp offsets deterministic and process user configuration files with reduced privileges. They also replace a socket symlink with a relay, restrict private key permissions and keep Kicksecure tags in sync.

4. The IPv4-only rule misses IPv6 traffic, per-packet timestamp randomisation breaks SYN cookies, and root shouldn't follow user-controlled symlinks. The text explains those choices well. It gives less explanation for the remaining fixes.

5. I'd check whether the firewall still permits normal IPv6 neighbour discovery and Tor traffic, whether the SYN-cookie results hold across the listed kernel versions, and whether the key-permission fixes cover existing keys. I'd also ask what "The rest" refers to in the upstream table and whether the read-only check should explicitly say it covers only the firewall.

6. I would have skimmed these sentences:

   > It also detects the `<net/secure_seq.h>` API from the header, covering Linux `6.1.191+`, `6.6.160+`, `6.12.94+`, `6.18.17+`, `6.19.0–6.19.6` and `6.19.7+`, and aligns the prototype of `union tcp_seq_and_ts_off`.

   > Of the 19 Whonix 18 and Kicksecure repositories audited (`1,545` files), 12 were clean or covered by the baseline and 7 needed patches ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s8-whonix-kicksecure-coverage.md)).

   > The tests were live kernel `ip netns` firewall tests for IPv6 UDP, ICMPv6 and NDP, the booted `6.18.65` SYN-cookie test with a Linux `7.0` `-Werror` Kbuild, a `sudo pytest` suite for `replace-ips` with symlinks and FIFOs, a socket test of `sdwdate-gui` (`3b694602`) under real `systemd 255`, and the Kicksecure tag suite of the real `qubes-core-admin` `fire_event_async` (`=== ALL 7 SUITES PASSED ===`).

   > None of the issues let a workstation control the gateway's instruction pointer or run shell commands there, before or after the fixes (`PC_CONTROLLED = 0`).

   > Models used: finding and patches by models the records don't name, review by Claude Opus 5.5, text by Claude Opus 5.5.

7. There is no collapsed "Testing and verification" section. I'd open "Results, proof files and rerun command" to check the evidence, although its placement under "Control-flow check" makes me expect only the instruction-pointer results. The visible before-and-after results already explain the three main fixes.
