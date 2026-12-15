# T11050-UNLOCK: unlock test for QubesOS/qubes-issues#11050, and one reply

## Result

The unlock problem in [QubesOS/qubes-issues#11050](https://github.com/QubesOS/qubes-issues/issues/11050) didn't
reproduce on a default Qubes OS 4.3.2 install in a QEMU/KVM virtual machine. The four scenarios of the report
(Lock Screen; Lock Screen then suspend; suspend from the desktop; Switch User) ran with xss-lock running and with it
stopped, and two extra quick-unlock checks ran with xss-lock running. Unlocking always took one passphrase. Frames
taken about three times a second never show one lock screen replacing the other. After Switch User, the greeter
login also unlocked the screensaver (lightdm calls logind `UnlockSession`, xfce4-screensaver follows).

- The brief's hypothesis (xflock4 falling through to another locker) didn't show: every xflock4 call took the
  `xfce4-screensaver-command --lock` branch and returned 0; light-locker and xscreensaver aren't installed and
  `/general/LockCommand` isn't set.
- xss-lock requests another lock 5-6 s after every lock: xfce4-screensaver in blank mode forces DPMS standby
  5 s after its lock window shows, Xorg turns that into a forced screen saver activation, and xss-lock starts
  xflock4 on it. It always found the screen locked already. A probe confirmed the standby within about 5 s.
- One run hit the known open-menu problem [QubesOS/qubes-issues#3898](https://github.com/QubesOS/qubes-issues/issues/3898)
  (closed, R: upstream issue): the test click left the user menu open, xfce4-screensaver stopped answering while
  it retried its grab, logind suspended after the inhibitor timeout, dom0 resumed unlocked, and the lock appeared
  only when the menu closed about 11 minutes later. Duplicate of #3898, so no submission; the two affected runs
  are left out of the counts and described on the proof page.

No cause for #11050 was found, so there is no fix and no tracker note for a new bug.

## Deliverables

- Proof folder for the judge to publish (118 files, 3.8 MB):
  `aws:/srv/qubes-lab/runs/completion-20261212/T11050-UNLOCK/proof-for-publish/QubesOS__qubes-issues__11050-unlock/`
  (README by Claude Opus 5.5; logs, every screenshot, frame labels, scripts with lane and host names scrubbed).
- Planned comment: `aws:/srv/qubes-lab/runs/completion-20261212/T11050-UNLOCK/planned/11050-reply-final.md`
  (PROOF_URL becomes the README permalink).
- Queue item: `JUDGE-QUEUE/items/T11050-UNLOCK-reply.json` (kind comment, target QubesOS/qubes-issues#11050).
  It SUPERSEDES `CT-20261214-QubesOS-qubes-issues-11050`: the judge marks that item done without posting.

## Duplicate gate (15 Dec, 13:4x UTC; re-checked 15:5x UTC, unchanged)

#11050 has two comments (ours 13 Dec 15:34Z, marmarek 13 Dec 15:52Z) and no other diagnosis, reply or PR.
GitHub search in org:QubesOS for xss-lock and xflock4 found only our PRs qubes-desktop-linux-xfce4#39 and
qubes-gui-daemon#201 (not touched here) and closed #8391 (duplicate of #3898). Queue: CT-20261214 (held
followup-brief, superseded here) and IF9-qubes-issues-11050-diagnosis (done, our 13 Dec comment). Nothing else
covers the unlock problem.

## Model record (from the transcripts' assistant messages)

| Step | Model |
|---|---|
| Attempt 1, 09:53-10:09 UTC: rules, duplicate gate, lab capacity, first lab overlay | Claude Fable 5.1 (185 messages); ended after 20 provider errors |
| Attempt 2, 11:17-12:23: lab boot, driver, first stock run | Claude Opus 5.5 (265) and Claude Fable 5.1 (85) |
| Attempt 3, 12:25-13:09: stock batch | Claude Opus 5.5 (185) |
| Attempt 4, from 13:37: batch 2, xflock4/DPMS/frame analysis, proof README, PLAN.md, comment | Claude Opus 5.5 (41 messages on the anthropic route, then 59 on the ai-gateway-anthropic route of the same model after a provider failure; no refusal fallback to another model) |
| Council critics | GPT 6.3 Astra, Gemini 4 Neon, Gemini 4 Carbon |

The comment's disclosure line: tests by Claude Fable 5.1 and Claude Opus 5.5, text by Claude Opus 5.5, review by
GPT 6.3 Astra, Gemini 4 Neon and Gemini 4 Carbon. No Gemini or GPT model wrote any submitted text or the proof
README; they only critiqued.

## Council record

- PLAN.md: options A, B, C with trade-offs and the maintainers' preference; choice B.
- Round 1 attempt 1 (plan): incomplete, only GPT 6.3 Astra answered (both Gemini critics returned no text);
  answers in `COUNCIL/T11050-UNLOCK-reply/round-1-attempt-1/RESPONSES.md`.
- Round 1 (plan, with a writing-review context file): 3 valid critiques, all chose B, 6 blocking points (the
  same 3 from each Gemini critic: scope of the xss-lock-stopped claim, "VM" read as a qube, full disclosure);
  all accepted and fixed; answers in `round-1/RESPONSES.md`.
- Round 2 (the comment): 3 valid critiques, 1 blocking point (Gemini 4 Neon: say how suspend was started),
  fixed with "I started each suspend with `systemctl suspend`"; wording points fixed; `round-2/RESPONSES.md`.
- Round 3 (the comment): RESULT clean (3 valid critiques, 0 blocking). Two non-blocking points concerned claims
  wider than the proof page ("default install" with a trace wrapper in place; screenshots not scoped to when
  they were taken), so the text was revised; `round-3/RESPONSES.md`.
- Round 4 (the comment exactly as queued, md5 63dfb64784a32cdeb1bac073f3a07edb): RESULT clean, 2 valid
  critiques (GPT 6.3 Astra, Gemini 4 Neon), 0 blocking points; Gemini 4 Carbon timed out after 900 s (its
  round 3 verdict was "ready"). Round 4 is the last round the skill allows, so its remaining wording points are
  answered without changing the text (`round-4/RESPONSES.md`).

The queued text is byte-identical to the round 4 input, on aws2 and on the lab host. Duplicate gate re-run at
15:5x UTC: the thread is unchanged.

## Checks

- Comment: `style-check --kind comment --repo QubesOS/qubes-issues`: 0 FAIL, 0 WARN. One INFO: "has no lid
  switch" read as a light verb (it's a hardware noun). Two earlier S6 warnings (long sentences) were fixed by
  splitting before the rounds that judged them. The judge reruns the checker after PROOF_URL is replaced.
- Proof README: `style-check --kind issue`: 0 FAIL, 0 WARN, INFO prompts only (agentless passives where the
  actor doesn't matter, such as "aren't installed"). `render_md.py --check`: 0 errors, 0 warnings; desktop
  render checked by eye.
- Screenshots: all 91 captures plus 2 frames checked by eye on contact sheets; no passphrase on screen.
- The README for round 2 was the version before "VM" became "virtual machine" in four places; no fact changed.

## Lab

Private nested lab t11050 on aws3, booted 11:21 UTC from base-20261212 (dom0 boot_id
78ce14bf-0d67-4774-a719-ed8ad72b8c0e, guest RAM KSM-mergeable on the host). About 3.5 h of lab time, a little
over the bound, because the xss-lock-stopped batch had to follow the stock batch. dom0 changes: the xflock4
trace wrapper (removed; `/usr/bin/xflock4` matches the package, `rpm -V xfce4-session` lists only
xfce4-session.xml, which xfce4-settings-qubes replaced at install on 3 Dec) and dbus monitors. The VM was
stopped at about 14:50 UTC and `/srv/e2e/t11050` deleted (5.2 GB); no lane processes are left on aws3.

## Not covered

Real hardware: the lid switch, a real GPU doing the VT switch to the greeter, and the reporter's own settings.

## Notes for other lanes (internal)

- On aws3 the nested dom0 wakes by itself about 2 s after entering S3; QMP `system_wakeup` isn't needed. The
  qubes' `qubes.SuspendPre` calls time out after 60 s each, so S3 starts 1 to 4 minutes after the request.
- The tray tooltip "Networking disabled" can cover the user-menu items; click the rows at their right end.
