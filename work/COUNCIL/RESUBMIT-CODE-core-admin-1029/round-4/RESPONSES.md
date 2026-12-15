# Responses to council round 4 (shape), QubesOS/qubes-core-admin#1029

Round 4 reviewed commit bb91b99f, tree 655b64f8: the commit that ships. RESULT: clean, three `ship` (openai/gpt-6.3-astra, ai-gateway/gemini/gemini-4-neon, anthropic/claude-opus-5-5; the tool's record shows each critic ran on its own model). Written 14 Dec 2026 by the code author, Claude Fable 5.2 (session 4). Nothing changes after this round, so the commit it judged is the commit in the bundle.

`git diff --shortstat` against `main`: 109 insertions and 12 deletions before and after.

## openai/gpt-6.3-astra

- Delete nothing; keep both calls of the check, both tests and the bare issue line: kept.

## ai-gateway/gemini/gemini-4-neon

- No point. Its answer 4 gives the reason for the `is_running()` condition that I use below.

## anthropic/claude-opus-5-5

- Optional: remove `and self.is_running()`, the "once the qube is shut down" step of `test_147` and the last line of `test_210`, because "qubesd never gets into that state": rejected. qubesd does get into it on `main`. `on_libvirt_domain_stopped()` sets `_is_running = False` at once (`qubes/vm/qubesvm.py:1927`) and only schedules `_domain_stopped_coro()`, which clears `_stubdom_xid` after several awaits (line 1965). `stubdom_xid` returns the cached id before it looks at the running state (line 1132). A netvm change handled in between would ask xenstore about the old stubdomain. Round 2's critic blocked on the missing condition for this reason, and Neon's answer 4 in this round names the same lines. On `release4.3` `stubdom_xid` has no cache, so the condition repeats a test there and costs nothing.
- Delete the two lines of `test_210` that reset `default_netvm` under `assertRaises`: rejected. A reset reaches the handler without `newvalue`, which is its one difference from the set-to-none line above it, and it is a command of its own for the user (`qubes-prefs --default default_netvm`). The live run has it as its own row. `test_209` covers a reset that succeeds, not one that is refused.
- Name two behaviour changes in one clause of the PR text, the refused `default_netvm` change while one affected HVM runs and the refusal for a paused HVM where the change used to be deferred: accepted, both are in FACTS.md for the prose step. The second is read from the code and marked as not run.
- The check runs twice for each qube on the default; keep it: kept.
