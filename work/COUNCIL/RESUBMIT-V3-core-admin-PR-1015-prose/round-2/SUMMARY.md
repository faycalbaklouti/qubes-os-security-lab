# Council RESUBMIT-V3-core-admin-PR-1015-prose, round 2 (prose, QubesOS/qubes-core-admin), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body-round2.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 43 s |
| reader body-round2.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 25 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body-round2.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-PR-1015-prose/round-2/cut-body-round2.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "This needs preloaded disposables to be on for that disposable template, and its firewall to have changed while one was waiting." WITH "This requires preloading on that template and a firewall change while a preloaded disposable was waiting."
- REPLACE "The next `qvm-run --dispvm` ran in the preloaded disposable that had been waiting. That disposable still had only `accept` in the firewall qube, and 3 of 3 pings beyond the net qube were answered." WITH "The next `qvm-run --dispvm` used the waiting disposable, which still had only `accept` in the firewall qube. All 3 pings beyond the net qube were answered."
- REPLACE "A preloaded disposable copies the firewall rules of its disposable template when it is created." WITH "A preloaded disposable copies its template's firewall rules at creation."
- REPLACE "Now `is_preload_outdated()` also reports a firewall that differs from the disposable template's." WITH "`is_preload_outdated()` now also checks for firewall differences."
- REPLACE "`request_preload()` already discards an outdated preloaded disposable and takes another one. If none is current, it starts a normal one." WITH "`request_preload()` already discards outdated disposables and takes another or starts a normal one if none is current."
- REPLACE "The next request discards them instead, because the existing refresh would also discard disposables that are still starting or already requested, and on the stock package a request waiting for such a disposable stalled." WITH "The next request discards them because an immediate refresh would also discard disposables still starting or already requested. On the stock package, a request waiting for one stalled."
- REPLACE "Tags of the disposable template are still not followed. A disposable can carry tags its disposable template doesn't have (`tag-created-vm-with`), so comparing tags needs a decision on which ones count. That is the other half of QubesOS/qubes-issues#11372." WITH "Template tag changes remain unhandled, the other half of QubesOS/qubes-issues#11372. A disposable can have extra tags (`tag-created-vm-with`), so comparing tags requires deciding which ones count."
- REPLACE "The first commit is the fix. The second adds a unit check in `test_024_is_preload_outdated` and an integration test." WITH "The fix comes first, then a separate commit adds a unit check in `test_024_is_preload_outdated` and an integration test."
- REPLACE "I tested on a nested Qubes OS 4.3.2 test system, not on real hardware, with `preload-dispvm-max=1` on the disposable template." WITH "I tested on nested Qubes OS 4.3.2 with `preload-dispvm-max=1` on the disposable template."
- REPLACE "With a `drop` rule put first, the stock package ran the next request in the waiting preloaded disposable and 3 of 3 pings were answered, while with the change it ran in a new disposable and 0 of 3 were answered." WITH "With `drop` first, the next request used the waiting disposable on stock (3 of 3 pings answered) and a new one with the fix (0 of 3)."

### Reader

1. A preloaded disposable can keep using firewall rules that its template no longer allows. This change makes qubesd check those rules before handing out the disposable and discard it if they differ.

2. Users who tighten a disposable template's firewall while a preloaded disposable is waiting can get a disposable that still permits the blocked traffic. Untrusted code running there can reach destinations the user intended to block.

3. `is_preload_outdated()` now compares firewall rules too. The existing `request_preload()` logic discards stale disposables and finds or starts a current one.

4. Checking when a disposable is requested reuses the existing replacement logic. Refreshing immediately could discard a disposable that is still starting or already requested, leaving a request stalled.

5. I'd check how the comparison handles expiring rules and whether a firewall change during startup can still leave a pending request with stale rules. I'd also want to see that a disposable with matching rules is still reused.

6. I would have skimmed these sentences:
   - “The Qubes OS 4.3 initial setup [turns preloading on by default](https://github.com/QubesOS/qubes-anaconda-addon/blob/d19b7de1a14db30e59918a16077499faa7c2bb16/org_qubes_os_initial_setup/utils.py#L185-L194) on machines with at least 15 GB of memory.”
   - “The fix comes first, then a separate commit adds a unit check in `test_024_is_preload_outdated` and an integration test.”

7. Yes. The ping results already explain the security impact. I'd open the section to see how the stalled request was reproduced and whether normal preload reuse was tested.
