# Council DOCS-README-STATUS-20261217, round 1 (prose, faycalbaklouti/qubes-os-security-lab), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut patch.diff: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 35 s |
| reader patch.diff: openai/gpt-6.3-astra | ok | 0 | lead restated | 37 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## patch.diff

Cut text: `/srv/lanes/council/DOCS-README-STATUS-20261217/round-1/cut-patch.diff` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "He closed it on 13 Dec after pushing patches to the `08beta` and `09alpha` branches." WITH "He closed it on 13 Dec after patching `08beta` and `09alpha`."
- REPLACE "Both now refuse an unencrypted archive unless `--encrypt=off` is given." WITH "Both now require `--encrypt=off` for unencrypted archives."
- REPLACE "the fix is in the 08beta and 09alpha branches since 13 December (commits 736a4b1654 and b0e1597237 on 08beta, a25784208b on 09alpha)." WITH "both branches have had the fix since 13 December (08beta: 736a4b1654 and b0e1597237; 09alpha: a25784208b)."

### Reader

1. The README and upstream status page are catching up with fixes for USB keyboard handling, Wyng backups and Qubes ISO builds. Two fixes have merged upstream, and Wyng has patched both development branches without publishing a release.

2. Readers checking whether they're still affected get outdated information about which fixes are open, merged or available to install. The Wyng status page also points to the wrong issue tracker and omits the `09alpha` fix commit.

3. It records the USB keyboard fix's merge and pending R4.3 package, identifies the ISO builder PR that superseded ours, and updates Wyng's branch fixes, release status and Codeberg link.

4. Keeping the status beside each finding lets readers distinguish an upstream fix from one they can install.

5. I'd check the merge dates, package availability and Wyng release tags against upstream. Does the README's existing Wyng issue reference also point to Codeberg? Does the ISO builder proof cover the merged replacement PR or only our original patch?

6. I would have skipped these unchanged sentences in the Wyng row:
   - “The advisory also covers the `Contents` repository of Qubes-Community, `securedrop-client` (`Proxy`, `Export`, `Log`), `securedrop-workstation` and `maqp/tfc`.”
   - “Also `nftables` captures in 4 network namespaces, and 100% of the upstream `securedrop-workstation` (`257`) and `securedrop-client` (`21+110+6+30`) suites.”
   - “Dual review, round 3: 8/8 PASS.”

7. No. There's no “Testing and verification” section in the supplied text. For this documentation update, I'd follow the upstream links to verify the status claims.
