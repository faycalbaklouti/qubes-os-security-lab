# Round 4 (shape): responses

Author of the code: anthropic/claude-fable-5-2. Reviewers: openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5. Their transcripts show each session ran only on the model named (14, 17 and 9 assistant messages; no fallback). Two of the three are from other model families than the author's.

Result: clean. Verdict of all three: **ship**. Nothing to delete or shrink.

Tree reviewed: `ce404c673990757b8aa7b1de00735face6451a8a` (`git rev-parse HEAD^{tree}` of commit `f2ac6b7e6b684bb69321b3926cabf9fd2ab585b1`, parent `af105736920a03d5ad1baa4c0406c67578404d20`). The same hash is in the file `TREE` in this folder. No edit was made after this round.

`git diff --shortstat` against main before and after the round: `2 files changed, 44 insertions(+), 1 deletion(-)`.

## The five questions, as the reviewers answered them

1. Smallest change: build the transport service from the resolved target's name. All three: the diff does only that (+1 -1) and adds two tests.
2. Owner: `AllowResolution.execute()`, RemoteVM branch; `AllowResolution.target` holds the resolved target. One place builds the service (parser.py:849-850). No second place computes, filters or schedules it; `requested_target=` keeps the caller's value on purpose.
3. Existing helpers and fixtures: the branch's own `target_info` entry (`name` is set by `get_system_info()`), the idiom of parser.py:1874; the tests reuse `TC_40_evaluate`, `_SYSTEM_INFO`, `patch_system_info()`, `gen_req` and `StringPolicy`.
4. To delete: nothing. Both tests check the answer `execute()` returns, not a guard; `test_136` is the only test that separates the name from the raw target.
5. Beyond the bug: no operator, default, interface or existing test changes. The reviewers name two behaviours that change with the bug: redirects now carry the resolved name, and a request that gives a RemoteVM as `uuid:` now carries the name instead of `uuid:...`.

## Non-blocking points

| Reviewer | Point | Outcome |
|---|---|---|
| Gemini | `test_136` binds `request` for one use; pass it to `policy.evaluate()` directly, as `test_135` does | Rejected. The direct call is 81 columns, so black at 80 wraps it over three lines; the local keeps it at two. Twelve existing tests in this file bind `request = self.gen_req(...)` the same way. The tree stays as reviewed |
| Gemini (answer 5) | A custom transport RPC that expected a literal `uuid:` would now get the name; a hand-built `system_info` entry without `name` would raise `KeyError` | Recorded in FACTS.md as limits. The documented script looks the RemoteVM up by that name in QubesDB (`/remotes/<name>`), and the relay of the upstream integration test (qubes-core-admin `qubes/tests/integ/misc.py`, `test.Relay`) derives the destination qube from the name. `get_system_info()` sets `name` on every entry; the only other user of the resolution classes in the repositories we hold, qubes-core-admin `qubes/ext/admin.py`, uses `JustEvaluateAllowResolution`, which does not run this branch |
| Opus | Line 849 is exactly 80 columns | No change; pylint's limit is 80 and black leaves the line |
| Opus | `test_136` redirects across two relays, so it shows the transport argument only | No change to the tree. FACTS.md says the same-relay case is shown by the live run only |
| Opus, GPT | The `uuid:` cases now give the relay a name | Kept as a changed behaviour in FACTS.md, with the live before and after |

## Mechanical check on this tree

`style_check.py --kind shape --git <checkout> --base origin/main`: 0 failures, 2 warnings (`test-copy`, lines 2739-2747 and 2762-2770). One sentence for both: the block is the complete expected answer, which every `execute()` test of this class asserts inline (`test_120` to `test_134`), and it differs between the two new tests in `requested_target=`; the three reviewers kept it for that reason.

`style_check.py --kind commit-msg --repo QubesOS/qubes-core-qrexec`: 0 failures, 0 warnings, with the linguistic detectors running; one low-confidence note on the length of the first sentence's subject, re-read and kept.
