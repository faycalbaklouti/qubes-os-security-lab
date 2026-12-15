# Council EXP-U63-F01-ISSUE, round 1 (plan): responses

Author: Claude Opus 5.5 (`anthropic/claude-opus-5-5`). Critics that answered: GPT 6.3 Astra (`openai/gpt-6.3-astra`), Gemini 4 Neon (`ai-gateway/gemini/gemini-4-neon`) and, as the spare, Gemini 4 Carbon (`ai-gateway/gemini/gemini-4-carbon`); the council summary lists the models that actually answered. Claude Fable 5.2 returned an empty answer, which counts as not done. All three valid critics chose option A.

## GPT 6.3 Astra

| Point | Outcome |
|---|---|
| B1: policy decisions conflated with completed calls | Accepted. The summary leads with the live `qubes.GetDate` result. The text says the policy for `qubes.OpenURL`, `qubes.OpenInVM` and `qubes.StartApp` to a non-Whonix qube changed from `deny` to `ask`, and that only `qubes.OpenURL` was run live, where it brought up the confirmation prompt. |
| B2: reproducer without the before/after comparison | Accepted. The steps check the tags and `qubes.GetDate` before the change, change the template, show that `active_template` is unchanged, repeat both checks, and end with the restore step. The steps will be run exactly as written before the text goes to round 2, and their output goes into the fold. |
| B3: release, cause and Kicksecure claims beyond the evidence | Accepted in part. The release line names the build and packages instead of "default install". The cause sentence links the lines at commit `fb2b66d8`. The R4.3 sentence links `release4.3` `appvm.py` lines 131-139 and says it comes from reading the code. Rejected in part: the Kicksecure add-on was run live (log `13-f01-K.py.log`, which was not in this round's context) with a Debian template marked `kicksecure=1`. The text keeps that apart from the Whonix result and says no Kicksecure template was tested. |
| B4: notification claim not shown | Rejected, with evidence. The full-screen dom0 screenshot taken during the run (`f01-A3-ask-prompt.png`, visually checked) shows several "Denied: sdwdate-gui.ConnectCheck from anon-whonix to sys-whonix" notifications, and the policy daemon logged one denial per second from 04:51:43 to 04:54:23. The screenshot goes into the proof folder, and the text links it. |
| B5: fix alternatives presented as sufficient | Accepted. The issue asks one direct question about which code should own the change and presents no implementation. The test-only experiment stays in the proof folder. |
| B6: filing eligibility not shown | Accepted and done. The introducing change is QubesOS/qubes-core-admin-addon-whonix#31 (ben-grande, merged 16 Oct, "For: qubes-issues#8070", "Untested"). The feature issue qubes-issues#8070 is closed. A search of qubes-issues for "deferred template" (19 results) and an organisation-wide search for "active_template" (65 results) found no report of the tag change. Two later deferred-template defects were filed as separate issues and fixed (#11182, #11190), so a separate issue matches how the project handles them. |
| NB: title | Accepted in substance. New title: "Running Whonix qube loses Whonix policy rules on template change [sec:low]" (63 characters before the tag). |
| NB: summary opening | Accepted. The opening clause names the attacker and the effect. |
| NB: "until shutdown" | Accepted. The text says "while the change is pending" and states that after shutdown the qube runs the new template. |
| NB: reverse direction | Accepted. One sentence: `sys-whonix` answered the Fedora qube's previously refused `sdwdate-gui.ConnectCheck`. `whonix.NewStatus` is not counted (exit 127). |
| NB: `gui-events-max-delay` | Accepted. Proof folder only. |
| NB: kind, priority and mention | Accepted. `sec` stays. The priority is provisional `low`, for the priority judge, who also gets the GPT verification read (EXP-U63-VERIFY-F01F02), which rated it `mid`. The template follows the judge's rating. @ben-grande is mentioned under Additional information. |
| NB: fold and proof division | Accepted. |
| NB: trade-off wording | Accepted. The writer's availability is removed from the plan. |

## Gemini 4 Neon

| Point | Outcome |
|---|---|
| B1: live execution overclaimed, "until shutdown" | Accepted (same as GPT B1 and the "until shutdown" point). |
| B2: unverified notification string, no verbatim block | Rejected in part. The string is visible in the verified full-screen screenshot (see GPT B4). Accepted in part: Actual gets a short verbatim block (the `qubes.GetDate` output before and after, and the tag list), `sdwdate-gui` is named by its project name, and there are no semicolon chains. |
| B3: Kicksecure not separated | Rejected in part. Kicksecure was run live (log `13-f01-K.py.log`). Accepted in part: it gets its own sentence that names the stand-in template. |
| B4: release heading and versions | Accepted. The release line reads "R4.4 development build: `qubes-core-dom0` 4.4.1-1.99 (`main` fb2b66d8), `qubes-core-admin-addon-whonix` 4.4.0-1.4, `qubes-core-admin-addon-kicksecure` 4.3.2-1.6". These are the project's own `current-testing` packages; "overlay" in our logs refers to the lab disk, not to the packages. |
| B5: scrub the folds, fold case B | Accepted for scrubbing: the fold comes from a fresh run of the issue's own steps, which prints only the commands and their output (no lab names, KSM or paths). Rejected for a second fold: D3.7 calls for one fold with the observed trace. The reverse direction is one sentence in the visible text, and its trace is on the proof page that the text links. |
| B6: title and summary form | Accepted. The title is under 70 characters. The summary's first sentence has no code identifiers and no semicolons, and the limit sentence comes last. |
| B7: steps | Accepted (same as GPT B2). The prerequisite names the Whonix templates created at installation. Each step says whether it runs in dom0 or in the qube. A `qvm-open-in-vm personal https://example.org` step from the qube shows the prompt. The run-as-written check covers all of them. |
| NB: Expected without a design source | Accepted. Expected cites qubes-issues#8070 and addon-whonix#31 ("the active_template should be preferred in favor of the template property") and drops the parenthetical. |
| NB: cause pointer | Accepted, with commit permalinks. Named disposables are left out because they were not tested. |
| NB: design choice as a question | Accepted. |
| NB: `gui-events-max-delay`, `whonix.NewStatus` | Accepted the removal of `gui-events-max-delay`. Rejected the `whonix.NewStatus` mention: the call exits 127 because the gateway has no such service (`05-probe.sh.log`: absent from `/etc/qubes-rpc` and `/run/qubes-rpc` in `sys-whonix`). |
| NB: "move" | Accepted. The text says "adds" and "removes". |
| NB: operational details | Accepted for the plan: GraphQL `createIssue` with `issueTypeId` `IT_kwDOAJvXVc4AEsbi` and the template that matches the judge's rating, the proof link as a commit permalink, the `Models used:` line after the fold and above `Written with AI assistance.` |


## Gemini 4 Carbon (spare critic after Fable 5.2 returned nothing)

| Point | Outcome |
|---|---|
| B1: release heading and tested versions | Accepted (same as Neon B4). |
| B2: scrub the fold | Accepted. The fold is the output of the issue's own steps run as written (`80-f01-issue-steps.sh`), which prints only the commands and their output. The boot ID and the run header stay in the proof folder. |
| B3: Kicksecure qualification | Accepted. The sentence names the Debian template marked `kicksecure=1` and says no Kicksecure template was tested. |
| B4: design source; named disposables | Accepted for the source: Expected cites QubesOS/qubes-core-admin-addon-whonix#31 and QubesOS/qubes-core-admin-addon-kicksecure#3 (both by ben-grande, merged 16 Oct, for qubes-issues#8070, marked "Untested"; checked through the API on 15 Dec). Rejected for named disposables in the issue: `DispVM.on_property_set_template` follows the same order in the code, but named disposables were not tested. That goes into the proof folder as a note. |
| B5: prose of the plan's summary | Accepted. The text uses short sentences without semicolons, has no identifier in the first sentence, uses present tense for behavior and past tense for the run, and puts the limit in its own sentence. |
| NB: title | Accepted (see GPT NB: title). |
| NB: steps | Accepted. The steps are numbered, one action each, and say where each command runs. The run-as-written check drives the in-qube commands through `qvm-run -p` from dom0 with stdin from `/dev/null`, and the fold says so. |
| NB: Actual | Accepted. The sentences are split, `sdwdate-gui` is named directly, and Actual gets a short verbatim block. |
| NB: design question | Accepted. One direct question to @ben-grande. |
| NB: reverse-direction parenthetical | Accepted: no parenthetical, and `gui-events-max-delay` goes to the proof folder. Rejected the `whonix.NewStatus` mention (exit 127, see Neon NB). |
| NB: links for maintainers' preferences | Accepted. PLAN.md now links them. |

## Decision

Option A: file the issue on qubes-issues with the design question and the mention, and send a PR once the maintainer picks the owner of the change. Not queued by this lane: the priority judge decides whether to file before R4.4 is released.
