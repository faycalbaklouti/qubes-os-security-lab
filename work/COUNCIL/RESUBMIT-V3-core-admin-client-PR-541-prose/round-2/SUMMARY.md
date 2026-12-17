# Council RESUBMIT-V3-core-admin-client-PR-541-prose, round 2 (prose, QubesOS/qubes-core-admin-client), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 7 cuts applied, 0 not found | - | - | 38 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-core-admin-client-PR-541-prose/round-2/cut-body.md` (7 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "qvm-start-daemon and the domains widget read the power state of the qubes they handle when they start and after every qubesd restart." WITH "At startup and after every qubesd restart, qvm-start-daemon and the domains widget read power states for the qubes they handle."
- REPLACE "Each read costs one `admin.vm.CurrentState` call, though both tools first fetch `admin.vm.List`, which already reports each qube's state." WITH "Each read costs one `admin.vm.CurrentState` call. Both tools already have those states from `admin.vm.List`."
- REPLACE "The `connection-established` handler clears every existing VM object's cached power state." WITH "On `connection-established`, the handler clears every VM object's cached power state."
- REPLACE "In the 30 s after `systemctl restart qubesd`, `main` made 39 `admin.vm.CurrentState` calls in both arms and this branch made none; in the 15 s after the tools started, the counts were the same." WITH "Both `main` runs made 39 `admin.vm.CurrentState` calls and this branch made none in each window: 30 s after `systemctl restart qubesd` and 15 s after the tools started."
- REPLACE "In every arm qvm-start-daemon started qubes-guid for a running qube when it connected, again after the qubesd restart, and on a later `domain-start`, and `qvm-ls` showed the right states." WITH "In every run qvm-start-daemon started qubes-guid for a running qube on connection, after the qubesd restart and on a later `domain-start`. `qvm-ls` showed the right states."
- REPLACE "CI's pylint and unit test jobs give the same result on each commit as on `main`." WITH "CI's pylint and unit test results match `main` on every commit."
- REPLACE "the full run log, the unit test arms, the CI logs and the scripts are at PROOF_URL." WITH "PROOF_URL has the full run log, unit test runs, CI logs and scripts."

### Reader

1. This avoids redundant power-state queries when qvm-start-daemon and the domains widget start or reconnect to qubesd. It reuses the states returned by `admin.vm.List` without overwriting newer states received through events.

2. Both tools make an extra `admin.vm.CurrentState` call for each qube they handle at startup and after every qubesd restart. The cost grows with the number of qubes. The user-visible delay is not stated.

3. `refresh_cache()` fills missing power states on existing VM objects from the list reply, as it already does for new objects.

4. The list already contains the needed information, but an event may have supplied a newer state. Filling only empty entries preserves that newer state.

5. I’d check that the extra calls disappear after reconnect, that a list refresh preserves `Halting` during shutdown, and that disabling caching still forces a fresh query.

6. I would have skimmed this sentence:

   > Written with AI assistance: AI agents found the problem, wrote the patch and this text, and ran the tests on Qubes OS 4.3.2 and in the CI image without a check by hand (models: code by Claude Opus 5.5; text by Claude Fable 5.1 and Claude Opus 5.5; review by Claude Opus 5.5 and GPT 6.3 Astra).

7. Yes. I’d want to see the before-and-after call counts and whether the tests cover the shutdown event arriving before the list reflects it.
