# RESUBMIT-CODE-anaconda-addon: SUMMARY

This lane checked our open PR QubesOS/qubes-anaconda-addon#30 against the rules of 14 Dec 2026, as its code author. The result: the code stays as it is, the shape round on its exact tree is clean, and a pr-keep item is queued so the body can be written again from FACTS.md. This session (15 Dec) ran on Claude Opus 5.5, the writer gate's choice while Fable 5.2 access is constrained.

| PR | keep or rewrite | diff before and after | tests | proof | queue item |
|---|---|---|---|---|---|
| [QubesOS/qubes-anaconda-addon#30](https://github.com/QubesOS/qubes-anaconda-addon/pull/30) | keep: head `10761f1d`, tree `51f5b225`, no new commit | 1 file changed, 3 insertions(+) before and after (same commit) | The repository has no test suite. GitLab pipeline 3190551200 passed (sources, build, install, repro for host-fc41). `py_compile` is clean. Internal stub harness: base 3 failed, head 7 passed, reverted 3 failed. | Existing end-to-end proof at tracker commit `608db4e1`; its patched RPM's `qubes_os.py` is the PR head's file byte for byte. Nothing new to publish. | `JUDGE-QUEUE/items/RESUBMIT-CODE-anaconda-addon-30.json` (kind pr-keep) |

## Why keep

`QubesOsSpoke.apply()` owns the state: it copies every check box of the graphical Qubes OS screen into the setup service, and it lacked only the keyboard box's line. The PR adds that one statement, written like the mouse line above it. No second place does the same job (`self.qubes_data.allow_usb_keyboard =`: 0 places on base, 1 on head), and no smaller change fixes the bug. The repository has no fixtures, so the PR carries no test. `main` hasn't moved (`d19b7de`), CI passed, and the PR still merges cleanly with the other open PRs on the same file (#27, #28, #29). No maintainer has reviewed or commented. The one thread, ryrona2's parentheses question, was answered and closed with "Okay.", so no reply is owed and there is no `reply_file`. Claude Fable 5.2 wrote the change again from `main` on 14 Dec and got the same bytes. Details: `PR-30/DECISION.md`.

## Shape round

`COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1` on tree `51f5b22529273bfb2925b467ab387565e5f9703c`: RESULT clean, 0 blocking points. GPT 6.3 Astra (OpenAI) and Gemini 4 Neon (Google), two families other than the code's author, both said ship with nothing to remove. The slot configured for Claude Fable 5.2 was answered by Claude Opus 5.5 after a provider fallback. That is the author's own model, so it counts only as an extra read; it also said ship. RESPONSES.md answers every point, and TREE.txt records the hash. `style-check --kind shape` and `--kind commit-msg` gave 0 failures and 0 warnings.

## Who wrote what

| step | model |
|---|---|
| finding | unknown (the attribution record names no finder) |
| verification, 12 Dec live first-boot runs | Claude Opus 5.5 |
| patch `10761f1d`, 12 Dec | Claude Opus 5.5; Claude Fable 5.2 wrote it again on 14 Dec, byte-identical |
| decision, facts, push.md, bundle, queue item, tracker notes, this summary (15 Dec) | Claude Opus 5.5 |
| shape review | GPT 6.3 Astra, Gemini 4 Neon (plus Claude Opus 5.5 in the Fable slot) |
| PR body | to be written by the prose step from `PR-30/FACTS.md` |

## For the judge and the orchestrator

- What the judge does with the item: have the prose step write the body again from FACTS.md (the current body has 485 visible words; the repository's merged-PR median is 11.5), run D6 and `style-check --kind pr-body`, keep the title `Save the USB keyboard choice in initial setup [sec:mid]`, and edit the body in place once. No push, no reply.
- Tracker notes, not submitted (`PR-30/TRACKER-NOTES.md`): the text-mode initial setup has no keyboard option, and systems installed before the fix keep `allow` (a candidate WORKAROUNDS line, not yet run).
- No proof-for-publish folder: the published proof stays valid for this tree.
- Duplicate check: our only items for this topic are #30 and QubesOS/qubes-issues#11408. No other revision or keep item for #30 exists.
- Host correction: this lane runs on aws4 (boot_id `f5499e3c-8777-430a-b19c-e05bdad32330`), not aws2 as the brief says. Details are in NOTES.md.
- No VM, qube or lock was started; nothing is left running. No GitHub API call was used: the snapshot, `git fetch` and GitLab's API were enough.
