# Council RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238, round 4 (issue, mirage/qubes-mirage-firewall), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut title.txt: ai-gateway/gemini/gemini-4-neon | 2 cuts applied, 0 not found | - | - | 180 s |
| reader title.txt: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 116 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238/round-4/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised client qube can send UDP to any address and port when its user limited it to DNS with `accept specialtarget=dns proto=udp` followed by `drop`. With `proto=tcp`, it can send TCP the same way. Both bypass the policy set in dom0 with `qvm-firewall`." WITH "A compromised client qube can bypass the `qvm-firewall` policy set in dom0. With `accept specialtarget=dns proto=udp` followed by `drop`, it can send UDP to any address and port. With `proto=tcp`, it can do the same over TCP."
- REPLACE "#243 fixes this: it checks `specialtarget` and `proto` separately and requires both to match before checking the destination." WITH "#243 requires both `specialtarget` and `proto` to match before checking the destination."
- REPLACE "I tested this on bare-metal Qubes OS 4.3.2. On current main (`80bdb884`), the firewall forwarded UDP to 198.51.100.7:9999 and 198.51.100.7:53, past the drop rule. It also forwarded TCP SYNs to 198.51.100.7:80." WITH "On bare-metal Qubes OS 4.3.2, main (`80bdb884`) forwarded UDP to 198.51.100.7:9999 and 198.51.100.7:53 and TCP SYNs to 198.51.100.7:80 despite `drop`."
- REPLACE "In my test a Python probe sent UDP to the same address and port." WITH "My Python probe sent UDP to the same address and port."
- REPLACE "When a rule has `proto=`, the rule check ignores `specialtarget`:" WITH "With `proto=`, the firewall ignores `specialtarget`:"
- REPLACE "I tested #243 on the same machine and posted the result there: both `proto=udp` and `proto=tcp` allowed only DNS to the Qubes DNS addresses on port 53." WITH "I posted the results in #243: on the same machine, both `proto=udp` and `proto=tcp` allowed only DNS to the Qubes DNS addresses on port 53."
- REPLACE "For traffic between client qubes behind the same Mirage firewall, only the sender's rules apply." WITH "Between client qubes behind the same Mirage firewall, only the sender's rules apply."
- REPLACE "That needs a separate PR because it changes behaviour for users." WITH "That behaviour change needs a separate PR."
- REPLACE "Test results and links to the raw logs:" WITH "Results and raw log links:"

### Reader

1. A DNS rule that specifies a protocol lets a client qube send arbitrary traffic over that protocol. PR #243 fixes that bypass. The issue also raises a separate question about whether the firewall should allow traffic between client qubes by default.

2. Users who explicitly combine `specialtarget=dns` with `proto=udp` or `proto=tcp` can have their firewall policy bypassed by a compromised client qube. The default rules are unaffected. Separately, client qubes behind the same Mirage firewall can communicate under the default `accept` rule, according to the report. That behavior wasn't tested.

3. PR #243 requires both the special target and the protocol to match before checking the destination. The proposed change to traffic between client qubes is left for a separate PR.

4. The current matcher ignores `specialtarget` when `proto` is present. Requiring both to match preserves the DNS restriction while respecting the requested protocol.

5. I'd check that the tests cover both protocols, reject traffic to a non-Qubes DNS address even on port 53, and still allow legitimate DNS queries. I'd also check that rules specifying only one of the two fields retain their existing behavior. I'd discuss the policy for traffic between client qubes separately.

6. I would have skimmed or skipped these sentences:

   > My Python probe sent UDP to the same address and port.

   > The Linux sys-firewall behaves differently.

   > Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.

7. There is no “Testing and verification” section in the rendered text. I'd open “Decisive lines” to check that the captures show the bypass before the fix and that the tests distinguish blocked traffic from successful legitimate DNS queries afterward.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-238/round-4/cut-title.txt` (2 cuts applied, 0 not found in the text).

### Cuts

- DELETE "firewall"
- DELETE "client"

### Reader

1. This is a single title line reporting a medium-severity security bug in `qubes-mirage-firewall` where a DNS-only firewall rule that includes `proto=` lets a qube send traffic to any destination address and port. Because the file contains only that one title line and no body, diff, or explanation, nothing else about the trigger, root cause, or any fix is given.

2. A DNS-only rule that includes `proto=` lets a qube send traffic to any destination address and port instead of being restricted to DNS. That affects any qube configured with such a rule behind `qubes-mirage-firewall` (and users relying on that firewall restriction). Beyond that, key details are not stated: the text does not say what exact `proto=` value or QubesDB rule fields trigger the bug, whether all protocols or only the specified one bypass the restriction, whether IPv4 and IPv6 are both affected, or which versions are affected.

3. Not stated. The text is only a one-line bug title and describes no fix or code change.

4. Not stated.

5. Before merging anything, I would first need the actual PR description, reproducer, and diff, since only a title line is visible here. I would ask what exact rule syntax "a DNS-only rule with `proto=`" refers to (whether it means `specialtarget=dns` combined with a protocol value like UDP, TCP, or ICMP, or an empty `proto=` field) and how `qvm-firewall` or QubesDB produces it. I would check `qubes-mirage-firewall`'s rule parser and packet matcher to see why combining those fields drops the destination and port restrictions, compare the expected behavior with Qubes's Linux `sys-firewall` so we either enforce the DNS resolver address and port bounds for that protocol or fail closed on invalid combinations, and verify both IPv4 and IPv6 paths. I would also look for unit tests covering `specialtarget=dns` alone, with each protocol value, and with empty or malformed `proto=` fields, plus a check that no sibling rule combinations fail open the same way. Finally, I would point out the two stray double spaces in the title (before "rule" and before "qube") and the ambiguous bare `proto=`.

6. None. The file has only one short line and it claims a firewall bypass, so I read all of it rather than skimming or skipping anything, though the two stray double spaces and bare `proto=` made me pause to see if words were missing.

7. There is no "Testing and verification" section present in this file to open, since only the title line is shown. If this were a full PR with that section collapsed, I would open it, because a medium-severity firewall bypass needs concrete proof showing the exact QubesDB or `qvm-firewall` rule, the before-and-after packet behavior, and unit tests for the parser and matcher.
