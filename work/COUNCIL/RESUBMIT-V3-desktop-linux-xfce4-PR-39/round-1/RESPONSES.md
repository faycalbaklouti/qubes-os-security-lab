# RESPONSES, round 1 (plan), RESUBMIT-V3-desktop-linux-xfce4-PR-39

Author: Claude Opus 5.5. Critic: GPT 6.3 Astra (one valid critique, 4 blocking, 8 non-blocking).

## BLOCKING

1. Text A drops the trace folds. Accepted in part. The lane brief (15 Dec, the user's "Decisive lines only") says the testing fold holds three to five plain sentences and at most the decisive verbatim lines, with the full logs on the proof page. AGENTS.md 6a says the same: the folds quote only the few lines that prove the before and after results. So the body keeps the bold "Testing and verification" fold, with the command and the decisive before and after lines from e2e.log (stock run 1 and fix run 3) in it. I didn't add four separate plain folds for before, after, regression and CI. The brief caps the decisive lines, and the regression and CI results are one sentence each with the full log linked. FACTS.md now gives the writer the decisive block and says to put it in the fold.

2. Text A removes both screenshots. Accepted. The pair is back in the testing fold, each with a one-line caption. I checked both by eye on 16 Dec. `1-stock-ctrl-alt-l.png` is the full 1280x800 dom0 screen with the "Log out user" dialog. `3-fix-unlock-prompt.png` is the full screen with the xfce4-screensaver unlock prompt. They're the same files at tracker 41542be (unchanged at the tracker's HEAD). FACTS.md lists both permalinks.

3. Tree identity as sufficient evidence of coverage. Rejected, with evidence that the cases are already covered on this tree. The tree is 838f32e1 = the proof build 2649e04 (w2 logs/tree-check.txt), and the proof's e2e.log has every case asked for:
   - existing (upgraded) profile: run 3, where update-xfce-config step 4 ran at the next login, then "The screensaver is active" after Ctrl+Alt+L, and the unlock prompt (screenshot) on the next key;
   - new profile: run 5, step 4, Ctrl+Alt+L, "The screensaver is active";
   - user-changed binding: run 4 case A, where `<Control><Alt>L` bound to xfce4-terminal stays xfce4-terminal after update-xfce-config, at step 4. A later login can't change it: `update-xfce-config` runs each step once, guarded by `UPDATE_CONFIG_DONE -lt 4`, and run 4 case C shows a second run changes nothing.
   The lock really engages: `xfce4-screensaver-command -q` reports active, and the unlock screenshot shows it. No case is missing, so there's no new lab run. DECISION.md already states that the tree matches. This answer is added to it.

4. Plan written after the implementation. Rejected as a process point, with the reason. This is a rework of an open PR whose code already existed. The brief says the plan round of step 2 covers the code and the text, and it requires the code to be rewritten in this lane because the IF9 transcript is missing. The commit a5444463 is the candidate this plan describes (option A). The shape round reviews the exact tree before anything is queued, and the body is written from FACTS.md and the final diff only after the shape round. The chosen option equals the candidate, so there's nothing to implement differently.

## NON-BLOCKING

1. One commit, step 4 with the existing helper; reject B and C. Agreed, no change.
2. "logged out" in the step comment. Rejected for this revision. The comment names what the bound command does: `xfce4-session-logout` is the logout command, and "logged out instead of locking" is the reason for removing that binding. Changing a comment-only line would make a new tree, which needs a new CI run and, under the proof rules, a new nested-lab run, with no change in behaviour. The commit message and the body describe the observed effect exactly ("opens the logout dialog").
3. Lead with the symptom, then "Xfce treats the two shortcuts as the same key combination", then existing profiles. Accepted. It's in FACTS.md as guidance for the writer.
4. "Existing installs, the reporter's included" generalizes. Accepted. PLAN.md now says "existing profiles that still have the conflicting binding", and FACTS.md doesn't claim knowledge of the reporter's settings.
5. The guide's median is data, not a rule; drop the Ctrl+Shift+L aside. Accepted. The PLAN's sentence now reasons by content. FACTS.md moves Ctrl+Shift+L into the untested-scope or limits line, as one clause only.
6. Release4.3: drop the offer, keep the dependency fact. Accepted. FACTS.md says "Backporting to release4.3 needs df3423e first", with no offer.
7. Title equals the commit subject; provenance only with a source. Accepted. The subject and title match apart from the tag. The Fedora provenance now has its source: the f23 `libxfce4ui-4.12.1-keyboard-shortcuts.patch` adds the line, and upstream 4.12.1 and 4.18.6 don't have it (both fetched 16 Dec). FACTS.md links them.
8. `Fixes` below the folds, disclosure last, saying what AI did and what was checked by hand. Accepted. The disclosure sentence is added by this lane after the prose round, from the records.
