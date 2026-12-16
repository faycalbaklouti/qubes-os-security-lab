# Council RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372, round 1 (prose, QubesOS/qubes-issues), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 33 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 34 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-ISSUES-qi-3-qubes-issues-11372/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Code running in a disposable, such as untrusted content opened there, can keep network access that the user has just removed with the disposable template's firewall rules." WITH "Untrusted code running in a disposable can keep network access the user just revoked through the template's firewall rules."
- REPLACE "If the rules are tightened while preloaded disposables are waiting, the preloads keep the old rules, and sys-firewall enforces those." WITH "If the user tightens the rules while preloads are waiting, sys-firewall still enforces the old rules for those preloads."
- DELETE "I tested this on Qubes OS 4.3.2."
- REPLACE "Tags behave the same way: a waiting preload keeps the template's old tags." WITH "Waiting preloads also keep the template's old tags."
- REPLACE "This only happens when preloaded disposables are on (`preload-dispvm-max`)." WITH "This requires preloaded disposables (`preload-dispvm-max`)."
- REPLACE "At the start, default-dvm allows everything." WITH "Initially, default-dvm allows everything."
- REPLACE "(this leaves `drop` as the only rule)" WITH "(only `drop` remains)"
- REPLACE "Every request prints `HTTP=000`, because each disposable follows the template's `drop` rule." WITH "The template's `drop` rule blocks all three requests (`HTTP=000`)."
- REPLACE "The first two requests come from the preloaded disposables, which still have `accept`, and they print `HTTP=200`. Only the third prints `HTTP=000`." WITH "The two preloaded disposables still have `accept` and print `HTTP=200`. The third prints `HTTP=000`."
- REPLACE "QubesOS/qubes-core-admin#1015 adds both to the comparison. It also refreshes waiting preloads when the template's firewall or tags change." WITH "QubesOS/qubes-core-admin#1015 compares both and refreshes waiting preloads when either changes on the template."
- REPLACE "Setting it back before the old preloads are gone doesn't help." WITH "Restoring it too soon doesn't help."
- REPLACE "`main` at e27c86b6 has the same code. I didn't test it there." WITH "`main` at e27c86b6 has the same code but was untested."

### Reader

1. Preloaded disposables can start with firewall rules and tags that no longer match their template. The linked fix makes Qubes refresh waiting disposables when either changes.

2. Users who tighten their disposable template’s firewall while preloads are waiting can still launch disposables with the network access they just revoked. Untrusted code in those disposables can reach external hosts. The report also mentions stale tags but doesn’t demonstrate their impact.

3. QubesOS/qubes-core-admin#1015 adds firewall rules and tags to the comparison that determines whether a preload needs refreshing.

4. The existing check already compares preloads with their template but overlooks these two settings. Extending it lets Qubes use its existing refresh mechanism.

5. I’d check whether a disposable requested immediately after a firewall change can still receive the old rules, whether tag changes alone trigger a refresh, and whether unchanged preloads remain available.

6. I would have skimmed these sentences:
   - “R4.3 initial setup preselects them on machines with at least 15 GB of RAM ([setup](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/gui/spokes/qubes_os.py#L623), [RAM check](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194)).”
   - “Written with AI assistance: AI models found the bug, ran the tests on Qubes OS 4.3.2 and wrote this text, with nothing checked by hand.”

7. There’s no “Testing and verification” section here. I’d open “Decisive trace lines” and the linked live run with the fix to check the results after the change, particularly for tags.
