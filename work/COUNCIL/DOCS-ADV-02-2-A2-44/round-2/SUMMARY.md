# Council DOCS-ADV-02-2-A2-44, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md: openai/gpt-6.3-astra | 16 cuts applied, 0 not found | - | - | 40 s |
| reader 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## 44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md

Cut text: `/srv/lanes/council/DOCS-ADV-02-2-A2-44/round-2/cut-44-LOW-whonix-workstation-ipv6-firewall-tirdad-syncookies-replace-ips-and-key-perms.md` (16 cuts applied, 0 not found in the text).

### Cuts

- DELETE "The firewall fix is an open pull request, and no workaround is needed for the IPv6 packets."
- REPLACE "The gateway's `forward` chain in `sys-whonix` already drops clearnet packets by default, so no finding leaks clearnet traffic out of Qubes OS, as the hostile review found." WITH "The `sys-whonix` `forward` chain drops clearnet packets by default, so none of these findings leaks clearnet traffic out of Qubes OS."
- DELETE "They are still worth fixing: the workstation firewall should reject what it means to reject, a FIFO can stop a workstation from booting, and `tirdad` stalled 19 of 40 SYN-cookie connections."
- REPLACE "Outside the QSB bar: `sys-whonix` drops the IPv6 packets before the clearnet, and the rest stays inside one qube or is dom0 correctness" WITH "Outside the QSB bar: `sys-whonix` blocks clearnet access, and the other bugs are confined to one qube or dom0"
- REPLACE "`whonix-workstation-firewall` used the IPv4-only `ip protocol != tcp` in its `inet` output chain, so non-TCP IPv6 packets reached the internal interface of `sys-whonix`, which still drops them before the clearnet." WITH "`whonix-workstation-firewall` used `ip protocol != tcp` in its `inet` output chain. That rule matches only IPv4."
- REPLACE "With `tirdad` randomising `ts_off` per packet, `19/40` SYN-cookie connections stalled on a booted `6.18.65` kernel. After the fix, `0/40` stalled." WITH "On a booted `6.18.65` kernel, `19/40` SYN-cookie connections stalled when `tirdad` randomised `ts_off` per packet, versus `0/40` after the fix."
- REPLACE "The fix opens `/home/user/.xchat2` and `/home/user/.config/hexchat` with `O_DIRECTORY | O_NOFOLLOW` and `O_NONBLOCK`, with `euid`/`egid` dropped and `UID 0` restored cleanly afterwards." WITH "The fix drops `euid`/`egid`, opens `/home/user/.xchat2` and `/home/user/.config/hexchat` with `O_DIRECTORY | O_NOFOLLOW` and `O_NONBLOCK`, then restores `UID 0`."
- REPLACE "### sdwdate-gui, tor-ctrl, the anonymizer config and the Kicksecure add-on" WITH "### Other fixes"
- REPLACE "Syncs `kicksecure` feature changes and deletions cleanly in dom0" WITH "Syncs `kicksecure` feature changes and deletions in dom0"
- REPLACE "A line with `ip protocol` and none with `meta l4proto` means the workstation firewall still has the IPv4-only rule." WITH "If you see `ip protocol` but no `meta l4proto`, the firewall still uses the IPv4-only rule."
- REPLACE "## Fix and how it was tested" WITH "## Patches and tests"
- DELETE " (`19/40` stalled -> `0/40`)"
- REPLACE "The proof assigns Class A1 to the `tirdad` kernel C module and `sclockadj.c`, with `0` dynamic indirect calls, and Class A2 for the Whonix Python, Bash, `yaml.safe_load` and `nf_tables` code." WITH "Class A1 covers the `tirdad` kernel C module and `sclockadj.c`. Class A2 covers Whonix Python, Bash, `yaml.safe_load` and `nf_tables`."
- REPLACE "To re-run it from a clone of this repository:" WITH "Rerun from a repository clone:"
- REPLACE "## Corrections to this page" WITH "## Corrections"
- REPLACE "It was retracted, together with `S8-SG-02`, a claim that the `sdwdate-gui` socket with mode `0666` was exposed: it lives in `/run/user/<uid>/`, which Qubes creates with mode `0700` and owned by the user." WITH "Both that claim and `S8-SG-02` were retracted. The `0666` `sdwdate-gui` socket was not exposed: Qubes creates its parent `/run/user/<uid>/` with mode `0700` and the user as owner."

### Reader

1. This advisory covers seven Whonix and Kicksecure fixes, principally a gap in the workstation’s IPv6 firewall, stalled TCP connections and unsafe file handling at boot. The gateway still blocks clearnet traffic, and none of the findings demonstrates a breach of Qubes isolation.

2. Whonix-Workstation 18 lets IPv6 UDP and ICMPv6 packets reach its gateway despite the workstation firewall policy. Users of `tirdad` can see TCP connections stall when SYN cookies are active. An unprivileged workstation user can also cause `replace-ips` to modify a root-owned file or block boot. The remaining findings concern a local socket, onion key permissions and stale Kicksecure tags in dom0.

3. The patches make the firewall rule cover both IP versions, give TCP timestamps a stable offset and drop privileges when opening user configuration files. They also replace a socket symlink with a relay, restrict private key permissions and synchronize Kicksecure tags.

4. The firewall needs to reject unwanted traffic without breaking IPv6 TCP or neighbor discovery. SYN cookies need a repeatable timestamp offset, while TCP sequence numbers can remain random. Dropping privileges prevents root from editing files chosen by an unprivileged user.

5. I’d check which firewall patch or combination of patches produced the live results. I’d also ask whether the affected-system check distinguishes the specific faulty rule from unrelated `meta l4proto` rules. The upstream table calls the Kicksecure add-on a hardening measure inside one qube, but the earlier table places its bug in dom0. Which description is correct?

6. I skimmed or would have skipped these sentences:

   - “It also detects the `<net/secure_seq.h>` API from the header, covering Linux `6.1.191+`, `6.6.160+`, `6.12.94+`, `6.18.17+`, `6.19.0–6.19.6` and `6.19.7+`, and aligns the prototype of `union tcp_seq_and_ts_off`.”
   - “Of the 19 Whonix 18 and Kicksecure repositories audited (`1,545` files), 12 were clean or covered by the baseline and 7 needed patches ([coverage ledger](../../verification/verified-patches/saturation/coverage-ledgers/s8-whonix-kicksecure-coverage.md)).”
   - “The tests were live kernel `ip netns` firewall tests for IPv6 UDP, ICMPv6 and NDP, the booted `6.18.65` SYN-cookie test with a Linux `7.0` `-Werror` Kbuild, a `sudo pytest` suite for `replace-ips` with symlinks and FIFOs, a socket test of `sdwdate-gui` (`3b694602`) under real `systemd 255`, and the Kicksecure tag suite of the real `qubes-core-admin` `fire_event_async` (`=== ALL 7 SUITES PASSED ===`).”
   - “None of the issues let a workstation control the gateway's instruction pointer or run shell commands there, before or after the fixes (`PC_CONTROLLED = 0`).”

7. There’s no “Testing and verification” fold in the rendered text. The visible before-and-after results answer most of my questions. I’d open the supporting evidence to check the firewall patch combination and the SYN-cookie test conditions.
