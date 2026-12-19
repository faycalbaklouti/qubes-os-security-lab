# Council DOCS-REFRESH-20261219-2128, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 14 cuts applied, 0 not found | - | - | 44 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261219-2128/round-1/cut-docs.patch` (14 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "New Arch Linux template builds no longer contain the pacman master secret key, because marmarek merged our fix" WITH "New Arch Linux template builds omit the pacman master secret key after marmarek merged our fix"
- REPLACE "No template built with it is published yet, so templates installed from the current packages still need the re-key steps in" WITH "No fixed template has been published, so even new installs need the re-key steps in"
- REPLACE "The firewall page on doc.qubes-os.org now limits the policy rules of its single-port recipe to port 444, for R4.3 and for the latest version." WITH "The single-port firewall recipe on doc.qubes-os.org now restricts its policy rules to port 444 in R4.3 and the latest version."
- REPLACE "The Arch Linux template key is filed as [#11350][i11350], with tested re-keying commands in its first comment, and with the PGP-signed pull requests" WITH "[#11350][i11350] covers the Arch Linux template key. Its first comment has tested re-keying commands. The PGP-signed fixes are"
- REPLACE "No template built with it is published yet: the R4.3 `templates-community-testing` repository still has `4.3.0-202608190001` as its newest Arch Linux template." WITH "No fixed template has been published. The latest Arch Linux template in R4.3 `templates-community-testing` is still `4.3.0-202608190001`."
- DELETE "`#11350` is still open."
- REPLACE "_Fix for new builds merged, no fixed template published yet; a self-check and keyring steps exist._" WITH "_Fix for new builds merged, no fixed template published yet._"
- REPLACE "This page lists the confirmed security findings of this audit that are not fixed upstream yet, highest priority first, with what each project has done about them." WITH "Unfixed security findings from this audit appear first, by priority, with each project's response."
- REPLACE "The `qubes.ConnectTCP` examples in the documentation allow every port." WITH "The documented `qubes.ConnectTCP` examples allowed every port."
- REPLACE "doc.qubes-os.org shows the fixed rules for R4.3 and for the latest version." WITH "doc.qubes-os.org shows the fixed rules for R4.3 and the latest version."
- REPLACE "The fix for installed templates is open, and he requested changes on it the same day." WITH "He requested changes to the still-open fix for installed templates that day."
- REPLACE "The revision has its own record, which the pull request now links:" WITH "The pull request links the revision's record:"
- REPLACE "The status is as of 19 December 2026. The two pull requests were opened on 14 December 2026 and revised on 15 December." WITH "Status as of 19 December 2026. Both pull requests opened on 14 December and were revised on 15 December."
- REPLACE "The first versions of the two pull requests linked" WITH "The original pull requests linked"

### Reader

1. This updates the audit tracker after two upstream fixes on 19 December. The Arch Linux template builder fix has merged but hasn't reached users, while the corrected firewall examples are already published.

2. Users of the published Arch Linux templates still have a shared pacman master secret key, even on fresh installs. Anyone with the public RPM can sign packages those templates trust. Users who followed the old single-port firewall recipe allowed access to every listening TCP port in the target qube instead of just port 444.

3. It updates the README, advisory, workaround, upstream status and proof pages. It tells Arch users to rotate their keys even on new installs, records the outstanding review of the upgrade fix, and moves the firewall documentation finding into the fixed category.

4. Merging the builder fix doesn't protect anyone using the published templates. The firewall documentation is already corrected on both published branches, even though GitHub shows the PR as closed rather than merged.

5. I'd check the published Arch template versions, the status of both Arch PRs, and the firewall examples on both documentation branches. I'd also reconcile the advisory's “Not under Qubes” with the README's bare-metal test, and the definition of “Fixed upstream” with a published documentation fix. Does the corrected recipe also resolve the third example's rule-ordering problem?

6. I would have skipped these sentences:

   - “On 16 December DemiMarie asked on `#712` whether it should also import a revocation for the published keys, and the audit answered the same day.”
   - “All three were open on 17 December 2026.”
   - “Why `--gpgdir`? The intention is to adjust keyring that pacman will use, regardless of its location, no?” (after its first occurrence)
   - “GitHub was checked again at 20:30 UTC and on 19 December at 02:52, 09:13, 15:30 and 21:37 UTC.”
   - “Its first commit had the tree `6b9b9420` tested here.”
   - “A revision on 15 December replaced that commit, and the head is now `d7a88f06`.”
   - “Both pull requests opened on 14 December and were revised on 15 December.”
   - “The first versions of the two pull requests linked QubesOS__qubes-doc__connecttcp-single-port and QubesOS__qubes-doc__emergency-restore-verify-first.”

7. No such section is visible. For this documentation update, I'd follow the upstream and publication links rather than reopen the original reproduction logs. The question is which fixes users can get today.
