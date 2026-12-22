# Council REV-9849-BEN-WRITE-SOL-council, round 3 (reply, QubesOS/qubes-issues), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.final.md: ai-gateway/gemini/gemini-4-neon | 1 cuts applied, 0 not found | - | - | 239 s |
| reader reply.final.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 106 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.final.md

Cut text: `/srv/lanes/council/REV-9849-BEN-WRITE-SOL-council/round-3/cut-reply.final.md` (1 cuts applied, 0 not found in the text).

### Cuts

- DELETE " (timestamps in ms)"

### Reader

1. This is an issue reply confirming that clicking Next in the Qubes updater freezes the GTK UI on an R4.4 setup with 306 qubes once event dispatch is working, allowing a double-click or keypress to skip confirmation and reach the restart phase. It attributes the freeze to 637 synchronous `qubesd` RPCs on the GTK thread after the startup cache clears (noting that on stock `qubes-desktop-linux-manager-4.4.0-1.47` with `gbulb` 0.6.6, the event listener fails at startup and hides the freeze behind a stale cache). It then benchmarks how much existing `qubes-core-admin-client` and `qubes-core-admin` PRs reduce that warm latency, from 1,275 ms down to 507 ms together, compared to 84.4 ms for a separate walk of only 14 running candidates.

2. Two related things go wrong for users of the Qubes updater on R4.4 (`qubes-desktop-linux-manager-4.4.0-1.47` with `gbulb` 0.6.6), most visibly on systems with many qubes (tested with 306 qubes, 15 running). Out of the box, the event listener starts too early and fails without receiving `connection-established`, leaving the startup cache in place so Next finishes in about 23 ms while the updater wrongly sees a newly started qube as halted. Once the listener starts inside the running loop so the startup cache clears on connect, clicking Next makes 637 synchronous RPCs on the GTK thread (1,275 ms median warm, 1,841 ms just after provisioning) while Next stays enabled with no spinner, so a double-click, click plus Return, or click plus Space reaches the restart phase before confirmation appears. Whether R4.3 or smaller qube counts are affected is not stated.

3. Not stated as a change proposed by this text, because it reads as an issue reply reporting reproduction and benchmark numbers rather than a PR. It notes that `QubesOS/qubes-core-admin-client#541` removes all 303 `CurrentState` calls, mentions starting the listener inside the running loop during testing so the cache clears on connect, and benchmarks five unnamed `qubes-core-admin` PRs whose changes are not described.

4. Not stated. The comment does not propose or justify a specific fix approach.

5. Since this is an issue comment rather than a mergeable PR, there is nothing here to merge directly, and several items would need checking or clarifying before acting on it or merging related PRs:
- The proof link points to a literal `PROOF_URL` placeholder instead of a real URL, so the benchmark data, traces, and screenshots are inaccessible.
- "Five qubes-core-admin PRs" are neither named nor linked, so the server-side and combined benchmark rows cannot be matched to actual PRs.
- Even with both the client and server PRs combined, Next still blocks the GTK thread for 507 ms median warm (fetching properties for 305 qubes), which is still long enough for a fast double-click or Return/Space press to misfire if Next stays enabled without a spinner; I would ask whether the updater itself needs a fix (disabling Next/showing a spinner, moving RPCs off the GTK thread, or restricting the query to running candidates) rather than relying on RPC speedups alone.
- The text does not show what exact change was applied to start the `gbulb` listener inside the running loop (or whether that `gbulb` 0.6.6 / `qubes-desktop-linux-manager-4.4.0-1.47` startup failure is tracked in a separate issue/PR), nor how the test intercepted the restart.
- The client-only row reports 2 runs in the warm table while the other rows report 3, and the paragraph below mentions "The first client-only run took 1,481 ms" without clarifying whether that run was excluded as a cold run.
- The last sentence reports 84.4 ms for a "separate read-only walk of 14 running candidates" (out of 15 running qubes, presumably excluding dom0), without stating whether that walk retrieves the same properties the updater actually needs.

6. - "The test intercepted the restart." (skimmed as minor test-harness detail once the previous sentence already established that the restart phase was reached)
- "Stock took 1,841 ms just after provisioning (1,709 to 1,895 across three runs)." (skimmed because stray cold timings right below the warm table overlap with the collapsed cold-timings section and interrupt the main takeaway)
- "The first client-only run took 1,481 ms." (skimmed for the same reason—a stray cold-run number detached from both the table and the takeaway sentence after it)
- "Written with AI assistance (R4.4 reproduction, profiling, and X11 verification by Gemini 4 Neon with Gemini 4 Carbon fallback; reply and proof page by GPT 6.2 Sol; reviewed by Gemini 4 Neon)." (skimmed past the first four words; the per-model roster does not help triage the issue)

7. There is no "Testing and verification" section in this text; the only collapsed block is "Cold timings, startup, and X11 trace". I would probably open that block—not for the cold timings (the warm table and prose already show a multi-hundred-millisecond GTK block), but to check the `gbulb` 0.6.6 listener startup failure and workaround details and to verify from the X11 trace how the clicks/keypresses reached the restart phase and were intercepted, especially since the external proof link is an unfilled `PROOF_URL` placeholder.
