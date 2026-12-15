# Responses to council round 1, RESUBMIT-ISSUES-qi-3-11364

Revision after this round: Claude Fable 5.2 (most edits), Claude Opus 5.5 (refusal fallback for Fable in the turn that wrote this file: the Brief summary cut, the fold paragraph, the model line, and this file). The Expected behavior sentence is unchanged, word for word (Atrate quoted it).

G = openai/gpt-6.3-astra, N = gemini-4-neon, O = claude-opus-5-5; B = blocking, NB = non-blocking.

## Blocking

- G-B1, `[...]` described as error output; fold cut without saying so. Fixed. The fold paragraph now says what the fold holds and every change: "The fold shows the log of the run without the fix, from the hash of the tested program to the Notepad window of the text file. In it I replaced the names of my two test qubes with `fedora` and `win11` and shortened the name of the marker file. The size and hash of `payload.bat` belong to the original file with the longer name. `[...]` in the fold marks three lines that the test tool printed while it took a screenshot. The `printf` warning comes from the command that wrote the batch file." The edit round trip after the Notepad line is not in the fold; the text says it worked and that it is in the linked test record. The screenshot path is inside the three cut lines, so no path is shortened in what is shown.
- G-B2, "Desktop entries on Xfce are the exception". Fixed with the critic's wording: "The Linux agent saves received files without execute permission. On Xfce, desktop entries can still run (QubesOS/qubes-core-agent-linux#715)."
- G-B3, "In Windows I tested only a batch file. A `.exe` sent the same way ran". Fixed: "I tested a batch file and a text file in Windows 11. A `.exe` ran only when I tested `vm-file-editor.exe` under Wine, outside Qubes OS", linked to trace 49 at d99ad3f (lines 25-34: `payload.exe` RAN, exit code 0).
- G-B4, the maintainer's 14 Dec proposal. Fixed next to the fix link: "The maintainer proposes there to open files without an approved handler in a text editor instead of refusing them." Checked against omeg's comment of 2026-12-14 on PR #21 ("Files without an approved handler are opened in a default text editor"). Expected behavior stays word for word.
- N-B1, undeclared omissions and edits in the fold. Fixed (see G-B1). The two lines before the run header and the run header are outside the stated range (the fold starts at the program hash).
- N-B2, the lane tag in the marker name. Fixed: the marker is `payload-ran.txt` in step 3, in Actual behavior and in the fold, and the text declares the change and its effect on the listed size and hash (see G-B1).
- N-B3, steps fail as written. Fixed: step 4 creates `notes.txt` ("Create a text file, `notes.txt`, with one line of text."), and step 2 names the file for the policy line (`/etc/qubes/policy.d/30-user.policy`).
- N-B4, Wine test described as "sent the same way". Fixed (see G-B3). The link goes to the tracker trace, not to the PR, so it stays valid when PR #21 is rewritten.
- N-B5, security grounds and overclaims. (1) Fixed: "the prompt doesn't show the file name". (2) Fixed: "I tested this with Windows 11 and a policy rule that allows the call: the batch file ran." The precondition "a Windows qube with Qubes Windows Tools" is in sentence 1; no Windows qube exists in a default install, and a separate opt-in sentence would explain Qubes basics to its maintainers (D1.5), which O asked to cut. (3) Fixed: the sentence "The other qube runs the batch file instead of opening it for editing." is gone. Sentence 2 now gives the security reason O asked for: "A document needs an exploit in its viewer to run code, but a batch file needs none." Nothing in the summary prejudges the fix design. (4) Fixed (see G-B2).
- O-B1, the `[...]` sentence. Fixed (see G-B1). The `printf` line stays in the fold and the text explains it.
- O-B2, "Only Windows qubes with Qubes Windows Tools are affected". Fixed: deleted. The Linux case is in Additional information with the link to #715 (see G-B2).

## Non-blocking

- G-NB1, apposition and repetition in sentence 1. Fixed: "A compromised qube that may open files in a Windows qube with Qubes Windows Tools can run commands in that other qube by sending it a batch file to open." This has the same form as #11363, names the precondition (the policy lets it open files there) and keeps the qube boundary in the first sentence without the apposition.
- G-NB2, "can't show". Fixed (see N-B5).
- G-NB3, the second problem in the summary. Fixed: the sentence about the file landing next to its directory is gone from Brief summary. The Notepad title stays in Actual behavior and the separator link in Additional information. The issue keeps both problems, as the critic advises: the quoted Expected sentence covers both and PR #21 fixes both.
- G-NB4, naming and starting state in the steps. Fixed: `win11` and `fedora` in parentheses, `notes.txt` created in step 4, both files opened in step 5.
- G-NB5, decisive output in Actual behavior. Fixed: the unrelated `cmd` line and the exit status moved to the fold; Calculator and the marker stay visible.
- G-NB6, "For a batch file, opening means running" and "Its design is under review there". Fixed: both sentences are gone; the second is replaced by the design note (see G-B4).
- G-NB7, template and quoted sentence. No change needed. Expected behavior is unchanged.
- G-NB8, model line. Fixed: "finding by a model not recorded"; the review entry names this council's critics; the Expected sentence is credited to Gemini 4 Carbon, which wrote it in the first version.
- N-NB1, apposition. Fixed (see G-NB1).
- N-NB2, duplication between summary and Actual behavior. Fixed: the summary keeps only "the batch file ran"; the marker and Calculator details are in Actual behavior.
- N-NB3, uniform naming in the steps. Fixed (see G-NB4); step 5 names `win11`.
- N-NB4, "The window title shows it". Fixed: "The window title shows the name of the temporary directory joined to the file name, with no `\` between them:".
- N-NB5, permalink and transition. Fixed: the call is linked at L253-L266 and the join without a separator at L150 (`StringCchPrintf(... L"%s%s" ...)`), in a sentence of its own.
- N-NB6, extra weight and the second Linux permalink. Fixed: the Linux note is one sentence with the #715 link; the `vm-file-editor.c#L134` link is gone.
- N-NB7, "stock" in the fold summary. Fixed: "Qubes Windows Tools 4.3.0-1 without the fix".
- N-NB8, "finding by unknown". Fixed (see G-NB8).
- N-NB9, trade-offs resolved acceptably. No change needed.
- O-NB1, "can't show". Fixed (see N-B5).
- O-NB2, security reason for running versus opening. Fixed with the critic's sentence, split into two clauses with "but".
- O-NB3, disposable case. Fixed: "The default policy allows a call to a new disposable without a prompt. The file then runs in that disposable.", linked to `90-default.policy` L48-L49 at 16d5a73.
- O-NB4, apposition. Fixed (see G-NB1).
- O-NB5, step 1 wording. Fixed (`win11` in a parenthesis, the same form as step 2).
- O-NB6, where the policy line goes. Fixed (see N-B3).
- O-NB7, "The window title shows it". Fixed (see N-NB4).
- O-NB8, separator permalink. Fixed (see N-NB5).
- O-NB9, the Wine sentence. Fixed (see G-B3).
- O-NB10, #715 is a PR. Fixed: "(QubesOS/qubes-core-agent-linux#715)" without "reported in".
- O-NB11, PROOF_URL. Rejected: this issue has no new proof folder; the fold comes from the run in the linked test record at 0d5031a.
- O-NB12, package source. Fixed: "4.3.0-1 from current-testing". The proof README calls it stock Qubes Windows Tools from r4.3 current-testing, the released package.
- O-NB13, lab tags in the marker name and run tag. Fixed the other way: the run tag is outside the fold, and the marker name is shortened with the change declared, so the steps still match the fold.
- O-NB14, model line length. Partly fixed: the line now lists each step with its model and no subordinate clause. The S6 WARN on it stays: the rule asks for one disclosure line.
- O-NB15, other checks. No change needed.

## Choice

All three critics chose option A of PLAN.md. A is kept; the fold stops at the Notepad line, so it doesn't depend on PR #21's folds, which will change when the PR is reworked.
