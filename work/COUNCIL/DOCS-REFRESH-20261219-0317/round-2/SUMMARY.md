# Council DOCS-REFRESH-20261219-0317, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author ai-gateway-anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut docs.patch: openai/gpt-6.3-astra | 11 cuts applied, 0 not found | - | - | 51 s |
| reader docs.patch: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## docs.patch

Cut text: `/srv/lanes/council/DOCS-REFRESH-20261219-0317/round-2/cut-docs.patch` (11 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "An audio qube such as `sys-audio` no longer asks dom0 for a GUI setting whenever an HVM qube that uses it starts." WITH "When an HVM qube starts, its audio qube no longer asks dom0 for a GUI setting."
- REPLACE "All items in this table except `#1010` were open on 19 December 2026." WITH "All but `#1010` were open on 19 December 2026."
- REPLACE "if merged together with `#1032`" WITH "if merged with `#1032`"
- REPLACE "One part is fixed by a pull request merged on 19 December 2026." WITH "A pull request merged on 19 December 2026 fixes one part."
- REPLACE "on 19 December 2026, and the merge closed [qubes-issues#11402][i11402]." WITH "on 19 December 2026, closing [qubes-issues#11402][i11402]."
- REPLACE "A failed import of a qube's volume is still only logged if `tar` succeeds." WITH "If `tar` succeeds, restore still only logs volume import failures."
- REPLACE "On 16 December the pull request was narrowed to the extraction errors" WITH "On 16 December the pull request was narrowed to extraction errors"
- REPLACE "that night's revision moved the key loading into one Python program used by the service and by `split-ssh`." WITH "that night's revision moved key loading into one Python program shared by the service and `split-ssh`."
- REPLACE "The service logs an option file it can't read, skips that key and loads the others." WITH "The service logs the unreadable option file, skips that key and loads the others."
- REPLACE "without the check for a failed volume import" WITH "without the failed volume import check"
- REPLACE "when that pull request was narrowed to the fix for qubes-issues#11402." WITH "when it was narrowed to fixing qubes-issues#11402."

### Reader

1. This updates the audit’s documentation as of 19 December 2026. Five client fixes have merged into the R4.4 development branch, but none is available in an R4.3 package yet. It also corrects which backup restore problems those fixes actually cover.

2. Readers could mistake a merged fix for one they can install, or assume that backup restore now detects missing archives, failed volume imports and excessive scrypt costs. R4.3 users and administrators deciding whether they still need workarounds are most affected.

3. It updates the README, advisories, upstream status tables and proof references. It records the five merges, explains why #1010 was withdrawn, documents the revised split-ssh implementation and distinguishes the earlier backup restore tests from what actually merged.

4. The distinction matters because the backup restore PR was narrowed after the original live tests. Those results cover checks that the merged version no longer includes.

5. I’d check the merged #545 against the claims about data import failures. What distinguishes a failed data import process, which reportedly returns an error, from a failed volume import, which reportedly only gets logged? I’d also check whether the coverage table makes clear that its successful test used the earlier revision, and whether the package availability claims and status counts match the dated records.

6. I would have skimmed these sentences:

   - “At 21:10 UTC on 12 December, GitHub showed every pull request in table 1 as open.”
   - “Our revision and answer went out on 16 December.”
   - “The commits of all four pull requests in the table are signed, and GitHub showed them as verified on 15 December 2026.”
   - “Models used: finding by Gemini 4 Carbon, verification by Claude Opus 5.5, patch review by Gemini 4 Carbon, patches by a model the records don't name, text by Claude Opus 5.5, text review by GPT 6.3 Astra, the upstream row of 18 December by Claude Fable 5.1 and the split-ssh update of 19 December by Claude Opus 5.5, both reviewed by GPT 6.3 Astra.”

7. No “Testing and verification” section is visible. I would open the linked #545 rework record to check exactly which failure cases the merged revision covers.
