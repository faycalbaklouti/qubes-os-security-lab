# Council RESUBMIT-V3-core-admin-5-PR-1011-body, round 3 (prose, QubesOS/qubes-core-admin), author claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-r3.md: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 40 s |
| reader body-r3.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 38 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-r3.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-5-PR-1011-body/round-3/cut-body-r3.md` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Starting a second qube with the same IP on the same net qube replaces the first qube's firewall rules for that IP. The net qube stores rules by IP in QubesDB." WITH "The net qube stores firewall rules by IP in QubesDB, so starting a second qube there with the same IP replaces the first qube's rules for that address."
- DELETE "Halted qubes may still share an address."
- REPLACE "This also blocks a second disposable with the same manually set IP while the first runs, including preloaded disposable refills." WITH "This also blocks concurrent disposables with the same manually set IP, including preloaded disposable refills."
- REPLACE "With the signed package, the clone starts alongside the original and changes the shared IP's rule to `accept`, and with the fix the start is refused and the rule stays `drop`." WITH "With the signed package, the clone starts alongside the original and changes the shared IP's rule to `accept`. With the fix, the start fails and the rule stays `drop`."

### Reader

1. Two qubes sharing an IP on the same net qube can overwrite each other's firewall rules. This change makes qubesd reject the second qube's startup when it detects the conflict.

2. Starting a second qube replaces the first qube's firewall rules for that IP. Users who run a clone alongside its original can hit this because cloning typically preserves a manually assigned IP.

3. At startup, qubesd checks for a matching IPv4 or IPv6 address on another non-halted qube using the same net qube. It refuses the start and reports which net qube has the conflict. This includes disposable refills.

4. The net qube stores firewall rules by IP, so preventing duplicate addresses there avoids the overwrite. Why the check runs only at startup is not stated.

5. Can simultaneous starts be serialized, or is the remaining race acceptable? What happens when a preloaded disposable refill fails repeatedly because its IP is taken? I'd also check that identical addresses on different net qubes still work.

6. I would have skimmed: “Written with AI assistance: AI models found the bug, wrote the patch and this text and ran the tests on a bare-metal Qubes OS 4.3.2 machine, with no check by hand.”

7. Yes. I'd want to see that the first qube's firewall rules survive the rejected start, that IPv6 conflicts are covered, and that the second qube starts normally once the first shuts down.
