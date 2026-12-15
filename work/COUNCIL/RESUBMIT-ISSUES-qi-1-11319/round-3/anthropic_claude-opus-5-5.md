BLOCKING: none

NON-BLOCKING:
- The untested sentence names three untested ways out: "Reloading the rules with `qvm-firewall personal --reload`, or restarting the qube or sys-firewall, should also remove the expired rule. I didn't test those cases." D6 row 5 allows one untested item in the visible text, and D3.7 asks for "the one limitation". The round-2 and stopped-run answers settled that the untested cases are shown as untested. No one has checked them against row 5 yet. Neither the claim nor the workaround needs them: the summary's "until qubesd next writes the qube's rules to sys-firewall" is backed by the code, and the tested re-save is the workaround. | Keep one case, the one a user can do without a command: "Restarting the qube should also remove it, but I didn't test that." Or keep the sentence and give the row-5 reason in the lane note.
- The model line's review list and writers have to match the run that ships. This run's third critic is Gemini 4 Neon, which returned an empty file in rounds 1 and 2. Since 15 Dec, revisions are written by Fable 5.1 or Opus 5.5 while Fable 5.2 is constrained (AGENTS.md section 2). | Add Gemini 4 Neon to "review by ..." only if its critique in this run is valid. If a later revision is made from this round, name its actual writer in "text by ...". Finding and verification already match `RESUBMIT-ISSUES-qi-1/in/attribution.json` ("finding by Gemini 4 Carbon, verification by Kimi K3").

CHOICE: Option A, amended, as the body already does it: grounds first in Brief summary, pasteable numbered steps, the decisive lines in Actual, a cause permalink, the tested workaround, a pointer to the fix PR, one fold of this issue's own stock run, then the model line and the disclosure. Maintainers would prefer it for four reasons. ben's steer of 12 Dec says the open PR (QubesOS/qubes-core-admin#999) carries the explanation and the after-fix proof. ISSUES.md rule 8 and D3.7 limit Additional information to a workaround, a cause pointer, the PR link and one folded trace. D4.1 asks a `sec` issue to open with attacker, boundary, precondition and what was shown. Options B and C would bring back the lab-vocabulary folds (D6 row 8) or the code names in the summary (D6 row 3).

Facts I checked against the sources:
- `load()` sets no timer at v4.3.53. `save()` is the only caller of `call_later`, and `qdb_entries()` skips expired rules. This matches the linked lines L528-L640 at 16d5a73.
- `--reload` exists in `qvm_firewall.py`.
- The fold is identical to lines 3-101 of the linked trace file (byte-for-byte compare).
- The Actual excerpt, the qube address, `<ADDR>` = 10.0.2.2, the "+17s" before the restart, and the filtered pings after the workaround all match the trace.
- The release line follows ISSUES.md rule 3.
- The issue has no comments. marmarek's reviews on #999 quote nothing from the issue, so no quoted sentence was changed. I could not read the bodies of the cross-referencing issues #11318, #11321 and #11395 because the GitHub API rate limit stopped me.
- The title's `component:` prefix goes against D3.3. The brief rules out a title change, and earlier rounds already settled this, so I don't raise it again.

VERDICT: ready after the non-blocking changes
