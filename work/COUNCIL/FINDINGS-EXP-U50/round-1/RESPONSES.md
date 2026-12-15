# Round 1 responses (FINDINGS-EXP-U50, prose, six tracker pages)

Critics with valid answers: GPT 6.3 Astra (8 blocking, 10 non-blocking), Gemini 4 Neon (9 blocking, 10 non-blocking). Gemini 4 Carbon timed out after 900 s and gave no critique. Size before revision: docs-prose.patch 52,839 bytes.

## GPT 6.3 Astra, blocking

A1. "the user's next Enter approves it"; "without the user ever seeing" vs. 84.5% on AwesomeWM. Accepted. Title is now "... so that a later Enter press approves it". The grounds say the guard of about one second runs out first and that the next Enter press after that approves. Coverage is split: fully covered on Xfce, i3 and the interface qube, all but its left edge on AwesomeWM. Same change in the prompt proof README lead.

A2. "it ignores keys and clicks in its first second" vs. 0.951 to 0.993 s and the 0.95 s approval. Accepted. All pages now say "about one second", with the measured 0.95 to 0.99 s in the dom0 runs where it matters.

A3. Untested Whonix rules and the priority basis. Accepted for the wording: the page names the one shipped rule that ran (`qubes.OpenURL`), says the run used a Fedora test qube with the `anon-vm` tag, and labels `qubes.OpenInVM` and `qubes.StartApp` as same-form rules that were not run. Rejected for the priority: the lane brief says the verifier's verdict wins where it corrects the finder, and the verifier set `sec:mid` because of the default sys-usb mouse rule. The classification row keeps that verdict and says plainly that its basis was read in the code and not run, so the reader sees the evidence tier of each part.

A4. Second check, stand-in window, leftover locker, PR conclusion. Accepted. Rechecking arm6 showed more than the critic said: the locker reported "active" at its last query and was never deactivated, and its full-screen window is mapped at the top of every arm's stack, so the session was probably locked, unseen, during arms 1 to 5. The proof README and the audit page now report the stacking order as observed, name the stand-in and the locker, use no focus result, and drop "doesn't depend on that window". The #193 statement is narrowed to the code reading (it changes only windows held in a window-manager frame) plus "the approval test was not repeated with that build".

A5. "none of their proposals would stop it as written" vs. the #6768 row. Accepted. The intro now says none of the issues describes finding 1, and that the 2021 plan in #6768 would protect the prompt if it were implemented.

A6. VNC proof: "built the way qvm.sys-gui-vnc builds one", "behaved like dom0 in every check", harness disclosed late. Accepted. Now "set up by hand after qvm.sys-gui-vnc", "behaved like dom0 in every check that ran in both", the two privileged-harness rows are introduced before the table, and "the same configuration" is gone from "Not tested".

A7. "One bug without a security impact" / "No security impact is claimed". Accepted. The lock-screen pages now state the disclosure first ("the desktop shows while the session stays locked") and then the classification reason: no way for a qube to cause the restart was found, so no impact under the Qubes threat model is claimed. The tracker-only disposition stays separate.

A8. "The screenshots show the original test names". Rejected with evidence. The proof rules for shared hosts say: "keep the unique e2e-<lane>-* names, and map them to role names in any excerpt meant for publication (say so in the proof README)" (rules/PROOF-RULES.md, step 3). Screenshots and the video are real whole-screen captures and may not be altered (AGENTS.md media rules forbid edited or simulated captures). The text files were mapped, and each README says the captures keep the test names. Published proof folders already keep such names even in their raw logs (for example 203 files in proofs/QubesOS__qubes-core-agent-linux__forwarding-waits-for-firewall), so these folders are stricter than the existing ones.

## GPT 6.3 Astra, non-blocking

- Lead with effect and affected users: partly accepted. The tracker rule puts "Security grounds:" first for security items (the published advisory 75 does the same), so the grounds stay first, but they now open with the effect and end with who is affected.
- Classification narrative: accepted. The review-count sentence and "model family" phrasing are gone from the body; the folder reason is now the effect shown in a default installation. Model attribution stays in the closing line.
- "Verify the fix" heading: accepted, now "Verify the workaround". The untested alternative now says "not tested" before its description, and has no copy-paste block.
- "I ran these commands as written": accepted. The instructions are separate from the record, `<QUBE_NAME>` gets a one-line explanation, and the run is now a published log (logs/affected-check-2026-12-15.txt).
- Audit notes lead and scheduling detail: accepted. The page opens with the finding; "because no private test lab had room" is gone. The KDE count stays, now linked to its dnf log.
- Corrections section: accepted as compact; heading is now "Claims corrected or withdrawn".
- Desktop proof: accepted. #193 is linked and named by its effect, and the panel statement is limited to the three tested desktops.
- "interface qube" and American spelling: accepted across all pages; "GUI domain" stays once per page next to the new term, and literal names and quotations are unchanged.
- Fold inventories: partly accepted. File inventories are now short tables, which also answers the identifier-density warnings; folds were not added, because the visible lists are short.
- Mechanical check: see Neon N9.

## Gemini 4 Neon, blocking

N1. Lane ID in docs/audits/exp-u50-2026-12-14.md and "run r11" in the advisory. Rejected for the path, accepted for the run label. The brief fixes this path ("docs/audits/exp-u50-2026-12-14.md"), and the audit page of the parallel audit uses the same pattern (docs/audits/exp-u46-2026-12-14.md); renaming is the orchestrator's call. The page text itself carries no lane ID. In the advisory, "run r11" became "the first workaround run", with a link to its log.

N2. wm-crash frames contradict wm-crash-wm.log. Accepted, the critic is right. The signal hit at .941; frame 8 (+0.04 s) still lists the old xfwm4 with framed windows; frame 9 (+0.27 s) lists the new xfwm4 with bare windows; frame 10 (+0.57 s) framed again but still black; frame 11 (+0.77 s) shows the desktop. The table row and the paragraph now say exactly that.

N3. Whonix run conflated with a Whonix disposable. Accepted. The advisory now says the run used a Fedora test qube with the `anon-vm` tag and a Fedora disposable template, and that on a Whonix workstation qube the same rule would start a Whonix disposable.

N4. Video linked as a repository file. Rejected as out of this lane's reach, with a mitigation. This lane has no credentials and may not upload (brief: "never push, post or publish yourself"). The WebM stays in media/ as the original, the README link now says it downloads, and SUMMARY.md asks the publisher to upload it with gh_attach.py and put the bare attachment URL in its own paragraph.

N5. Unsourced 318 and unlogged "I ran these commands". Accepted. The 318 comes from a dnf transaction summary ("Installing: 318 packages", "1 GiB extra"), now published as proofs/QubesOS__qubes-gui-daemon__i3-and-awesome-desktop-checks/logs/kde-size.log and linked. The affected-check run is now logs/affected-check-2026-12-15.txt in the prompt proof folder.

N6. Review-loop narration and an editing diary. Partly accepted. Model families and review counts are gone from the advisory body; it says "an independent verification" and keeps models in the trailer line. The corrections table stays: the brief requires "downgraded and refuted claims (with the reason)" on this page and that "where the verifier corrected the finder, the verifier's verdict wins and the page says so". It is shorter now and headed "Claims corrected or withdrawn".

N7. Fix options in present indicative. Accepted. All three now use "could".

N8. Framing openers on five pages. Accepted. Each of the five pages now opens with its finding in a main clause; the GUI-domain definition left the lead.

N9. Fourteen style-check warnings. Accepted for the fixable ones. Package lists and file inventories are now tables, the reproduction commands are fenced code blocks, and the services sentence is split. The S6 warning on the Models line stays: that line has a fixed form.

## Gemini 4 Neon, non-blocking

- Untested second workaround: accepted. The copy-paste block is gone; the prose says it was not tested.
- Menu and tooltip runs: accepted. A controls row now covers t09 or-menu, t09 or-tooltip and r06: these pressed only Escape and test no approval.
- 98%: accepted, now "98% of the screen width and height".
- "0 to 31 ms": accepted, narrowed to the five focus-triggered runs with full logs (1 to 31 ms), with the popup-first and fallback cases named.
- Workaround screenshot and arm3 "no": accepted. The sheet is linked beside the workaround row, and arm3 has a note that the managed popup took the focus, as managed windows do.
- Unlinked references and bare #N link text: accepted.
- Not-a-QSB note: accepted, in the classification row.
- Possessives, pronouns, heavy subjects, tense: accepted where they occurred in rewritten sentences; the impact summary keeps present tense, with past tense for the runs.
- American spelling and "interface qube": accepted (see Astra).

## Choice

Both critics pick option 1 of the fix state (qubes-guid keeps dom0 windows that ask to stay above over qube override-redirect windows). The advisory now presents it as the direction of the plan in QubesOS/qubes-issues#6768, which Marek called a good idea, described as a proposal and not as a commitment or a tested fix. The tested workaround stays ahead of the fix state.
