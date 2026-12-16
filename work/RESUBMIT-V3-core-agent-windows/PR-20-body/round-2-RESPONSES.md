# RESPONSES: RESUBMIT-V3-core-agent-windows-PR-20-body, round 2 (prose, cut-only, title and body)

Author: Claude Opus 5.5 (claude-opus-5-5); the body draft was written by prose_writer.py in a clean context, also on claude-opus-5-5. Cut and reader: GPT 6.3 Astra. Result: clean.

## Title (`pr-title.txt`)

No cuts. The title stays as posted: `open-url: open only http(s)/ftp URLs, bound line length [sec:mid]`, so the item has no title_file. Reader answers 2, 4 and 5 ask what the title can't say on its own (who is affected, why, the limit); the body's first paragraph and the change list answer them. Answer 7 notes that a title has no testing fold, which is expected.

## Body: cuts (9, all taken as written)

1. "It can use that to make ..." shortened: taken.
2. "Both ran as Administrator in the tested qube.": taken; the fact stays.
3. The NUL-termination sentence shortened: taken; the cause stays.
4. "The service now:": taken.
5. The refusal item shortened: taken; the 4096-byte limit and the NUL case stay.
6. The behaviour-change sentence, now "Spaces and non-ASCII bytes in URLs now require percent-encoding.": taken; the behaviour change a maintainer should know stays visible.
7. The testing sentence on the release and the base: taken.
8. "the NUL-terminated requests started Calculator and opened a command prompt": taken.
9. The note in the After fold: taken.

## Body: reader answer 6 (sentences skimmed)

- "On Qubes OS 4.3.2 with Qubes Windows Tools 4.3.0, the request ... started Calculator ...": **kept**. It is the "what was shown" part of the security grounds, which a `sec` PR carries in its first paragraph (D4.1), so it is a required fact.
- "A refused request exits with `ERROR_INVALID_PARAMETER` (87).": **deleted**. The testing fold still says the requests were refused with exit code 87, and the After fold shows it; no required fact is lost.
- "On `main`, non-ASCII bytes went through the ANSI code page.": **deleted**. It explains the old behaviour only; the behaviour change itself stays in the sentence before it.

No other change: `body.md` is `cut-body-draft.md` minus those two sentences (one paragraph changed, the diff is in the lane folder). sha256 of body.md: `81154f6f31035a1e5e3520329fa3082bdcbe06409ea5949adb0ad000bfc2ffd2`.

## Body: reader answers 5 and 7

- Answer 5 (are the character rules right for every handler, CRLF at the 4096-byte boundary, percent-encoded URLs): no change. The rule matches `qubes.OpenURL` on Linux, and the line limit counts the bytes before the newline, with a trailing CR stripped after the read. The two https requests in the Normal use fold opened Edge. A handler-by-handler test would add cases that have no evidence, and the untested scope is already in the testing fold.
- Answer 7 (wants to see the handlers tested, the original requests refused, and normal URLs working): the testing fold names Edge as the handler, and the After and Normal use folds show the refusals and the opened page. No change.

## style-check --kind pr-body (0 FAIL, 4 WARN)

- lead (first sentence names code): it names `qubes.OpenURL`, the qrexec service the attacker is allowed to call. The security grounds can't name the permission without it.
- W11 line 8 (three scheme prefixes): they are the exact allow-list the code checks.
- S6 line 80, long sentence and semicolon: the disclosure has to be one sentence.
