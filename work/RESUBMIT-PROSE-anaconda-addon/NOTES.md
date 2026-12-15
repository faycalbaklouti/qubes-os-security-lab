# RESUBMIT-PROSE-anaconda-addon: lane notes

Task: write the body of QubesOS/qubes-anaconda-addon#30 again to the 14 Dec rules, from the code lane's FACTS.md and the final diff (code kept: head 10761f1d, tree 51f5b225).

## Host and model (2026-12-15T13:35Z, session 3)

- Lane host: hostname <lab-host>, boot_id f5499e3c-8777-430a-b19c-e05bdad32330. The code lane's NOTES.md identified this boot_id as aws4, not aws2; `ssh aws2` answers qubes-lab-aws2, boot_id e8ad5338-df7d-4ce8-b79d-67546ebeb636. council.py is the same file on both (15826 bytes, 13:25). Councils run on the real aws2 as the brief says, with artifacts given as aws:/paths.
- Lab host aws: hostname <lab-host>.
- Model: PI_PROVIDER=anthropic, PI_MODEL=claude-opus-5-5 (session 01a279e9). The writer gate moved this lane from Claude Fable 5.2 to Claude Opus 5.5 (family.note 11:54:43Z and 13:34:50Z) under the 15 Dec rule, so the author for council.py and the model line is anthropic/claude-opus-5-5.

## Resume check (13:36Z)

- Attempt 1 (11:54-13:06Z, Claude Opus 5.5) gathered scratch copies on the lane host only, then stopped at 12:41Z: the ai-gateway-anthropic route answered 400 "model claude-opus-5-5 is suspended for this organization until 2026-12-18T11:00:23Z". It wrote nothing on the lab host (PR-30/ was empty) and started no council round (COUNCIL/ had no RESUBMIT-PROSE-anaconda-addon-30).
- This lane starts no VM, build, lab lock or campaign; nothing to clean up.

skills loaded: qubes-description-quality, qubes-submission-council, clear-human-communication, qubes-code-quality, qubes-maintainer-review 2026-12-15T13:40:00Z
guide read: qubes-anaconda-addon (references/repos/qubes-anaconda-addon.md, families/installer.md) 2026-12-15T13:40:00Z
references read: qubes-description-quality references/security-writing.md and examples.md 2026-12-15T13:42:00Z

## Inputs read (13:45-13:58Z)

- RESUBMIT-CODE-anaconda-addon/PR-30: DECISION.md (keep), FACTS.md, commit-msg.txt, pr-30-current.patch, push.md; queue item JUDGE-QUEUE/items/RESUBMIT-CODE-anaconda-addon-30.json (kind pr-keep, identical to the lane copy).
- COUNCIL/RESUBMIT-CODE-anaconda-addon-30/round-1/SUMMARY.md: shape round clean; gpt-6.3-astra (actual gpt-6.3-astra) ship, gemini-4-neon (actual gemini/gemini-4-neon) ship, the claude-fable-5-2 slot answered by claude-opus-5-5, ship.
- RESUBMIT-ATTRIB/attribution.json, item QubesOS/qubes-anaconda-addon#30: finding unknown; verification, patch, review and text Claude Opus 5.5. Line given there: "Models used: finding by unknown, verification by Claude Opus 5.5, patch by Claude Opus 5.5, review by Claude Opus 5.5, text by Claude Opus 5.5."
- SEC-KIND-XFAM/final/: no file for this PR or for QubesOS/qubes-issues#11408 (the two files that mention the addon are about preloaded disposables). The tag stays [sec:mid]; the issue's rework item (RESUBMIT-ISSUES-qi-8-qubes-issues-11408, council clean in round 4) keeps [sec:mid] too. No title.txt.
- GITHUB-SNAPSHOT (taken 2026-12-15T13:08:50Z): PR open, head 10761f1d, updated 2026-12-14T04:37:21Z, no issue comments. One review thread: ryrona2 "Unnecessary extra level of parentheses. Remove?", our answer, ryrona2 "Okay." (2026-12-13T09:30:06Z). Nobody quoted the body, so no sentence of it has to stay word for word.
- Proof README and logs at tracker 608db4e1 (no later change to the folder). The logs are script output with "##"/"###" headers; the commands are in scripts/inspect.sh (first boot, dom0 root read offline) and scripts/live-check3.sh (after a reboot). The old body's folds rewrote them as invented "$ command" lines and cut the kernel command line to "luks-..."; the new folds quote the log lines as published.
- Code on main d19b7de checked for each claim: the keyboard box depends on the sys-usb box (dependencies=[self.choice_usb]); get_selected() is sensitive-and-active; the start value is bool(usb_keyboards_detected); the label is "Automatically accept USB keyboard (discouraged if non-USB keyboard is available)"; only the INFO message hides when no keyboard is detected.
- Open PR #27 (482f6e4, "Uncheck choices whose dependencies are unchecked", restores the choice when the dependency is ticked again), from the code lane's clone (refs/remotes/origin/pr27); no API call used.

## Route change (about 14:30Z)

The retry engine moved this session from anthropic/claude-opus-5-5 to ai-gateway-anthropic/claude-opus-5-5 after a provider failure. Same model (Claude Opus 5.5), another route; everything after that point is still Claude Opus 5.5. No compaction happened, so the skills loaded line above still holds.

## Council and checks

- Round 1 (plan, 13:57-14:12Z): blocking. GPT 6.3 Astra 3 points, Gemini 4 Neon 5 points; Gemini 4 Carbon timed out after 900 s (not a valid review). All points answered in COUNCIL/RESUBMIT-PROSE-anaconda-addon-30/round-1/RESPONSES.md; decision recorded at the end of PR-30/PLAN.md. Rejected with evidence: GPT's request for screenshots of the greyed-out sequence (no PR in this repository has an image; the screen is the same before and after).
- body.md v2 generated from PR-30/body.template.md: fold contents are cut from the published logs at 608db4e1 by a script that checks each kept line against the log (only the mount point is removed from the three hash lines; `...` marks skipped spans); the reboot logs 44, 45, 46 and the CI record are complete.
- style-check (wrapper, spaCy venv, denylist) on body.md: 0 failures, 1 WARN. WARN S6 long_sentence on the `Models used:` line: kept, because the line's format is fixed by the disclosure rule (D2.1.5) and splitting it would fail the checker's own models-line check. INFO S3 "is greyed": the box is the topic of the sentence, so the passive stays (S3). INFO S3 "stayed ticked": an adjective, not a passive. Earlier INFO and WARN items (S2 heavy subject, W7 "This", S3 "is detected", two S6 long sentences, the missing "what was shown" slot) were fixed in the text.
- The aws2 copy of round-1/RESPONSES.md was first written empty (ssh -n with a stdin redirect); re-copied with scp, all three copies sha256 7a7b7f0c.
- Round 2 (prose on body v2, 14:45-15:03Z): incomplete. GPT 6.3 Astra 3 blocking points; Gemini 4 Neon and Gemini 4 Carbon both stopped at the 900 s limit after one opening line (not reviews). Answers in COUNCIL/.../round-2/RESPONSES.md (sha256 ed8dbe9d).
- Body v3 (15:30Z, sha256 a3ead7b7, 56,398 characters, margin 9,138 to GitHub's 65,536): run folds now hold the complete logs 30/31/32 and 44/45/46 (only the mount point /mnt/i3root shown as $MNT, the script's own variable; the render asserts every other byte equals the published log), one Commands fold with scripts/inspect.sh and scripts/live-check3.sh verbatim (pasting them in each run fold measures 64,985 characters), a folded note on the Salt pillar marked "From the code, not run", and a CI fold with the GitLab API record plus raw-log links (job logs 52,102 / 496,172 / 197,077 / 41,468 bytes; each ends "Job succeeded"; tails print runner upload tokens, so not pasted). offline.sh is linked, not pasted (lab disk passphrase, internal device names).
- Checked for v3: QubesButtonChoice keeps selected=None, so get_selected() is sensitive-and-active; dependents re-grey on toggled/notify::sensitive (qubes_os.py 79-84, 100-119). tasks.py 262-263 enables pillar.qvm.usb-keyboard from allow_usb_keyboard regardless of usbvm; 286-293 disables only non-pillar states and post_disabled_pillars. qvm/sys-usb.sls 107-121 (salt repo main e0836d54) writes the keyboard policy from qvm:sys-usb:keyboard-action. started_from_usb() is true when any mounted filesystem is on a USB device. Both #23 quotes are marmarek's (STYLE-PROSE-PRS maintainer_comments.csv, 2 and 7 Aug 2025). The 12 Dec test lane deleted all VM disks (I3-e2e/SUMMARY.md), so a screen capture of the greyed-out sequence needs a new install: not done, reasons in round-2 RESPONSES.md.
- The comment-checker hook flagged work/PR-30/folds/inspect.sh: that file is a byte-for-byte copy of the published proof script (608db4e1), and its comment was already there; it stays unchanged so the Commands fold matches the published file.
- style-check on v3: 0 failures, 1 WARN (S6 on the Models used line, kept: the disclosure format is fixed), INFO S3 "is greyed" (the box is the sentence's topic).
- Round 3 (prose on v3, 15:29-16:52Z; critics waited for shared slots on aws2, 31-33 of 36 in use): blocking, 3 valid critiques (GPT 6.3 Astra 1, Gemini 4 Neon 3, Gemini 4 Carbon 1). The local watcher hit its 60-minute deadline at 16:29Z; council.py on aws2 kept running and finished. All points answered in COUNCIL/.../round-3/RESPONSES.md (sha256 d77d83a2). Open disagreement: GPT still asks for a screenshot pair of the greyed-out sequence; Neon and Carbon hold the rejection. The Salt-pillar fold was removed (Carbon B1) and kept as PR-30/TRACKER-NOTE-pillar.md (not submitted).
- Body v4 (17:05Z, sha256 8f199996, 55,257 characters, 380 visible words): security grounds in five sentences with "Shown:", third person throughout, the fix sentence merged, verification in five short sentences, the limitation names what stays on installed systems (`allow`, `usbcore.authorized_default=0`), the After fold explains the boot option, and the CI fold is a transcript of four GitLab API commands run at 2026-12-15T17:00:23Z with their output as printed (PR-30/ci-commands.sh, ci-transcript.txt; the downloaded job logs were deleted afterwards). style-check: 0 failures, 1 WARN (the Models used line).
- Round 4 started 17:07Z on aws2 with nohup (log /srv/lanes/council/RESUBMIT-PROSE-anaconda-addon-30/round-4.log), with a question that puts the screenshot disagreement to the critics; a persistent watcher polls for its SUMMARY.md.

## Duplicate check (13:58Z)

- docs/submissions.md: one row for this repository, QubesOS/qubes-anaconda-addon#30 (sec:mid).
- JUDGE-QUEUE: RESUBMIT-CODE-anaconda-addon-30 (pr-keep, waiting for body_file), R2-anaconda-addon-30-reply (done 12 Dec), RESUBMIT-ISSUES-qi-8-qubes-issues-11408 (the issue, a separate target). No other body item for #30 in items, claimed, done, held or prejudge. This lane is the only one writing the body.
