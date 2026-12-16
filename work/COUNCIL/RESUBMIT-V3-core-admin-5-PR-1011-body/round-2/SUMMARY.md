# Council RESUBMIT-V3-core-admin-5-PR-1011-body, round 2 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r2.md: openai/gpt-6.3-astra | 5 cuts applied, 0 not found | - | - | 29 s |
| reader body-r2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1011-body/round-2/cut-body-r2.md` (5 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Starting a second qube with the same IP on the same net qube replaces the first qube's firewall rules for that address." WITH "Starting a second qube with the same IP on the same net qube replaces the first qube's firewall rules for that IP."
- DELETE "Halted qubes may still share an address."
- REPLACE "The check runs only at start. Simultaneous starts can both pass, and later changes to a running qube's IP or net qube go unchecked." WITH "The check runs only at start: simultaneous starts can both pass, and later IP or net qube changes go unchecked."
- REPLACE "With the signed package, the clone starts alongside the original and replaces the shared address's firewall rule with `accept`, and with the change the start is refused and the rule stays `drop`." WITH "With the signed package, the clone starts alongside the original and changes the shared IP's rule to `accept`. With the fix, the start is refused and the rule stays `drop`."
- REPLACE "The clone starts once the original halts, and both can run together if the clone has an automatic IP or uses the same IP on another net qube." WITH "The clone starts once the original halts. Both can run together with an automatic IP on the clone or the same IP on another net qube."

### Reader

1. Two qubes sharing an IP on the same net qube can overwrite each other's firewall rules. This PR rejects the second start when it detects the conflict, but doesn't prevent all ways of creating one.

2. Starting the second qube replaces the first qube's firewall rules with the second's. Users who run a clone alongside its original can hit this because cloning typically preserves a manually set IP.

3. `qubesd` refuses to start a qube if another non-halted qube on the same net qube has a matching IPv4 or IPv6 address. This also applies to disposable starts and preload refills.

4. The net qube stores firewall rules by IP, so it can't keep separate rules for two qubes sharing that address. The text doesn't explain why the check runs only at startup.

5. I'd check whether simultaneous starts are common during autostart or disposable preloading, what happens when a preload refill is refused, and whether the same IP still works on different net qubes. I'd also ask whether the remaining conflict paths warrant a follow-up.

6. I would have skimmed these sentences:
   - “The error is "IP address already in use on <net qube>".”
   - “Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.”

7. Yes. I'd want to see that the first qube's firewall rules remain intact after the rejected start, and whether the tests cover IPv6 and disposable preload refills.
