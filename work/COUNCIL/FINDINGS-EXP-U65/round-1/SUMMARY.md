# Council FINDINGS-EXP-U65, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 18 cuts applied, 0 not found | - | - | 48 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 61 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/FINDINGS-EXP-U65/round-1/cut-docs.patch` (18 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "The second run rated it `sec:mid` and widened the trigger. The first run had proposed `sec:low`; the second run's rating stands." WITH "The second run widened the trigger and raised the rating from `sec:low` to `sec:mid`."
- REPLACE "See the [proof][proof] for the logs, scripts and screenshots, and the [audit notes][notes] for the rest of this audit." WITH "See the [proof][proof] for logs, scripts and screenshots, and the [audit notes][notes] for other findings."
- REPLACE "No fix exists, and none was written." WITH "No fix exists."
- REPLACE "Three small behaviours without security impact are noted below." WITH "Three other observations had no security impact."
- DELETE "None of the three has a security impact."
- DELETE "The refused paste stays refused."
- DELETE "The late drawing only delays when an unfocused prompt appears."
- REPLACE "## Corrections made by the second run" WITH "## Corrections from the second run"
- REPLACE "Where the two runs differ, the second run stands." WITH "The second run takes precedence."
- REPLACE "## What was audited, and how" WITH "## Test environment and scope"
- REPLACE "The [advisory][adv] explains the impact and the workarounds, and the [audit notes][notes] list every result of this audit." WITH "The [advisory][adv] covers impact and workarounds. The [audit notes][notes] list all results."
- REPLACE "The same run as a [10-second video](media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm) (WebM, it downloads from the repository)." WITH "[10-second video of the same run](media/qrexec-prompt-hidden-after-answered-prompt-kde-plasma.webm) (WebM download)."
- REPLACE "There is no GPU, so KWin composites with llvmpipe." WITH "Without a GPU, KWin uses llvmpipe for compositing."
- REPLACE "Each run folder holds these files:" WITH "Files in each run folder:"
- REPLACE "the plan of the run" WITH "the run plan"
- REPLACE "the log of the test client" WITH "the test client's log"
- REPLACE "The second run used another test system with the same versions, in a virtual machine on another host." WITH "The second run used the same versions in a VM on another host."
- DELETE "Its files are in `recheck/`."

### Reader

1. This documents a security issue affecting Qubes OS users who run KDE Plasma on X11 in dom0. A qube can obscure a confirmation dialog while it retains keyboard focus, so the user can approve a request without seeing it. The documents also report the results of a broader KDE desktop audit.

2. Users can unintentionally authorize a cross-qube operation when they press Enter. The affected configuration requires KDE Plasma on X11, a policy that preselects a target and permission for the calling qube to display popups. The demonstrated consequence was a file arriving in `vault` from `untrusted`.

3. The change adds an advisory, audit notes and a proof page with supporting evidence. It describes how to check whether a system is affected, lists workarounds and distinguishes tested behavior from untested cases. It includes no software fix.

4. The existing upstream feature request #6768 covers the general problem of qube windows obscuring trusted windows. The authors document this particular case rather than file a duplicate. They rate it medium because KDE is optional and the outcome requires both a matching policy and user input.

5. I'd ask for clarification on four points before merging:

   - The audit says “confirmed by both runs,” but the second run explicitly didn't repeat the prompt trials. Which conclusions did it independently confirm?
   - The workaround section says “Any one of these stops it,” although the third workaround wasn't tested with a real prompt. Can the wording reflect that distinction?
   - The opening paragraph describes prompts following an answered prompt generally, but the evidence distinguishes approvals from denials. Can the opening make that distinction too?
   - The proof page refers to ten approved runs, while its table also records an approved visible prompt. Can it consistently distinguish hidden approvals from the successful control?

6. I would have skimmed or skipped these sentences because they repeat earlier material or describe the review history:

   - “That defeats the prompt, which is how dom0 asks the user whether one qube may use a service in another.”
   - “The second run widened the trigger and raised the rating from `sec:low` to `sec:mid`.”
   - “The second run takes precedence.”
   - “The second found two more sources.”
   - “The other checks in this folder found nothing to report.”
   - “The second run showed why from the X11 window tree.”
   - “Where the two runs differ, the second run stands.”
   - “The audit notes list its corrections.”
   - “These have no security impact.”

7. Yes. I'd want to see the evidence distinguishing an unintended approval from an ordinary approval and understand which workarounds were tested. There is no collapsed “Testing and verification” section in the supplied text, so I'd open the linked proof page instead.
