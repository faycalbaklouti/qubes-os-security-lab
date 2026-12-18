# Council DOCS-ADV-01-A2, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 34 cuts applied, 0 not found | - | - | 104 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 74 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-ADV-01-A2/round-1/cut-docs.patch` (34 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This page is not an official Qubes Security Bulletin or Xen Security Advisory, and neither is any other advisory in this repository." WITH "No advisory in this repository is an official Qubes Security Bulletin or Xen Security Advisory."
- REPLACE "This page is not an official Qubes Security Bulletin, and neither is any other advisory in this repository." WITH "No advisory in this repository is an official Qubes Security Bulletin."
- REPLACE "This page does not claim that code execution is impossible. It only states that no way to reach it was identified or demonstrated." WITH "No way to execute code was identified or demonstrated, but that doesn't rule it out."
- REPLACE "This read-only check in dom0 does not trigger the bug and changes nothing:" WITH "This read-only check in dom0 does not trigger the bug:"
- REPLACE "It is for source trees up to `v4.3.18` (`<= v4.3.18`)." WITH "It is for source trees up to and including `v4.3.18`."
- REPLACE "The patch exists for `main` and for `release4.3`:" WITH "Patches for `main` and `release4.3`:"
- REPLACE "The standalone patch exists for `main` and for `release4.3`:" WITH "Standalone patches for `main` and `release4.3`:"
- DELETE "Nothing warns you."
- DELETE "There were two series of runs."
- DELETE "Three binaries were tested:"
- DELETE "The qube read in one of two modes."
- DELETE "There were four scenarios:"
- REPLACE "The next two tables compare stock `v4.3.20` with the same version plus the minimal patch `01`, the change of the pull request." WITH "Both tables compare stock `v4.3.20` with that version plus the pull request's minimal patch `01`."
- REPLACE "The first table gives two latencies: until the detach was handled, and until `/audio-input/<vm>=0`." WITH "Latencies: time to handle the detach and time to `/audio-input/<vm>=0`."
- REPLACE "The second table says whether the PipeWire capture was active 3 s after the detach, and how many unauthorized frames were delivered after the detach." WITH "Each cell shows whether PipeWire was capturing 3 s after detach and how many unauthorized frames arrived after detach."
- REPLACE "After the last commit the tree is the same as that of the single commit `31f2251218f7`, so the code that `qubesd` runs is unchanged." WITH "The final tree is identical to that of `31f2251218f7`."
- REPLACE "This read-only check runs inside `sys-firewall` or `sys-net`. It does not trigger any bug or modify anything:" WITH "This read-only check inside `sys-firewall` or `sys-net` triggers no bug:"
- DELETE "The comments in the block say the same with the labels of this audit."
- REPLACE "These things were not shown:" WITH "Not demonstrated:"
- REPLACE "In that state, counted on screenshots of the screen:" WITH "In that state, measured from screenshots:"
- REPLACE "This folder lists the active reports about Qubes isolation, most important first." WITH "These reports are still active."
- REPLACE "The table also says which live tests on Qubes OS 4.3.2 needed help from the lab." WITH "The table identifies assisted live tests on Qubes OS 4.3.2."
- REPLACE "The last column gives the state of the fix on 18 December 2026. The sections below the table give the traces, the upstream state and the fix for each report." WITH "Fix status is as of 18 December 2026. Each report below includes traces, upstream status and the fix."
- REPLACE "The table below lists the four bulletins of the Qubes Security Team that cover active reports of this audit." WITH "Four Qubes Security Team bulletins cover active reports in this audit."
- REPLACE "The page for QSB-127 keeps its path in folder `02`. That keeps links stable, and this repository showed that bug only in a test harness, not live." WITH "The QSB-127 page stays in folder `02` to preserve links and because this audit showed the bug only in a test harness, not live."
- REPLACE "To run the proof from a clone of this repository:" WITH "Run the proof from a repository clone:"
- DELETE "There is a related case."
- DELETE "The results below distinguish live captures, a model in Linux network namespaces, and source reading."
- DELETE "The number after each is its view count."
- REPLACE "These commands are a safe, read-only self-check. Run them inside a VPN or proxy qube that you created." WITH "Run this read-only check inside a VPN or proxy qube you created."
- DELETE "The review of the patch is limited."
- REPLACE "These tests are still missing:" WITH "Tests still needed:"
- REPLACE "They do not cover the default networking of Qubes OS. They do not cover `sys-whonix` either." WITH "They cover neither default Qubes OS networking nor `sys-whonix`."
- DELETE "The page records one template difference as well."

### Reader

1. **What is this about?**

This rewrites the Qubes OS security advisories and community VPN guide audits so readers can see what went wrong, whether they're affected and what to do about it. It also explains which findings have official fixes and which claims the tests actually support.

2. **What goes wrong today, and for whom?**

Qubes users can lose protections they rely on, including firewall restrictions, microphone isolation and window identification. Users who set up VPN qubes from community guides can also send traffic outside the tunnel without realizing it. Some of these problems already have official fixes.

3. **What does the change do?**

It reorganizes 14 Markdown files, puts practical advice near the top, updates fix availability and distinguishes live observations from assisted tests, models and source analysis. It changes documentation, not Qubes itself.

4. **Why this approach?**

Readers need to know whether to install an update, apply a workaround or check their configuration before reading the technical analysis. Separating demonstrated effects from possible consequences also makes the severity claims easier to judge.

5. **What would you check or ask before merging?**

- The QSB-132 advisory recommends 4.3.21, but its “Am I affected?” example still says no released version has a fix as of 8 December. Can that example reflect the current recommendation?
- Do the package versions, repository availability and restart instructions agree with the linked bulletins?
- Do the indexes and individual reports agree about which results required lab assistance?
- Do the relative links, tables and collapsed sections render correctly on GitHub?

6. **Which sentences would you skim or skip?**

I would skip these on repeated appearances or when looking for the affected versions and workaround:

> This page is not an official Qubes Security Bulletin, and neither is any other advisory in this repository.

> The attacker controls only the qube.

> The firewall is enforced outside the qube, in its net qube (`sys-firewall` by default), with rules that you set in dom0.

> This audit used third-party AI services.

> Material shared with them and published here cannot be treated as confidential.

> Models used: finding and verification by one Claude model and one Gemini model, one as hunter and one as verifier.

> The ledger does not record which model did which step.

> The agents of this audit never post on the forum ([upstream status][upstream]).

7. **Would you open “Testing and verification”? Why or why not?**

There is no section with that title in the supplied text. I would open the evidence sections for the claims that depend on lab assistance or distinguish a proposed patch from an official fix. I would leave the detailed source walkthroughs collapsed unless I needed to resolve a discrepancy.
