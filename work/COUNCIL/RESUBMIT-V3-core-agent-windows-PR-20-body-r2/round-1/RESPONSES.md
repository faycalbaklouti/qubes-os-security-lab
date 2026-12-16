# RESPONSES: RESUBMIT-V3-core-agent-windows-PR-20-body-r2, round 1 (prose, cut-only, title and body)

Author: Claude Opus 5.5 (claude-opus-5-5, lane RESUBMIT-V3-core-agent-windows). The body draft was written by prose_writer.py in a clean context, also on claude-opus-5-5, from the corrected FACTS.md (plan round: item RESUBMIT-V3-core-agent-windows-PR-20-body-r2-plan, round 1). The lane appended the disclosure before the round. Cut and reader: GPT 6.3 Astra. Result: clean.

This round answers the pre-judge hold of item RESUBMIT-V3-core-agent-windows-PR-20-body. The body no longer says Calculator ran as Administrator. It says only that the command prompt's title starts with `Administrator:`, which the before screenshot shows. The testing fold names the quoted and the over-4096-byte requests as malformed https requests, not as requests that aren't http(s) or ftp URLs.

## Title (`pr-title.txt`)

No cuts. The title stays as posted, so the item has no title_file.

## Body: cuts (11 applied, 1 not found)

All 11 applied cuts were taken as written. Each one shortens a sentence and keeps its fact. The cut tool reported one cut as not found in the text, so it changed nothing.

One cut removed a required fact. "I showed this with requests naming ..." became "NUL-terminated requests naming ... started ...", which drops the "what was shown" ground of the security paragraph (D4.1), and style-check failed on it (`FAIL security-grounds: ... missing: what was shown`). The words "I showed this with" are restored in front of the cut sentence. Because this restores a fact after the cuts, the body goes through round 2, as PLAN.md says.

## Body: reader answer 6 (sentences skimmed)

- "It strips a trailing CR.": **deleted.** It is an input detail that the diff shows, and no required fact is lost.
- "On `main`, non-ASCII went through the ANSI code page.": **deleted.** It describes only the old behaviour. The behaviour change itself stays visible in the sentence before it.
- "When `ShellExecuteA()` fails without an error code, the service now returns `ERROR_GEN_FAILURE` instead of success.": **kept.** A failed open now exits with an error code instead of success. That is a behaviour change a caller sees, and it is the change omeg asked for in his review.

## Body: reader answers 5 and 7

- Answer 5 asks whether the command prompt ran elevated, "since the window title alone doesn't establish that". The text makes no such claim: it says only that the title starts with `Administrator:`, which is exactly what the screenshot shows. That is the point of this hold fix, so nothing changes. The percent-encoded URLs and the existing callers asked about in the same answer weren't tested, and the testing fold doesn't claim they were.
- Answer 7 (which handlers, what was refused, whether normal use works): the testing fold names Edge, and the After and Normal use folds show the refusals and the opened pages. No change.

## Disclosure

The disclosure is shortened to "... and ran the tests on Qubes OS 4.3.2, with no step checked by hand." This answers style-check's S6 long-sentence warning, and the claim stays the same. It goes through round 2 with the restored clause.
