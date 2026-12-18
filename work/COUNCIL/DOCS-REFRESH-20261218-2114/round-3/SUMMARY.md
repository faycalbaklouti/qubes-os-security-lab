# Council DOCS-REFRESH-20261218-2114, round 3 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 31 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-2114/round-3/cut-docs.patch` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "a kit to capture the stack of a frozen browser" WITH "a kit to capture a frozen browser's stack"
- REPLACE "On 18 December DemiMarie wrote on it:" WITH "On 18 December DemiMarie wrote:"
- REPLACE "the mail of this audit and the code of the projects" WITH "the audit's mail and the projects' code"
- REPLACE "The fixed findings follow at the end." WITH "Fixed findings come last."

### Reader

1. **What is this about?** The 18 December audit update records an unsuccessful attempt to reproduce a Tor Browser freeze in preloaded Whonix disposables. It also updates the upstream status of split-ssh and privleap fixes.

2. **What goes wrong today, and for whom?** A Qubes-Whonix user sometimes gets a frozen Tor Browser 16.0.4 at startup. Fedora split-ssh vault users can have keys loaded without their configured restrictions. In privleap, one action can inherit another's `StreamStdin` setting, and duplicate settings are accepted. The privleap fixes aren't on `master` yet.

3. **What does the change do?** It links the freeze investigation, capture kit and two test records, reports DemiMarie's suggestion to switch split-ssh to Python, and records the closure of the privleap issue and the two commits that address it. It also records a second GitHub check at 20:30 UTC.

4. **Why this approach?** The freeze didn't occur in 136 starts across two machines, so the audit provides a way to collect evidence when it happens and leaves responsibility open. The privleap entry distinguishes issue closure from a fix reaching the default branch. The reason for preferring Python isn't stated.

5. **What would you check or ask before merging?** I'd check that both test records support the reported counts and explain how a freeze was detected. I'd ask what supports the categorical statement that the freeze isn't a security issue when its cause remains unknown. I'd also check that the privleap commits are reachable from the linked issue and that the 20:30 check covered all the GitHub entries whose dates advanced.

6. **Which sentences would I have skipped?**
   - “Nothing went upstream.”
   - “The fixed findings follow at the end.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra, the upstream row of 18 December by Claude Fable 5.1, reviewed by GPT 6.3 Astra.”
   - “Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5, the privleap row of 18 December by Claude Fable 5.1, reviewed by GPT 6.3 Astra.”
   - “Written with AI assistance: Claude Opus 5.5 ran the checks above and wrote this page, Claude Fable 5.1 added the 20:30 UTC GitHub check, and GPT 6.3 Astra reviewed both, with no check by hand.”

7. **Would I open “Testing and verification”?** No such section appears in the supplied text. I'd open the linked freeze investigation to see how closely the test matched the reporter's setup and what counted as a successful start.
