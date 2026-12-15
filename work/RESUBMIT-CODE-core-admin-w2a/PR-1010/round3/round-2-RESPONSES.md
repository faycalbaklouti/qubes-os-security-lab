# Responses, round 2 (plan), QubesOS/qubes-core-admin#1010

Author: anthropic/claude-fable-5-2. Critics: openai/gpt-6.3-astra (2 blocking), ai-gateway/gemini/gemini-4-neon
(2 blocking), anthropic/claude-opus-5-5 (1 blocking). All three chose C (withdraw); the blocking points are about
facts in the plan. I checked each one at the source on 14 Dec (qubes-core-admin main a9419362,
qubes-mgmt-salt-dom0-virtual-machines main e0836d5 and release4.3 823040c, qubes-core-admin-client main 38dc70d,
the two issue threads) and rewrote PR-1010/PLAN.md. No code is written, so there is no diff and no shortstat for
this round.

All facts of this round come from the upstream branches. The lab host's clones of qubes-core-admin and
qubes-core-admin-client are on our own patch branch and were not used.

## Blocking points

| Critic | Point | Answer |
|---|---|---|
| GPT B1, Opus B1, Neon B1 | "No policy shipped with Qubes OS lets a qube other than dom0 set `tag-created-vm-with`" is false; the `+keyboard-layout` line is not a limit; the GUI formula grants local rwx on the GUI qube itself and, by pillar default, global rwx | Accepted: the critics are right and my plan was wrong. Confirmed: `qvm/template-gui.jinja` lines 56-61 append `<gui> <gui> allow target=dom0` to `include/admin-local-rwx` unconditionally; `admin.vm.feature.Set` is `scope="local", write=True`, so `generate-admin-policy` routes it to that include; `pillar/qvm/sys-gui.sls`, `sys-gui-gpu.sls` and `sys-gui-vnc.sls` set `admin-global-permissions: 'rwx'`; lines 74-83 then append `<gui> @adminvm allow target=dom0` to `include/admin-global-rwx`; `admin.vm.Create.*` and `CreateInPool.*` are `scope="global", write=True`. The same on release4.3. The plan's new section "Who can reach it with shipped policies" says so and names every source read. |
| GPT B2, Neon B1 | "So this is not a security fix" does not follow from needing a delegated permission; #11323 was about device assignment | Accepted. The plan no longer argues from delegation. New section "Is it a security issue": the label and who set it, then what the run showed (tags copied) and did not show (a gain in access), per ground. `bug` stands because no gain in access was shown. #11323 is now quoted for one thing only, with its link: what marmarek says the sys-gui formula grants. |
| Neon B2 | "For `guivm-*` the filter removes nothing" is false | Accepted, removed. Confirmed in `qubes/ext/gui.py`: `set_guivm_on_created_by()` sets the `guivm` property and `on_property_set()` then keeps one `guivm-*` tag, while `tag-created-vm-with` adds tags and leaves the property alone. The plan describes that difference and cites the "before" trace (two `guivm-*` tags on the new qube). |

## openai/gpt-6.3-astra, non-blocking

| Point | Answer |
|---|---|
| "No user reported", "from our original claim", "keeps working", inferred design intent | Accepted: "I know of no independent user report"; the label is recorded without a motive; the restore remark now says only what the policy and the client code show; the plan says that nothing shows the missing check was a decision, and the #985 comparison is gone. |
| A and B: reject on their own grounds, not on the trailer | Accepted. A repeats the condition and checks the creator; B still checks the creator; both drop what dom0 configured. The trailer is no longer an argument. |
| D: "needs no helper", "the code to write" commit too early | Accepted. D is "the preferred shape if a maintainer asks", with what the handler receives today (confirmed: `value` for Set, none for Remove, no exemption for dom0) and the tests it would need. |
| Two roles; "users and attackers keep exactly what they can do" | Accepted: "The feature writer can differ from the creator." The second sentence is deleted. |
| Closing reply: withdrawal first, the compatibility cost, no inventory, no vote count, no traces | Accepted, in "What C needs" and FACTS.md. |

## anthropic/claude-opus-5-5, non-blocking

| Point | Answer |
|---|---|
| Name the policy sources searched, with commits | Accepted, first paragraph of the new section. |
| 6f87f310 presented as intent | Accepted: the commit message is quoted, and the plan says nothing shows a decision. I did not adopt "probably left unfiltered because only dom0 sets it": the three other prefixes were not protected until 2026, which the history paragraph now says instead. |
| #985 does not support C | Accepted, dropped. |
| D would also refuse the full-control sys-gui | Accepted, under D. |
| Operational steps of the closing | Accepted where they are this lane's to state: own council round and style-check for the comment, the disclosure form, no 24-hour wait. Logging the action and the Matrix note are the judge's and the orchestrator's standing duties; the plan does not repeat them. |
| "Checked now:", "our run" | Accepted: "Read on 14 Dec", "the end-to-end run of 12 Dec". |
| Record that the inconsistency is real for a shipped configuration | Accepted, under "Should the change exist". |
| Closing-note fact 1 must not repeat "keyboard-layout only" | Accepted. The closing-note facts no longer make a claim about who can reach the path; they give the cost and the missing gain in access. |

## ai-gateway/gemini/gemini-4-neon, non-blocking

| Point | Answer |
|---|---|
| History: 6f87f310, 2942f8bc, 1f590d4d; drop the #985 analogy | Accepted, confirmed with `git log` (2019-09-15, 2017-06-14, 2026-09-29). |
| D against the handler and C3.7 | Accepted, under D: Set only, the condition in two handlers or shared. |
| Live body: lab names; disclosure; tracker update | Accepted, in "What C needs". FACTS.md lists the names found in the body. |
| Four sentences failing D0 | Accepted; the plan is rewritten with shorter sentences. |
| Evaluate whether stamping protected tags crosses a boundary beyond what `admin-global-rwx` already grants | Done in "Is it a security issue", including the case nobody showed: a writer that is a different, less trusted qube than the creator, which needs rules an administrator writes. |
