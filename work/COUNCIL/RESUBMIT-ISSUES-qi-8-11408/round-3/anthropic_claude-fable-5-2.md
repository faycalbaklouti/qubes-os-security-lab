BLOCKING: none

NON-BLOCKING:
- Brief summary, sentence order (T2, W7) and tense (S4, T7) | "could then type" points two sentences back across the sentence about the box, and "allows ... when the user unticks" puts a run-time permission and a setup-time action at the same moment. Rewrite: `dom0 still allows keyboard input from sys-usb after the user unticks "Automatically accept USB keyboard" in initial setup. An attacker who controls sys-usb could then type commands in dom0.` Put the sentence about the box after these two.
- Brief summary, how common the precondition is (CONSTRAINTS 4, D4.1) | It is only implied. QSBs give narrow scope an "Only" sentence (SECURITY-WRITING s. 3, QSB-099, QSB-105). Rewrite: `Only users who untick the box are affected. It starts ticked when setup detects a USB keyboard.`
- "On a fresh install with the fix" and "failed on both installs" (T7) | The proof README (Steps 1-2) and the PR describe one ISO install, with the fixed package put on a copy of that disk before its first boot. Rewrite: `On a copy of the installed disk that got the fixed package before its first boot, dom0 denied ...` and `The networking step failed in both runs ...`.
- Fold, "On the first boot, sys-usb hung" (W9) | "First boot" also names the boot where initial setup runs, which the README calls firstboot. Rewrite: `On the boot before this one, sys-usb hung while its kernel started, so ...`.
- Fold, "the two process sections" (W9) | One of them lists systemd units (`## input sender units in sys-usb`). Rewrite: `The lsusb, input sender and receiver sections came back empty ...`.
- Quotation against the screenshot | No change. The screenshot shows "If you disable the option above, they will not function in Qubes." word for word, directly under the unticked box, with "Use a qube to hold all USB controllers" ticked. I checked the 699-700 line anchor only through FACTS 6, not against the source.
- Reported permission against the two boot records | No change. Log 40 (boot_id 4ac7b92b, 18:33Z) supplies only the package list. The `allow` line, the kernel command line and "allowed to dom0" all come from log 44 (boot_id 86a0a8e1, 19:28Z), which the fold reproduces whole. The labels match the README ("first stock reboot", "second stock boot").
- Other verbatim blocks | No change. The step 3 commands are in live-check3.sh, the Expected lines are in log 45, the Actual lines in log 44, the journal line is log 30 line 48 and the package list is in log 40. Log 30 also supports "Setup had already written the policy": highstate ran at 16:16:32, the networking error came at 16:32:03, and the policy file read offline shows `allow`.
- Disclosure line | No change. Opus 5.5 is the earlier reviewer in the attribution record, and GPT 6.3 Astra, Gemini 4 Neon and Fable 5.2 each have state `ok` in the round 2 SUMMARY. No round 3 critic is credited early. The text credit matches the CONSTRAINTS header. Fable 5.2 and GPT 6.3 Astra appear under both review and text, which is accurate. The judge should rest the clean record on at least one critique from a model that didn't write the final text.
- S6 warning on the Models line | Leave. CONSTRAINTS 6 fixes the format, and Marek asked for "info what was done with AI and what manually" (https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338).
- Decisions maintainers would agree with | No change:
  - Symptom first, with no code names, and the untested step marked next to the claim, as in https://github.com/QubesOS/qubes-issues/issues/11250.
  - Numbered steps with the commands verbatim (ISSUES.md s. 2: fixed in 42% of issues with a command or code block, against 28% without).
  - Expected rests on a linked source, which avoids "I'd say currently it works as intended" (https://github.com/QubesOS/qubes-issues/issues/11414).
  - The PR link sits in the summary, so the PR carries the explanation (ben's steer of 12 Dec).
  - The screenshot and full log are folded, and the cause, the reverse case and the Salt remark are left to the PR.
  - "KVM VM" and the six headings follow CONSTRAINTS 2 and 8.

CHOICE: The body offers no options. On the one live trade-off, keep the three fixed-install lines under Expected, although they repeat one row of the PR table. Step 3 then prints something a maintainer can compare in both states, and a runnable reproduction with its output is what the fixed issues have in common (ISSUES.md s. 2). Don't add more from the PR: ben finds AI descriptions "very verbose ... even on changes that are very simple" (https://github.com/QubesOS/qubes-core-admin/pull/905).

VERDICT: ready after the non-blocking changes
