# Council RESUBMIT-V3-core-admin-client-PR-541-prose, round 3 (prose, QubesOS/qubes-core-admin-client), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 6 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 40 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-PR-541-prose/round-3/cut-body.md` (6 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Each read costs one `admin.vm.CurrentState` call. Both tools already have those states from `admin.vm.List`." WITH "Each read costs one `admin.vm.CurrentState` call despite `admin.vm.List` already returning those states."
- REPLACE "On `connection-established`, the handler clears every VM object's cached power state." WITH "The `connection-established` handler clears every VM object's cached power state."
- REPLACE "Use the same reply for existing objects with no cached power state." WITH "Fill existing objects' empty caches from the same reply."
- REPLACE "Both `main` runs made 39 `admin.vm.CurrentState` calls and this branch made none in each window:" WITH "Each window saw 39 `admin.vm.CurrentState` calls on both `main` runs and none on this branch:"
- REPLACE "The 30 s after each qubesd restart, then the daemon checks on this branch:" WITH "30 s after each qubesd restart, then this branch's daemon checks:"
- REPLACE "The new reconnect test with the fix reverted:" WITH "Reconnect test with the fix reverted:"

### Reader

1. `qvm-start-daemon` and the domains widget make redundant calls to qubesd at startup and after reconnecting. The change reuses power states already returned by `admin.vm.List` for VM objects that have lost their cached state.

2. Both clients make one extra `admin.vm.CurrentState` call per qube they check, even though they already have the information. The text doesn't say how much delay this causes users.

3. `refresh_cache()` fills empty power state caches on existing VM objects from the list reply, just as it already does for new objects.

4. Filling only empty caches preserves newer information received through events. For example, a qube may already be halting even though the list still reports it as running.

5. I'd check that reconnecting clears stale states before the list refresh, that an intervening event takes precedence over the list, and that disabling caching still forces a fresh read.

6. “Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).”

7. Yes. I'd want to see the before and after call counts for both clients and whether the tests cover reconnects and the `Halting` case.
