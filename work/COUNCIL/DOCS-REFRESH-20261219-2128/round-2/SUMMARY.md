# Council DOCS-REFRESH-20261219-2128, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 41 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 66 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261219-2128/round-2/cut-docs.patch` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "New Arch Linux template builds no longer contain the pacman master secret key, because marmarek merged our fix" WITH "New Arch Linux template builds now omit the pacman master secret key because marmarek merged our fix"
- REPLACE "On the fix for installed templates, [qubes-core-agent-linux#712][pr-qubes-core-agent-linux-712], he requested changes:" WITH "He requested changes to [qubes-core-agent-linux#712][pr-qubes-core-agent-linux-712], the fix for installed templates:"
- REPLACE "On 12 December 2026 also the published R4.3 template on bare-metal Qubes OS 4.3.2 ([record][r11350])." WITH "The published R4.3 template on bare-metal Qubes OS 4.3.2 ([12 December 2026][r11350])."
- REPLACE "[`qubes-builder-archlinux#83`][pr83] was merged on 19 December 2026" WITH "[`qubes-builder-archlinux#83`][pr83] merged on 19 December 2026"
- REPLACE "On 19 December marmarek merged `#83`, so new template builds leave the key out." WITH "On 19 December marmarek merged `#83`, so new builds omit the key."
- REPLACE "The same day he requested changes on `#712`:" WITH "That day he requested changes to `#712`:"
- REPLACE "On 19 December marmarek merged the builder fix, so new template builds leave the key out." WITH "On 19 December marmarek merged the builder fix, so new templates omit the key."
- REPLACE "The same day he requested changes on the fix for installed templates:" WITH "That day he requested changes to the fix for installed templates:"
- REPLACE "maiska merged the fix by hand on 19 December into `main` and the R4.3 branch, so GitHub shows the pull request as closed." WITH "On 19 December maiska merged the fix by hand into `main` and `r4.3`, so GitHub lists the pull request as closed."
- REPLACE "On 19 December 2026 marmarek merged the fix that keeps the key out of new template builds, but no template built with it is published yet." WITH "On 19 December 2026 marmarek merged the fix that omits the key from new builds, but no template with the fix is out yet."

### Reader

1. **What is this about?**

   The audit tracker updates two findings as of 19 December 2026. The Arch Linux template builder fix has merged but hasn't reached users, while the corrected single-port firewall instructions are already published.

2. **What goes wrong today, and for whom?**

   Arch Linux template users, including new installations, still receive a public template containing a secret key that can sign packages their package manager trusts. No remote compromise was demonstrated. Users who copied the old firewall recipe allowed connections to every listening localhost TCP port in the target qube instead of just port 444.

3. **What does the change do?**

   It updates the README, advisories, workarounds and proof records. It distinguishes the merged Arch builder fix from the installed-template fix still under review, links the bare-metal Qubes test and tells new installations to rotate their keys too. It moves the firewall documentation finding from unanswered to fixed, bringing the fixed count to 13 out of 104.

4. **Why this approach?**

   A merged builder fix doesn't protect users until a corrected template is published. The documentation correction needs no package release because both published versions already show the corrected rules. The manual merge also explains why GitHub shows the documentation PR as closed rather than merged.

5. **What would you check or ask before merging?**

   - Does the repository establish that no fixed template was *built*, or only that none was *published*? The README makes both claims, and the proof describes a successful test build.
   - Do the latest template listings, the two Arch PRs and both published firewall pages support the reported status?
   - Does the new proof link resolve to the 12 December bare-metal test?
   - Should the firewall finding use past tense under “Fixed upstream” and tell readers that previously copied rules still need correcting?
   - Should the definition of “Fixed upstream” explicitly include published documentation?

6. **Which sentences would I skip?**

   - “All three were open on 17 December 2026.”
   - “On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?” (After the first occurrence.)
   - “GitHub was checked again at 20:30 UTC and on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC.”
   - “The two pull requests were opened on 14 December 2026 and revised on 15 December.”

7. **Would I open “Testing and verification”?**

   Yes, although no such section is visible here. I'd want to see the repository listing that establishes the publication status and the checks of both published firewall pages. Those are the facts that determine whether the new advice and classification are correct.
