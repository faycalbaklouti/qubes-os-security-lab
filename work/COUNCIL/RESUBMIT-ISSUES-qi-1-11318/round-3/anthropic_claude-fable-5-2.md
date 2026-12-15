BLOCKING: none

NON-BLOCKING:
- Title contradicts the new body (for the orchestrator; the brief bars the author). It says "after qubesd restart, reboot, or backup", while the body tests only the restart, gives reboot as "probably", and reports that the restored disposable still listed `drop`. It also keeps the `qubes-core-admin:` prefix (D3.3; style_check WARN) at 105 characters (ISSUES.md rule 2: under 70), and the model line says Gemini wrote it, which the user's rule on Gemini-written submitted text covers. Maintainers set `P: default` and no `security` label, and the precondition is opt-in, so `:high` has no D4.4 signal. | Re-judge the priority now that the shown scope is narrower, and retitle in the same PATCH: `Named disposable loses inherited firewall rules after qubesd restart [sec:<re-judged>]`. This doesn't hold the body.
- Summary sentence 3, S6 and S3: "had a `drop` rule set by the user: started after ..., it reached". The colon joins two propositions, "the user" is the wrong agent in an "I tested" sentence, and "a `drop` rule" understates the only rule. | "I tested a named disposable whose disposable template had `drop` as its only rule. Started after `systemctl restart qubesd`, it reached a web server outside Qubes OS."
- D4.1 slot "how common" is only implied (SECURITY-WRITING.md s.3, QSB-099 "In the default configuration, ..."). | Add to Additional information: "A default installation sets no firewall rules on disposable templates, so it isn't affected."
- Actual, T7: "After the restart, the named disposable listed `accept`, and it never had a `firewall.xml` file." The time frame clashes with "never". | "After the restart, the named disposable listed `accept`. Its directory had no `firewall.xml` before or after the restart."
- Actual, T7: "The server received only the request sent after the restart." The fold shows the control request from `personal` reaching it too. | "Of the two requests from the named disposable, only the one sent after the restart reached the server."
- Preloaded disposables, S2 and S6, and a measured result is missing. The subject is eight words and a colon joins two propositions. The linked full file (lines 182-198, cut from the fold) shows a request from `disp2024` after the restart: it listed `accept`, got HTTP=000 and no listener hit. The text gives a prediction but not this observation (D3.6). | "Two paused preloaded disposables of another disposable template stayed up across the restart. They listed `accept`, but sys-firewall kept their `drop` rule, and a request from one of them was still dropped. They will probably get `accept` when sys-firewall next starts, because qubesd then sends the rules of running qubes again ([code at v4.3.53](same link))."
- "and `qvm-backup` has no rules to save for it" is true by code (`qubes/backup.py` L433-435), but the next paragraph reports a restore that still listed `drop`. The reader gets a question the text doesn't answer. | Drop the clause. Once the title no longer says "backup", drop the restore paragraph too.
- D3.7 asks for one cause permalink, and the only code link points at the hypothesis. | Link the cause: "qubesd copies the rules of the disposable template ([code](https://github.com/QubesOS/qubes-core-admin/blob/16d5a7333423497c0dcfd4ced50a69e958b0743b/qubes/vm/dispvm.py#L397)) before ...". I checked that L397 is `self.firewall.clone(template.firewall)`, reached only on creation, and that this commit is v4.3.53.
- Workaround, W3: "save the intended rules on the named disposable itself" names no command. | "Workaround: set the rules on the named disposable itself with `qvm-firewall`."
- "Proposed fix, with its own before and after tests:" (D1.5). | "Fix: QubesOS/qubes-core-admin#1000."
- Agreed decisions, keep them:
  - Attacker, boundary and precondition come first, with no code names (ISSUES.md rule 9, #10803, QSB-118 form).
  - Reboot is marked untested with "probably" (#11250).
  - The release line carries the package version (#11086).
  - The steps start from `qvm-create` (#11042), and Expected is one observable sentence (#11414).
  - There is one fold plus the raw link (D3.7, AGENTS 6a), and the stale post-fix fold is gone (D3.8).
- Facts checked:
  - The fold equals trace lines 2-16, 28-104, 106-180 and 204-251, with only the declared edits (renames, the grep path, the `server` comment).
  - The `net.py` L746-758 link matches the claim, and `is_running()` is true for paused qubes.
  - The restore sentence matches the bare-metal stock run in core-admin#1000.
  - The model line matches the attribution record (Gemini 4 Carbon, Kimi K3, Opus 5.5, original title by Gemini 4 Neon).
  - The issue has no comments and the PR only a codecov bot comment, so no text a person quoted was changed.
- Trade-offs:
  - Additional information runs about 270 visible words against the norm of 60 (ISSUES.md rule 8). Maintainers would take the shorter text; the changes above cut it without losing a tested fact.
  - Ben's 12 Dec steer favours a pointer issue with no fold, but the user's rule requires the observed trace. One fold after the visible text is the right side.
  - Role names in the fold instead of the raw trace: the edits are declared and the raw file is linked, which is right.
- Checker on this host: exit 0, one WARN (title prefix). The D0 detectors were skipped because spaCy is missing, so I read D0 by hand.

CHOICE: A amended (symptom-first text, the six headings, one fold of the cleaned run, raw link in addition). B would bring back the stale post-fix fold and the lab vocabulary. C keeps code names in the summary.

VERDICT: ready after the non-blocking changes
