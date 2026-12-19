# Council DOCS-REFRESH-20261219-0317, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 13 cuts applied, 1 not found | - | - | 53 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 39 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261219-0317/round-1/cut-docs.patch` (13 cuts applied, 1 not found in the text).

### Cuts

- REPLACE "No R4.3 package has them yet: the newest client in the R4.3 repositories is still 4.3.36, which predates them." WITH "No R4.3 package has them yet. The latest R4.3 client, 4.3.36, predates the fixes."
- REPLACE "`qvm-template` now refuses any package that holds something other than regular files and directories" WITH "`qvm-template` now accepts only packages containing regular files and directories exclusively"
- REPLACE "A backup restore that can't extract an archive now exits with an error instead of reporting success." WITH "A restore now reports an error instead of success when archive extraction fails."
- REPLACE "`qvm-remove` of two qubes, the second still in use, reports where it is used instead of crashing." WITH "When removing two qubes, `qvm-remove` reports where the second is in use instead of crashing."
- REPLACE "The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026." WITH "All four pull requests have signed commits that GitHub marked verified on 15 December 2026."
- REPLACE "One part is fixed by a pull request merged on 19 December 2026. The rest was not sent." WITH "One fix merged on 19 December 2026. The rest was not sent."
- DELETE "One part is fixed upstream."
- REPLACE "A restore now exits with an error when an archive fails to extract or the process that imports its data fails." WITH "A restore now exits with an error if archive extraction or the data import process fails."
- REPLACE "The pull request reports a live test of that revision on Qubes OS 4.3.2 with Fedora 44 and Debian 13 vaults" WITH "The pull request reports live tests on Qubes OS 4.3.2 with Fedora 44 and Debian 13 vaults"
- REPLACE "The fix is merged but no release has it yet." WITH "No release includes the fix yet."
- REPLACE "Reported, and no maintainer has answered yet. Labels and other triage don't count as an answer." WITH "Reported without a maintainer reply. Labels and other triage don't count as replies."
- REPLACE "That night our revision moved the key loading into one Python program, and we answered her." WITH "That night we moved key loading into one Python program and replied."
- REPLACE "marmarek queued the client fix for an openQA test run on 18 December (label openqa-pending)." WITH "marmarek queued the client fix for openQA on 18 December (label openqa-pending)."

### Reader

1. This updates the audit’s documentation after five `qubes-core-admin-client` fixes merged on 19 December 2026. It distinguishes fixes merged into the R4.4 development branch from fixes available to R4.3 users and corrects which backup restore problems remain open.

2. R4.3 users still lack the five fixes. The existing documentation also points readers to a merged backup restore PR for problems it no longer addresses, including missing archives and excessive scrypt costs. Fedora split-ssh users can still have keys loaded without their restrictions.

3. It updates the README, advisories, workarounds, upstream status tables and proof references. It records the five merges, explains why the protected-tag PR was closed, documents the revised split-ssh behavior and separates the remaining backup restore issues from the merged fix.

4. The distinction between merged and released fixes tells users whether updating will actually protect them. The dated proof references also distinguish what earlier revisions demonstrated from what ultimately merged.

5. I would check three things before merging:
   - Does the final version of #545 still detect failed volume imports? Advisory 12 says it does, but the other pages describe the merged fix as covering only inner `tar` errors. The coverage table still cites the earlier revision’s results.
   - Does the R4.3 package record support the statements about which fixes users can install?
   - In `UPSTREAM-STATUS.md`, what does “The same takeover through qubes-ansible” refer to now that the preceding restore-tag finding has moved to another section?

6. I would have skipped these sentences on the first pass:
   - “The latest R4.3 client, 4.3.36, predates the fixes.”
   - “The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026.”
   - “The earlier tag-protection proof notes that `#1010` needs a rework before it can be merged together with `#1032` ([proof][proof-tags]).”
   - “The revised `#1032` proof does not test that combination.”
   - “Our revision and answer went out on 16 December.”
   - “At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.”

7. There is no “Testing and verification” section in the supplied text. I would open the linked #545 rework proof to establish exactly which failure cases the merged revision covers.
