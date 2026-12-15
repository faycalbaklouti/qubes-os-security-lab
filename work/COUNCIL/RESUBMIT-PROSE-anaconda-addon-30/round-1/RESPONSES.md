# RESPONSES: council RESUBMIT-PROSE-anaconda-addon-30, round 1 (plan)

Author: Claude Opus 5.5 (anthropic/claude-opus-5-5). Valid critiques: GPT 6.3 Astra (3 blocking), Gemini 4 Neon (5 blocking). Gemini 4 Carbon timed out (900 s) with no critique, so it counts as not done.

Evidence used below: the repository's PR data (STYLE-PROSE-PRS/data/pr_features.csv): n_images is 0 for all 30 PRs of QubesOS/qubes-anaconda-addon, has_table is false for all except ours (#30), and #15, where marmarek added this keyboard box (5574ba8, QubesOS/qubes-issues#7674), has 21 visible words. Code on main d19b7de: the box label is "Automatically accept USB keyboard (discouraged if non-USB keyboard is available)" (gui/spokes/qubes_os.py line 543), the box depends on the sys-usb box, the sys-usb box is replaced by a disabled one when started_from_usb() is true, and the keyboard start value is bool(usb_keyboards_detected) (service/qubes.py line 116).

## Gemini 4 Neon

B1 Security grounds miss what the attacker controls and the cross-boundary effect in modal form. Accepted. Paragraph 2 now names the compromised sys-usb as subject, says it controls the keyboard input it forwards to dom0, gives the effect with "could" (type commands into dom0 as the user), and keeps the shown evidence (dom0's policy decision) apart from the untested typing.

B2 The label claim is unverified, and "non-default" is missing. Partly accepted. The label is not a guess: it is the box's own text in the repository (line 543 on main), so the body quotes it and links that line, which puts the claim on a page the text links (D6 row 9). "Non-default" is added from FACTS G3, and the sys-usb default gets its exception from FACTS W1 (unless Qubes OS runs from a USB disk).

B3 Model line plan narrates internal stages. Accepted. The body carries one plain line with steps and model names only, no dates, stages or semicolons, and every review model comes from the council records and the transcripts' model mix (code lane: Claude Fable 5.2 on 14 Dec, Claude Opus 5.5 on 15 Dec; shape round: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; this council's valid critics). The text model is the model that writes the final text (this session: Claude Opus 5.5, checked against its own transcript before queueing).

B4 Folds excerpt silently and call it verbatim. Accepted in the form the critic offers for long logs. The three first-boot logs are 102-107 lines each, mostly sections that don't bear on the claim (qubes.xml dump, /var/log listing, salt directory, the full addon journal), and they carry an internal mount name and the lab host's user name. Each fold now says "excerpt", keeps the section headers, marks every skipped span with a `...` line, keeps the file-hash line with only the mount point cut from its path (said in the lead), and links the full log. The reboot checks (logs 44, 45, 46) are shown complete. The old body's `$ command` lines are gone, which settles FACTS V9.

B5 Repetition across sections; prefer prose to the table. Accepted. Each fact appears once: paragraph 1 the symptom, paragraph 2 the grounds with "shown" pointing to the test, the verification paragraph the three results in three short sentences (no table; the repository has none, see above), one regression sentence, one limitation, the proof link.

Non-blocking: W12 possessives fixed (no 's on dom0, sys-usb or the table header); S6 semicolons split; W1/T1 sentence 1 names the box by its label in a main clause; S4 code behaviour in present tense; T6 runs are labelled stock and patched, never "this PR" as a subject; W11 at most two code spans per sentence; W3 and L1 added to the dropped-facts list with reasons; "worked in all runs" replaced by the concrete checks; the behaviour change is stated as what the user sees; #27 dropped (see GPT below); "finding by unknown" becomes "finding by an unknown model", which keeps the brief's wording and reads as plain English.

CHOICE (Option C amended) accepted: results in prose, no table.

## GPT 6.3 Astra

B1 Folds from the original logs, keep hashes, CI fold, resolve V9. Accepted: folds are cut from the published logs at 608db4e1 (each kept line checked to exist in the log), the hash lines stay with the mount point cut, a fourth fold carries the CI record (the GitLab API calls and their output for pipeline 3190551200, with job links), and V9 is settled as in Neon B4.

B2 Screenshots of the greyed-out sequence (D2.7, #366). Rejected, with evidence. The fix changes what setup saves, not what the screen shows: the screen, its labels and its start state are the same with and without it, and the security result is dom0's policy, which the text and folds show. The one visible difference (the greyed-out sequence) follows from get_selected(), which the mouse box already uses, and the text states it in one sentence with that reason. #366 is marmarta's rule for desktop GUI PRs whose purpose is a visual change; this repository's PRs carry no images at all (0 of 30), including #15, which added this very box. If a maintainer asks for a capture of the sequence, it can be made then.

B3 "worked in all runs" too broad, networking failure hidden. Accepted: the visible sentence is now "In all three runs sys-usb started with the USB controller, and dom0 reached the login screen." Each fold states that this first boot had no emulated IOMMU, so setup's later "Setup networking" step failed in all three runs, after the step that writes the policy, and that the reboot checks ran with one.

Non-blocking: sentence 1 uses the exact label (accepted); precondition wording "users who keep sys-usb ... and untick the keyboard box" with the USB-disk exception (accepted; the label advice stays, quoted and linked, see Neon B2); cause sentence rewritten around what apply() skips, in present tense, with the reverse case implied by "keeps the value it starts with" and no live claim (accepted); behaviour change as the user's sequence (accepted); #27 dropped, since a clean textual merge says nothing about combined behaviour (accepted); kernel arguments out of the visible text and into the folds (accepted with the prose results); "finding model unknown" (accepted in the form "finding by an unknown model", see Neon); the #189 note in PLAN.md corrected: it states the impact in its commit message.

CHOICE (B with a narrower table) not taken: Neon's amended C keeps the three results visible, which is GPT's reason for B, without the table that no PR in this repository uses.
