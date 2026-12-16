# Council RESUBMIT-V3-core-admin-client-PR-541-prose, round 1 (prose, QubesOS/qubes-core-admin-client), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 31 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 36 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 28 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-PR-541-prose/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "each time they connect or reconnect to qubesd: when they start, and after every qubesd restart" WITH "when they start and after every qubesd restart"
- REPLACE "Each read is one `admin.vm.CurrentState` call, although the `admin.vm.List` reply that both tools fetch first already contains each qube's state." WITH "Each read costs one `admin.vm.CurrentState` call, though both tools first fetch `admin.vm.List`, which already reports each qube's state."
- REPLACE "The `connection-established` handler clears the cached power state of every existing VM object, and `refresh_cache()` takes the states from the list reply only for the objects it creates." WITH "The `connection-established` handler clears every existing VM object's cached power state. `refresh_cache()` uses the listed states only for new objects."
- DELETE "On a machine with 24 qubes, 8 of them running, that was 49 `admin.vm.CurrentState` calls in the 30 s after a qubesd restart."
- REPLACE "Fill the power state of existing objects from the same reply, but only where none is cached." WITH "Use the same reply for existing objects with no cached power state."
- REPLACE "Nothing changes when caching is off, because `refresh_cache()` already drops the state from the reply then." WITH "With caching off, `refresh_cache()` already discards the listed state."
- REPLACE "Draft #445 also rewrites `refresh_cache()`, so the two conflict there." WITH "Draft #445 conflicts here because it also rewrites `refresh_cache()`."
- REPLACE "on `main`, on this branch and on `main` again" WITH "on `main`, this branch and `main` again"
- REPLACE "From the run log, the 30 s after the qubesd restart in each arm, then the daemon checks on this branch:" WITH "The 30 s after each qubesd restart, then the daemon checks on this branch:"

### Reader

1. This avoids redundant power state queries when `qvm-start-daemon` and the domains widget start or reconnect to qubesd. Both already have the states in the list reply, but they only use them for newly created VM objects.

2. Both tools make an extra `admin.vm.CurrentState` call for each qube they handle when its cached state has been cleared. The cost grows with the number of qubes. No user-visible delay is quantified.

3. `refresh_cache()` fills missing power states on existing VM objects from the `admin.vm.List` reply.

4. The list already contains the information. Filling only empty cache entries preserves newer states supplied by events, such as `Halting` before the list reflects a shutdown.

5. I’d check that a stale list reply cannot overwrite an event update, that disabling caching still works, and that both tools avoid the redundant calls after a real qubesd restart. I’d also check how this fits with draft #445.

6. I would have skimmed the disclosure:

   > Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand.

7. Yes. I’d want to see the before and after call counts and whether the tests cover the shutdown case where the event and the list disagree.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-PR-541-prose/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a performance change to how the client caches VM power states. It uses the information returned by `admin.vm.List` to populate empty caches.

2. Not stated.

3. It fills empty power state caches from `admin.vm.List`.

4. Not stated.

5. I'd check whether this saves separate power state queries, whether existing cached states are preserved, and whether subsequent power state changes still invalidate or update the cache correctly.

6. None. I read the whole title.

7. Yes. I'd want to see how many queries this saves and whether cached states stay accurate when a VM starts or stops. No testing section was visible in the supplied text.
