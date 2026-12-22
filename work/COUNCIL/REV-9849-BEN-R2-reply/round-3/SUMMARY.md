# Council REV-9849-BEN-R2-reply, round 3 (reply, QubesOS/qubes-issues), author openai/gpt-6.2-sol

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut reply.final.md: ai-gateway/gemini/gemini-4-neon | 0 cuts applied, 0 not found | - | - | 142 s |
| reader reply.final.md: ai-gateway/gemini/gemini-4-neon | ok | 0 | lead restated | 89 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## reply.final.md

Cut text: `/srv/lanes/council/REV-9849-BEN-R2-reply/round-3/cut-reply.final.md` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This is a follow-up benchmark comment clarifying which six PRs were used in an earlier run and adding new warm timings for the updater's "Next" action on nested R4.4 (306 qubes, KSM off) with the bulk-fetch PR pair (`qubes-core-admin#1052` and `qubes-core-admin-client#561`). It compares stock, the earlier six PRs, the bulk-fetch pair alone, and both sets combined across three modes: updater unchanged, a benchmark-wired bulk-fetch call, and simulated dom0 denial of bulk fetch. It concludes that even with all eight PRs combined and bulk fetch wired in, Next still takes around 396 ms (or 482 ms unchanged) because it still fetches properties for all 306 qubes, so a loading indicator would still help.

2. Clicking "Next" in the updater (building the restart list) has a warm delay of 1,126.6 ms on stock nested R4.4 with 306 qubes. Even with the earlier six PRs and the bulk-fetch pair combined, `qubes-core-admin-client#561` only uses the bulk API in `qvm-ls` rather than Next, and Next still fetches properties for all 306 qubes, keeping the warm delay around 482 ms unchanged (or 396 ms if wired), which is still well above 100 ms without a loading indicator. For whom: users running the updater on systems with many qubes (tested with 306 qubes in dom0 on nested R4.4); impact on typical smaller installations or in an interface qube is not stated (interface-qube timing was not run, though a separate policy check denied a non-dom0 bulk-fetch request).

3. Not stated for any patch of its own, because this text is a benchmark reply on an issue rather than a code change. For the referenced PRs, it states only that `qubes-core-admin#1052` and `qubes-core-admin-client#561` are a bulk-fetch pair where `#561` uses the bulk API in `qvm-ls` (not Next), and that the earlier client change (`qubes-core-admin-client#541`) removes 303 power-state calls; what `qubes-core-admin#1046`, `#1047`, `#1049`, `#1050`, and `#1051` do is not stated. For the benchmark harness itself, the "wired" runs called the bulk API before building the restart list and injected `PermissionDenied` (and `QubesDaemonAccessError` with both sets) in dom0 to measure fallback timings.

4. For recommending a loading indicator: because even with both PR sets and bulk fetch wired in, warm Next delay stays about 396 ms wired or 482 ms unchanged, well above 100 ms. For the design of the referenced PRs, why only two warm trials were run for the unchanged combined case, why the benchmark simulated wiring and injected exceptions in dom0 rather than testing an interface qube, and why "Bulk pair only" ran slower than stock: not stated.

5. This is an issue comment rather than a PR, so before posting it or acting on it while reviewing `#1052` and `#561`, I would check or ask:
   - Fix the broken proof URL: the link at the bottom still has the literal placeholder `TRACKER_SHA` instead of a real commit hash, so the logs and merge details cannot be opened.
   - Explain the slowdown in "Bulk pair only": stock is 1,126.6 ms, while `#1052` + `#561` alone is 1,247.6 ms unchanged (~121 ms slower even though Next never calls the bulk API) and 1,197.1 ms wired. Is that a real regression in `#1052`/`#561` or just nested-VM noise?
   - Give trial counts and spread for the medians, and explain why "Both sets" unchanged only had two warm trials; without sample size and variance it is hard to tell which differences are signal versus jitter.
   - Clarify why Next still fetches properties for all 306 qubes when "wired" to bulk fetch: does the bulk API omit properties that Next reads, or did calling it before building the restart list fail to satisfy Next's property lookups? That decides whether wiring Next to `#561` is worth ~86 ms or whether `#1052`/`#561` is missing fields.
   - Clarify the real interface-qube failure mode: since dom0 tests synthetically injected `PermissionDenied` and then `QubesDaemonAccessError`, which exception is actually raised when qrexec policy denies the bulk-fetch RPC from a non-dom0 interface qube, and does fallback handle it cleanly there?
   - Note which PRs caused the two merge conflicts (so merge order and conflict risk are visible) and label which exception corresponds to `524.9` versus `505.8` right where the numbers appear rather than making the reader cross-reference the next paragraph.

6. - "The earlier run used QubesOS/qubes-core-admin#1046, #1047, #1049, #1050, #1051, and QubesOS/qubes-core-admin-client#541." (skimmed the bare list of six PR numbers as "the earlier six PRs")
   - "The combined stack needed two merge conflicts resolved." (skimmed because it does not say which PRs conflicted or whether it changed anything)
   - "The unchanged run with both sets had two warm trials, shown individually." (skimmed on first read as a table-format footnote, only glanced back to decode "479.4 and 481.6")
   - "The other values are medians." (skimmed as a bare footnote without trial counts)
   - "Written with AI assistance (R4.4 #1052/#561 benchmarking by Gemini 4 Neon; reply and proof page by GPT 6.2 Sol; reviewed by Gemini 4 Neon)." (skipped as standard disclosure footer)

7. There is no "Testing and verification" section (or any collapsed section) in this text to open. I would want to open the linked "PR heads, merge details, and benchmark logs" page to check the sample counts, variance, how the benchmark wired bulk fetch, what the two merge conflicts were, and why "Bulk pair only" was slower than stock—except that link currently uses the literal `TRACKER_SHA` placeholder and would fail to load.
