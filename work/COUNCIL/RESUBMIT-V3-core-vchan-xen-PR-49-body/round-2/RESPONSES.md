# RESPONSES: RESUBMIT-V3-core-vchan-xen-PR-49-body, round 2 (prose: body and title)

Author: anthropic/claude-opus-5-5. Body cut and reader: ai-gateway/gemini/gemini-4-neon (the GPT
6.3 Astra cut answer for the body came back empty, so the tool used the next critic). Title cut
and reader: openai/gpt-6.3-astra. RESULT: clean.

## Input to this round, and how it was made

The input `inputs/body.md` is prose_writer.py's text (clean context, claude-opus-5-5) from
the corrected FACTS.md (body-plan round 1, B1-B3 and N1-N7), with these author edits, all made
before this round:
1. The `# <title>` heading the writer put on top was removed. The title goes in the title field.
2. "Otherwise, open libxenctrl on the first peer check, and fail the check if that isn't possible."
   became two sentences: "... first peer check. If libvchan can't open the device for the check,
   it treats the peer as gone instead of waiting forever." (body-plan B3: keep the open failure
   apart from the hypercall Xen refuses. "fail the check" didn't say which way it fails.)
3. The bare `QubesOS/qubes-issues#9717` line above the folds became `Related to
   QubesOS/qubes-issues#9717` below them (D2.1 item 6).
4. `PROOF_URL` became the published proof permalink (tracker e6bda3776427).
5. The disclosure sentence was added last. It comes from the lane records, not from the writer
   (brief).

## Cuts (body: 2 applied, title: none)

- DELETE "With main, `qvm-start` gives up after 150 s with "Cannot connect to qrexec agent"."
  **Taken.** The symptom stays in sentence 1, and `qvm-start exit=1 after 153 s` is in the before
  fold. The full message is in the proof logs (vm-base.log line 42).
- DELETE ", because Qubes OS enables unrestricted privcmd". **Taken.** "Default installs aren't
  affected" keeps the scope, and the reason is in the plain meaning of "restricted privcmd" (not the
  default).
- The cut left a double space after the first sentence. It renders the same, and the text is kept
  byte for byte (body-plan B4).

## Reader, body (Gemini 4 Neon)

Answers 1-3 restate the problem, the change and both failure cases, so no gap. Answer 4 finds the
reason for keeping the compiled-out ioctl code in the text.

Answer 5. (a) It asks how "treats the peer as gone when the device can't be opened" and "relies on
the ring flags" fit together. Both are stated as separate cases (open failure vs. a refused
hypercall, final.diff: return -2 vs. EPERM), so no text change. (b) Merging code for an RFC ioctl
before the kernel ABI is final: this is the maintainer's decision. The text says the ioctl isn't
upstream, and the DECISION.md risk note (the ioctl number could collide with a future upstream
assignment) stays in our records. (c) Token matching for `control_d`, NULL `xc_handle` on every
path, and retrying a failed lazy open: code-review questions answered by the diff and by the shape
round on tree 4871cd11 (ship). No text change. (d) "no step was checked by hand": true, and it stays.

Answer 6, quoted sentences:
- "Default installs aren't affected." **Kept.** It's the who-is-hit fact (D2.1 item 1), and the
  reader says they read it for priority triage, which is its job.
- "I kept it so that qubes can stop opening privcmd at all once the kernel has it." **Kept.** It's
  the only reason given for carrying compiled-out code, and it answers the question this reader
  (5b) and the plan critic (B3/N7 discussion) both raise: why merge before Linux has the ioctl.
  That is "why this design when a maintainer would ask" (D2.1 item 3).
- The disclosure sentence: always stays.

Answer 7: the reader would open the testing spoiler, which is as intended.

## Reader, title (GPT 6.3 Astra)

Answer 1 restates it ("changes when vchan opens libxenctrl outside dom0"), so no gap. Answers 2-4
are "not stated" because a PR title is the commit subject and says no symptom (D2.1, final check
11). The symptom is sentence 1 of the body.

## Result

Posted text = `cut-body.md` of this round, byte for byte (sha256 98db29fa...). Title =
`cut-title.txt` = "Defer opening libxenctrl outside dom0 [bug:low]". style-check on the exact final
title and body: 0 failures, 0 warnings (two low INFO passives: "aren't affected" has no actor to
name, and in "is destroyed" the destroyer can be dom0 or the qube's own shutdown, so the passive
is the accurate form).
