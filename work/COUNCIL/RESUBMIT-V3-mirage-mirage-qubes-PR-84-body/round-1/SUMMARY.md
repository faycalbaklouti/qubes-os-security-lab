# Council RESUBMIT-V3-mirage-mirage-qubes-PR-84-body, round 1 (prose, mirage/mirage-qubes), author Claude Opus 5.5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 12 cuts applied, 0 not found | - | - | 32 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 43 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-mirage-mirage-qubes-PR-84-body/round-1/cut-body.md` (12 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "Four small parsing fixes from #83, one per commit:" WITH "Four parsing fixes from #83, one per commit:"
- REPLACE "It left the `'\n'` in the buffer, and now it drops it." WITH "It now drops the newline it used to leave in the buffer."
- REPLACE "A unikernel using `Qubes.GUI` never gets clipboard data from dom0, because every message is rejected as invalid." WITH "`Qubes.GUI` rejects every clipboard message from dom0 as invalid."
- REPLACE "gui-daemon sends the clipboard bytes right after the header, with no inner struct, so the body is now the data." WITH "gui-daemon sends no inner struct, so the decoder now treats the whole body as clipboard data."
- REPLACE "The decoder also logs only the length, at debug level, instead of a hexdump of the clipboard at warning level." WITH "The decoder now logs only the length at debug level instead of a clipboard hexdump at warning level."
- REPLACE "Only a malformed message hits this, since qubesdb-daemon NUL-terminates paths." WITH "Only malformed messages do this: qubesdb-daemon NUL-terminates paths."
- REPLACE "A body length of 2^31 or more in a QubesDB, GUI or qrexec header decodes to a negative int, and the stdlib raises `Invalid_argument`." WITH "Body lengths of 2^31 or more in QubesDB, GUI or qrexec headers decode as negative integers, triggering `Invalid_argument` in the stdlib."
- REPLACE "This doesn't add an upper bound on message size. That and the other #83 items are open questions in #85." WITH "Message size remains unbounded. #85 covers limits and the remaining #83 questions."
- REPLACE "built once against `main` (9196ab9) and once against this branch" WITH "built against `main` (9196ab9) and this branch"
- REPLACE "On `main` each of the four cases fails as described above." WITH "All four cases fail on `main`."
- REPLACE "I also built qubes-mirage-firewall 1c582c8 against `main` and against this branch." WITH "I built qubes-mirage-firewall 1c582c8 against both revisions."
- REPLACE "The clipboard case only ran against the test peer, not a real gui-daemon." WITH "Only the test peer handled clipboard data, not a real gui-daemon."

### Reader

1. This fixes four parsing bugs in mirage-qubes, one per commit. Two affect ordinary line reads and clipboard messages; the other two concern malformed message headers.

2. Callers of `Flow.read_line` get empty strings after the first line. Mirage unikernels using `Qubes.GUI` reject every clipboard message from dom0. A malformed QubesDB path raises `Not_found`, and large body lengths cause `Invalid_argument` in all three protocols. The QubesDB failure stops the unikernel.

3. The line reader consumes the newline. The GUI decoder accepts the entire clipboard body and logs only its length. The QubesDB decoder uses all 64 bytes when there's no NUL. The shared message reader rejects negative lengths before reading the body, with a more specific exception.

4. The newline was left in the buffer, and the clipboard decoder expected a structure that gui-daemon doesn't send. Why accept an unterminated QubesDB path rather than reject it, or change the exception while leaving the unikernel shutdown in place, is not stated.

5. I'd check whether successive reads preserve the next line, whether clipboard data arrives intact, and whether accepting a malformed path is appropriate. Is `-1` just an example of the decoded length? I'd also check whether `Fixes #83` should close the issue when #85 still covers outstanding questions.

6. I skimmed only the disclosure: “Written with AI assistance: AI models found the bugs, wrote and reviewed the patch and this text, and ran the builds and tests on bare-metal Qubes OS 4.3.2, with no step done by hand.”

7. Yes. I'd want to know which fixes were exercised with real peers, how the malformed inputs were tested, and whether the firewall was run or merely built against the branch.
