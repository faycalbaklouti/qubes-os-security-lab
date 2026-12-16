# Round 1 (prose: cut and reader) responses, QubesOS/qubes-core-agent-windows#19 body

Author: Claude Opus 5.5 (prose_writer.py second draft, `claude-opus-5-5`; these responses by Claude Opus 5.5 in lane RESUBMIT-V3-core-agent-windows, 16 Dec). Critic: GPT 6.3 Astra (another family), one critic for the cut and the reader pass. Round result: clean (0 open reader points). Final text: `RESUBMIT-V3-core-agent-windows/PR-19/body.md`. This file records how the round was answered. The text didn't change for it.

## Cuts

All 15 cuts taken as written (15 applied, 0 not found). body.md is `round-1/cut-body-draft.md` with the three deletions below and one whitespace fix: the cut text began the limit sentence ("qrexec-wrapper matches accounts by name alone, ...") with a leading space, which Markdown would render as a stray indent. The space is removed and no word changed. Nothing a cut removed was restored. The cut "It refuses clients whose user name is `(null)`." drops the reason ("because qrexec-wrapper treats that name as SYSTEM"), but the cause paragraph still says "with `(null)` meaning SYSTEM". The cut "DELETE One limit remains." leaves the limit itself in the text.

## Reader answer 6 (sentences the reader would skim)

- "It reads the name as qrexec-wrapper reads the logged-on user's name.": deleted. It is an implementation detail that the diff shows (`SetRequestUser()` and its Doxygen comment). No security grounds, behaviour change or tested case depends on it.
- "It checks the size and terminating NUL of both fields before use.": deleted. The input checks are in the diff (`ReadClientString()`). They change no behaviour a user sees, and no tested case depends on the sentence.
- "It releases the pipe client even on refusal.": deleted. It is cleanup on the refusal paths and visible in the diff. The case it protects (the agent still takes requests after a refusal) is covered by the live run with this commit (proof `runs/3-pr19c.log`). There, the agent refuses client 8 (case G, the account named `(null)`, "checking client identity failed with error 0x5"), logs `QpsReleaseClient: [8] freeing client data`, and then receives and passes on the request of client 9 (case H).
- "When the logged-on user requests `(null)`, the handler now runs as that user, not as SYSTEM.": kept. It is the one behaviour change for an existing user, which the procedure says to keep. A maintainer needs it to judge whether anything that relied on the old behaviour breaks.
- The disclosure sentence: kept, as the council skill requires, and it is still true. It is the last line of the body and was added by the lane, not the writer.

## Reader answer 5 (questions a maintainer would ask)

1. Does the short-name collision still let one user run a handler as another, and why not match by SID? The body states the limit in its own paragraph ("qrexec-wrapper matches accounts by name alone, ..."), and the fold names the domain account as untested. Matching by SID would change qrexec-wrapper and the request format, which is outside this PR. Round 1 of the patch council rejected it on those grounds (point B2, `COUNCIL/RESUBMIT-V3-core-agent-windows-PR-19/round-1/RESPONSES.md`). No text change.
2. Is the Windows utilities dependency available? The body names it twice: in the change paragraph (`QpsGetClientToken()` from QubesOS/qubes-windows-utils#11) and in the `Requires:` line. No text change.
3. Do SYSTEM callers keep their behaviour? The fold says "the boot-time call that advertise-tools makes as SYSTEM ... worked in every run", and "only SYSTEM clients chose the account". Cases C and D (SYSTEM asks for `(null)` and for `user`) are in every arm on the proof page. No text change.
4. Do refused requests block later calls? No. See the third deleted sentence above: with this commit, the agent frees refused client 8 and then takes client 9's request. No text change, because the proof page shows it.

## Reader answer 7 (would they want to see tests)

- Handler identity before and after: the "Decisive lines" fold shows it (`handler ran as: nt authority\system` on stock, `host\user` or `did not run` with this commit).
- Accounts with matching short names: not tested, and the fold says so ("I didn't test a logged-on standard user, a domain account, UAC on, Windows 10, or a full installer built from these branches.").
- SYSTEM callers: see reader answer 5, point 3.

No text change.

## Title

`qrexec-agent: restrict handler account selection to SYSTEM [bug:low]` (PR-19/pr-title.txt) is the commit subject plus the kind tag. The prose round didn't cut it, and this response doesn't change it.
