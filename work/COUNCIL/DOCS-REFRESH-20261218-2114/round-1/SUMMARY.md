# Council DOCS-REFRESH-20261218-2114, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 53 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 32 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261218-2114/round-1/cut-docs.patch` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A Qubes-Whonix user wrote in the Whonix forum, and on 18 December in the Qubes forum thread of this audit, that" WITH "A Qubes-Whonix user reported in the Whonix forum and, on 18 December, in this audit's Qubes forum thread that"
- DELETE "The audit tried to reproduce it."
- REPLACE "In 116 browser starts on one bare-metal Qubes OS 4.3.2 machine with the reporter's versions, and 20 more on a second machine, no browser froze." WITH "Tor Browser never froze in 116 starts on a bare-metal Qubes OS 4.3.2 machine with the reporter's versions or 20 on a second machine."
- REPLACE "So the cause and the responsible project remain unknown, and nothing went upstream." WITH "The cause and responsible project remain unknown. Nothing went upstream."
- REPLACE "a capture kit that gets the stack of a frozen browser without ptrace, which Whonix blocks" WITH "a kit to capture a frozen browser's stack without ptrace, which Whonix blocks"
- REPLACE "On 18 December DemiMarie wrote on it:" WITH "On 18 December DemiMarie wrote:"
- REPLACE "A Kicksecure developer fixed both parts on their own branch: `64790b14` stops an action from inheriting the previous action's `StreamStdin`, and `b147e2b7` makes a second `StreamStdin` key in one action an error." WITH "On a Kicksecure developer's branch, `64790b14` stops actions from inheriting the previous action's `StreamStdin`. `b147e2b7` rejects a second `StreamStdin` key in the same action."
- REPLACE "was closed without merge on 14 December, because that developer already had the same change on their branch" WITH "closed unmerged on 14 December because the developer already had the same change on that branch"
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "This audit's confirmed security findings still unfixed upstream appear here in priority order, highest first, with each project's response."
- REPLACE "Our revision and answer went out on 16 December." WITH "We revised the PR and replied on 16 December."

### Reader

1. This updates the audit’s public record for 18 December. It documents an unsuccessful attempt to reproduce a Tor Browser freeze and the latest upstream responses to the split-ssh and privleap findings.

2. A Qubes-Whonix user reports that Tor Browser 16.0.4 sometimes starts frozen in a preloaded Whonix-Workstation disposable. Fedora split-ssh vaults can load keys without their configured limits. In privleap, one action can inherit the previous action’s `StreamStdin` setting.

3. The documentation links the browser test records and capture kit, records DemiMarie’s suggestion to switch split-ssh to Python, and notes that the privleap issue was closed although both fixes remain on a developer’s branch. It also records the time of the second GitHub check.

4. The browser freeze didn’t occur in 136 starts across two machines, so the audit leaves the cause open and provides a way to collect evidence if it happens again. The privleap update distinguishes closing the issue from merging the fix.

5. I’d check that the linked records support both browser test counts and the claim that the first machine matched the reporter’s versions. I’d also ask what supports “None of it is a security issue” when the cause remains unknown. For privleap, I’d confirm that both commits are still absent from `master` and that the upstream status page counts the finding accordingly.

6. I skimmed these sentences:

   > Nothing went upstream.

   > The fixed findings follow at the end.

   > Our revision and answer went out on 16 December.

   > Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra, the upstream row of 18 December by Claude Fable 5.1, reviewed by GPT 6.3 Astra.

   > Models used: finding, patches and their review not recorded on this page, text by Claude Opus 5.5, the privleap row of 18 December by Claude Fable 5.1, reviewed by GPT 6.3 Astra.

   > Written with AI assistance: Claude Opus 5.5 ran the checks above and wrote this page, Claude Fable 5.1 added the 20:30 UTC GitHub check, and GPT 6.3 Astra reviewed both, with no check by hand.

7. There’s no “Testing and verification” section in the supplied text. I’d open the linked browser test records to see how closely the runs matched the reported conditions, since the freeze is intermittent.
