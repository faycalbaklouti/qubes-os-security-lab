# Responses to council EXP-U37-04-FABLE, round 3 (mail, cut-only and reader test)

Written 17 Dec 2026 by the mail judge JQ-MAIL-SECUREDROP (Claude Opus 5.5), which ran this round. After round 2, one clause of the mail's `Models used:` line changed: "text review by GPT 6.3 Astra and Gemini 4 Neon" became "plan review by GPT 6.3 Astra and Gemini 4 Neon, text review by GPT 6.3 Astra". qubes-submission-council 5b asks for a review by another family of every edit made after the last round, so this round judged the exact stored text, `SG-D1-EXP-U37-04-FACTS/mail.txt` (sha256 e3fd87f44700348481f283b2da99f168b6f79f822e889f826309cb60cb71e6c8; `inputs/mail.txt` is byte-equal). Result: clean, GPT 6.3 Astra for both passes, lead restated, 0 open reader points.

## Cuts (GPT 6.3 Astra)

Not taken. The judge doesn't revise texts, and taking a cut would change the bytes after the last allowed round with no review. None of the 8 cuts corrects a fact; each one shortens wording. Two would also lose a little. "a restart begins again from its template" says more about a named disposable than "a restart uses its template". "I'm sending it here because SECURITY.md asks for private reports" answers round-1 point 4, which asked why a public finding goes to a private address.

## Reader (GPT 6.3 Astra)

- Answers 1 to 4 restate the problem, who is hit, the proposal and its reason, and keep the two runs apart ("demonstrated root access on a test template and confirmed keyboard input on a full installation, but didn't attempt login there").
- Answer 5 asks which multifunction printers must keep working, how the proposal fits #1481, and whether it was tested on a workstation provisioned through sdw-admin. The mail names the printer cost, names the confirm-once design of #1481 as another option, and lists the sdw-admin template as not tested. Nothing needs adding.
- Answer 6 quotes four sentences besides the disclosure. Each holds a required fact: the observed attach in each run, the releases affected (not a regression of 1.9.1), and the state of main when the mail goes out. The disclosure always stays.
- Answer 7, about a Testing and verification fold, doesn't apply to a plain-text mail.

## Final text

Unchanged. `SG-D1-EXP-U37-04-FACTS/mail.txt` is byte for byte this round's input.
