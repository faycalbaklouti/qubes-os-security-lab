# Council DOCS-README-STATUS-20261217, round 2 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patch.diff: openai/gpt-6.3-astra | 4 cuts applied, 0 not found | - | - | 31 s |
| reader patch.diff: openai/gpt-6.3-astra | ok | 0 | lead restated | 31 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patch.diff

Cut text: `/srv/lanes/council/DOCS-README-STATUS-20261217/round-2/cut-patch.diff` (4 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "He closed it on 13 Dec after patching the `08beta` and `09alpha` branches." WITH "He closed it on 13 Dec after patching `08beta` and `09alpha`."
- REPLACE "No release has the fix yet: the newest tag is `v0.8.1`, from May." WITH "The fix is unreleased. The latest tag is May's `v0.8.1`."
- REPLACE "the fix is in the 08beta and 09alpha branches since 13 December (commits 736a4b1654 and b0e1597237 on 08beta, a25784208b on 09alpha)." WITH "by 13 December both branches had the fix: 08beta (736a4b1654 and b0e1597237) and 09alpha (a25784208b)."
- DELETE "No release carries it yet. "

### Reader

1. This updates the status of three reported problems: USB keyboard acceptance during Qubes setup, template signature checks in the ISO builder, and encrypted Wyng backups. It distinguishes fixes merged upstream from fixes users can get in a release.

2. Readers of the README get stale information about which fixes are still under review. The Wyng status page also sends them to the wrong issue tracker and doesn't identify the fix for each branch correctly.

3. It marks the USB keyboard issue completed, notes that the merged fix has no R4.3 package yet, and links the builder PR that replaced ours. It records the Wyng fixes by branch, corrects the Codeberg link and explains that the latest release still lacks the fix.

4. Keeping the release status alongside the merge status lets readers tell whether an upstream fix is available to them. The branch-specific commits let them check which Wyng versions contain it.

5. I'd check the upstream merge and closure dates, R4.3 package availability, and the Wyng tags and branch commits. I'd also check whether the builder proof covers the merged #275 or only our superseded #273, and whether the README's Wyng link points to Codeberg too.

6. I skimmed these sentences in the unchanged portions of the affected rows:
   - “The advisory also covers the `Contents` repository of Qubes-Community, `securedrop-client` (`Proxy`, `Export`, `Log`), `securedrop-workstation` and `maqp/tfc`.”
   - “Also `nftables` captures in 4 network namespaces, and 100% of the upstream `securedrop-workstation` (`257`) and `securedrop-client` (`21+110+6+30`) suites.”
   - “Dual review, round 3: 8/8 PASS.”
   - “Also a harness that runs the real `install.sh` with real `git` and `gpg`.”

7. No “Testing and verification” section is visible. For this documentation change, I'd follow the upstream links and check the release records directly.
