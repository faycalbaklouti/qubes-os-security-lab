# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372, round 2 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 37 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 35 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372/round-2/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Untrusted code running in a disposable can keep network access the user just revoked through the template's firewall rules." WITH "Untrusted code in a disposable can keep network access the user just revoked through the template's firewall rules."
- REPLACE "If the user tightens the rules while preloads are waiting, sys-firewall still enforces the old rules for those preloads." WITH "If the user tightens the rules while preloads are waiting, sys-firewall still applies the old rules to them."
- REPLACE "I reproduced this on Qubes OS 4.3.2: after I cut default-dvm's firewall to a single `drop` rule, the next two disposables still reached a host outside Qubes." WITH "On Qubes OS 4.3.2, after I cut default-dvm's firewall to a single `drop` rule, the next two disposables still reached a host outside Qubes."
- REPLACE "Run this three times, with a host outside Qubes:" WITH "Run this three times:"
- REPLACE "`is_preload_outdated()` compares a preload with its template but leaves out firewall rules and tags:" WITH "`is_preload_outdated()` skips firewall rules and tags when comparing a preload to its template:"
- REPLACE "QubesOS/qubes-core-admin#1015 compares both and refreshes waiting preloads when either changes on the template." WITH "QubesOS/qubes-core-admin#1015 checks both and refreshes waiting preloads when either changes on the template."

### Reader

1. Preloaded disposables can retain network access after the user revokes it on their template. They also retain old tags because Qubes doesn't check either setting when deciding whether a preload is outdated.

2. Users with preloading enabled can launch a disposable expecting the new firewall rules to apply, while untrusted code inside it can still reach the network. In the reported test, both waiting disposables reached an external host despite a `drop` rule. The third request was blocked.

3. QubesOS/qubes-core-admin#1015 checks firewall rules and tags and refreshes waiting preloads when either changes on the template.

4. Qubes already checks whether a preload is outdated. Including the two missing settings in that check lets it refresh stale preloads through the existing mechanism.

5. Can a user still receive a stale preload while the refresh is underway? I'd also check that changing tags alone triggers a refresh, that unchanged preloads remain available, and that the fix works on current `main`.

6. I'd skim these sentences:
   - “R4.3 initial setup preselects them on machines with at least 15 GB of RAM ([setup](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623), [RAM check](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)).”
   - “Restoring it too soon doesn't help.”
   - “Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There is no “Testing and verification” section in the rendered issue. I'd open the linked live run with the fix to see whether it covers both firewall and tag changes. The visible reproduction already makes the original firewall failure clear.
