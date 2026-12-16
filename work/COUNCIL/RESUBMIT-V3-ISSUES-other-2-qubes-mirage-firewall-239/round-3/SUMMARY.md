# Council RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239, round 3 (prose, mirage/qubes-mirage-firewall), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut title.txt: openai/gpt-6.3-astra | 1 cuts applied, 0 not found | - | - | 29 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |
| cut body.md: openai/gpt-6.3-astra | 8 cuts applied, 0 not found | - | - | 30 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 29 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239/round-3/cut-title.txt` (1 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "when it can't resolve the name" WITH "when the DNS lookup fails"

### Reader

1. The Mirage firewall skips a rule that blocks a destination by hostname if DNS resolution fails. The title flags this as a low-priority security issue.

2. Users relying on `drop dsthost=` rules lose that protection when the lookup fails. Whether the firewall then allows the traffic is not stated.

3. Not stated.

4. Not stated.

5. I'd ask which DNS failures trigger this, whether a later rule actually permits the blocked traffic, and how the proposed fix handles DNS recovery.

6. None. I read the whole title.

7. Yes. I'd want to see whether traffic actually gets through during a lookup failure and whether the fix restores the intended behavior. No such section is visible in the supplied text.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-other-2-qubes-mirage-firewall-239/round-3/cut-body.md` (8 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The affected rules are `drop dsthost=<name>` followed by `accept`, when the firewall fails to resolve the name." WITH "This happens when `drop dsthost=<name>` precedes `accept` and the firewall can't resolve the name."
- REPLACE "I tested this on bare-metal Qubes OS 4.3.2: main (`80bdb884`) let TCP SYNs to the blocked address through" WITH "On bare-metal Qubes OS 4.3.2, main (`80bdb884`) let TCP SYNs to the blocked address through"
- REPLACE "A failed lookup skips the `drop dsthost=` rule, so the next `accept` lets the packet through. This includes timeouts in the normal setup." WITH "A failed lookup, including a timeout in the normal setup, skips the `drop dsthost=` rule. The next `accept` lets the packet through."
- REPLACE "A harness using the real mirage-nat 3.1.0 confirmed the port collision and where the late reply goes." WITH "A harness using mirage-nat 3.1.0 confirmed the port collision and late reply delivery."
- REPLACE "The resolver part follows from the code. I didn't reproduce it live." WITH "I inferred the resolver behaviour from the code and didn't reproduce it live."
- REPLACE "This issue stays open for point 3, which #244 doesn't cover." WITH "This issue stays open for point 3."
- REPLACE "On affected builds, allow lists (`accept dsthost=<name>`, then `drop`) fail closed: the final `drop` blocks traffic when the unresolved accept rule is skipped." WITH "On affected builds, allow lists (`accept dsthost=<name>`, then `drop`) fail closed: the final `drop` blocks traffic if the lookup fails."
- REPLACE "To reproduce point 2 on main in the normal setup, take a test client qube behind the Mirage firewall as `<client>` and run in dom0:" WITH "To reproduce point 2 on main in the normal setup, run in dom0 with `<client>` a test qube behind the Mirage firewall:"

### Reader

1. The Mirage firewall can let traffic through when it fails to resolve a hostname in a deny rule. PR #244 addresses that and a DNS failure behind OpenBSD-like net qubes. The remaining issue is a rare DNS port collision between the firewall and a client.

2. A compromised client can bypass a hostname deny rule followed by an unconditional `accept` when DNS fails. Behind an OpenBSD-like net qube, hostname lookups always fail, so hostname allow rules also block legitimate traffic. Separately, a client can receive a late DNS reply intended for the firewall.

3. PR #244 restores DNS resolution through the gateway and makes unresolved hostname deny rules drop the packet. No fix is described for the port collision.

4. Dropping the packet prevents a failed lookup from bypassing the deny rule. Why the gateway is the right DNS path is not stated.

5. I'd check whether a failed lookup blocks unrelated destinations, how quickly normal filtering resumes when DNS recovers, and whether the port collision can be reproduced on a running firewall. I'd also ask whether point 3 should have its own issue now that #244 addresses the first two.

6. I would have skimmed these sentences:
   - “A failed lookup, including a timeout in the normal setup, skips the `drop dsthost=` rule.”
   - “The next `accept` lets the packet through.”
   - “I posted my Qubes OS 4.3.2 test results there.”
   - “Written with AI assistance: AI models found these bugs, ran the tests on Qubes OS 4.3.2 and wrote this text, without a manual re-run.”

7. There is no “Testing and verification” fold in the rendered text. I'd open “Decisive lines” and follow the proof link for point 3, since that's the remaining issue and the resolver behaviour is still inferred.
