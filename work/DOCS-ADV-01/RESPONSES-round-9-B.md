# Round 9, part B: answers (05-HIGH, 05-MEDIUM, 06-MEDIUM)

Author of the fixes: Claude Opus 5.5, 15 December 2026, 22:50 to 23:00 UTC. All three critics answered.

## Blocking points

| # | Critic | Point | Outcome |
|---|---|---|---|
| 1 | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon | 05-MEDIUM: the unit test does not test copied rules, despite its name. | Fixed: "[`test_invariants.py`] reproduces the missing timer on stock code, for rules that `qubesd` loads from disk. The test is `test_2_firewall_expire_timer_dropped_on_load_and_clone`. Despite its name, it doesn't copy rules into a disposable." The test body (lines 193 to 236) only reloads `qubes.Qubes` and never calls `Firewall.clone()`. My round-8 wording came from the test name; that was wrong. |
| 2 | GPT 6.3 Astra | 05-MEDIUM: the page says the final backport changes the same lines as the pull request, but the linked comparison is with commit `b9dea620`, not with the head `31f2251218f7`. | Fixed: "The final backport adds and removes the same lines as the [commit for `main`] in the proof folder. On 15 December 2026 the pull request, at head `31f2251218f7`, had the same added and removed lines as that commit." Checked at 23:00 UTC: the snapshot's `QubesOS__qubes-core-admin__999.diff` (taken 21:43 UTC, `headRefOid` `31f2251218f7...`) and `0001-firewall-schedule-rule-expiry-on-load-and-clone.patch` have the same 125 added and removed lines, in the same four files; only the hunk headers differ. The commit file is now linked. |
| 3 | GPT 6.3 Astra | 05-MEDIUM model line: the proof notes don't say who ran the tests. | Fixed: "The [proof folder of the pull request] credits Gemini 4 Carbon with the finding and names the models of each later step." (Proof README line 192 lists verification, patch, code review, log packaging, text and text review.) |
| 4 | Gemini 4 Carbon | 05-MEDIUM: "Observed live once" on the disposable row, though the #999 proof repeated it. | Fixed: the row now says "First observed live before any fix, on 5 December 2026 ...", and a new row follows: "A named disposable keeps the access too / Shown live on the stock package in both stock runs of the [proof folder], on 14 December 2026: 3 of 3 pings passed 8 s after expiry." (Proof README, case B: "rule kept, 3 of 3 pings pass"; "Both stock runs gave the same results".) The new row keeps the table under the 400-character row limit. |

## Non-blocking points

- GPT and Carbon, 05-MEDIUM, the double negative on the file search: now "The search can miss temporary rules that exist only in memory or in other qube directories."
- GPT, 05-MEDIUM, "which also schedules the expiration again": now "save the rules again with the commands above. Saving also schedules the expiration again."
- Neon, 05-MEDIUM, "Who is affected" leaves out disposables: added "A disposable is affected too if it is created from a disposable template while a temporary rule of that template is active."
- Carbon, 05-MEDIUM, "has the runs": now "records the runs before and after the change, and compares the two revisions."
- GPT and Neon, 05-HIGH model line: now "The [proof notes] of the second series name the models that ran its tests, wrote the notes and reviewed them." (proof198 line 64.)
- Carbon, 05-HIGH, "took the place of": now "A test program replaced the audio agent in a throwaway qube." Neon, the seventh bullet of the fix list: now "It corks, flushes, clears the read callback and disconnects `rec_stream` immediately on detach."
- Carbon, 05-HIGH, "take two precautions": kept; it is plain English and names what follows.
- GPT, Neon and Carbon, 06-MEDIUM, the backport table showed two branches: it now says "applied XSA-546 directly to three branches" and has the row `stable-6.12` / `d5af5f4db6` / `6.12.120-2`. qubes-linux-kernel: `d5af5f4db6` "Apply XSA-546 patch", Marek Marczykowski-Górecki, 10 December 2026 13:27 +0100, on `stable-6.12`; the two other rows are his commits of the same hour.
- Neon and Carbon, 06-MEDIUM, code font on `6.18.66-2` in the XSA-547 paragraph: now plain, like the other versions in that paragraph.
- GPT and Neon, 06-MEDIUM, "That puts the defects inside the Qubes threat model": now "That puts the multicast race inside the Qubes threat model, and QSB-129 covers it. The live test demonstrated that race. According to source analysis and test harnesses, the other two defects can at most hang or crash the net qube." The page's own defect table rates them "At most a hang" and "At most a crash".
- Neon, 06-MEDIUM, semicolons in three fold bullets: split into sentences.
- Carbon, 06-MEDIUM, `sys-whonix` in the W11 sentence: kept. The sentence names the default net qubes; the default vCPU count of `sys-whonix` is not in the audit's sources, so the page doesn't state it.
- Carbon, folding the history of the withdrawn patches: kept visible. The warning and its reason are what a reader who has the old patch needs, and both paragraphs are short.
- GPT, the review guide's style-check FAIL on 06-MEDIUM: it is in the comments of a verbatim command block (`M4-01`, `M4-04`, `M4-03`), which stays byte for byte. SUMMARY.md lists it.
- GPT, stale context screenshot: round 10 gets new renders of the reviewed tree.
