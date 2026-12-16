# Council RESUBMIT-V3-core-admin-PR-1000-rules-reply, round 1 (reply, QubesOS/qubes-core-admin), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply-draft.txt: openai/gpt-6.3-astra | 3 cuts applied, 0 not found | - | - | 33 s |
| reader reply-draft.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 51 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply-draft.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1000-rules-reply/round-1/cut-reply-draft.txt` (3 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Changed to compare `.rules`." WITH "Now comparing `.rules`."
- REPLACE "I left the check out of `Firewall.save()` because `_expire_rules()` calls `load()` and then `save()`: right after `load()` the rules in memory equal the ones on disk (an expired rule still compares equal, since `Rule.__eq__` compares `api_rule`, which is `None` once expired), so `save()` would skip the write and the expired rule would stay in firewall.xml without `firewall-changed` firing." WITH "I left the check out of `Firewall.save()` because it would skip the write in `_expire_rules()` right after `load()`: even expired rules match those on disk (`Rule.__eq__` compares `api_rule`, which is `None` after expiry)."
- REPLACE "I checked this in a scratch run: with the check in `save()`, the rule was still in firewall.xml after the expire time and the event did not fire; the stock code dropped it and fired." WITH "In a scratch run, the check in `save()` left the expired rule in `firewall.xml` and `firewall-changed` didn't fire; the stock code removed the rule and fired the event."

### Reader

1. The revision compares firewall rules using `.rules`. The author explains why putting that comparison in `Firewall.save()` would break expired rule cleanup.

2. Not stated for the original problem. The rejected approach would leave expired rules in `firewall.xml` and suppress `firewall-changed` for qubes with expiring rules.

3. It compares `.rules`. The reply doesn't say where the comparison happens or what it skips.

4. Expired rules compare equal immediately after `load()` because their `api_rule` values are `None`. A check in `save()` would therefore prevent `_expire_rules()` from saving the cleanup.

5. I'd check where the comparison now runs, whether it skips only redundant writes, and whether a regression test covers expired rule removal and event delivery.

6. None.

7. Yes, if available. I'd want to see the expiry case pass with the proposed revision. The reply reports results for the rejected approach and stock code. There's no testing fold in the rendered reply.
