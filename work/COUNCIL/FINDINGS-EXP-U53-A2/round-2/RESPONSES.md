# Round 2 responses (author: Claude Opus 5.5)

Round 2 judged the four texts (kind prose, cut-only and reader test). GPT 6.3 Astra made the cuts and read the cut texts: 47, 29, 8 and 5 cuts applied (one cut of the screenshot section was not found in the text), and every reader restated what the text is about. RESULT: clean. Following the tool's next step, I took each cut text as my text. I restored only required facts that a cut removed or changed, deleted the sentences the readers quoted in answer 6 unless they hold such a fact, and kept the disclosure lines. Each restored point was checked against the logs or the code. Because one sentence was also added at a reader's request (below), the final texts went through round 3.

## Restored after the cuts (README)

1. "The persistent qube saved the planted bookmarks, but" and "The user has to pick it before anything opens": the first states exactly what crossed the boundary (round-1 blocking point 1), and the second is the precondition. The cut also left "Split Browser saves it" without an antecedent, which the reader noticed.
2. "planted bookmarks in one disposable" changed back to "from one disposable": bookmarks are stored in the persistent qube.
3. "sent addresses directly to Firefox" changed back to "the way the chooser does": the second run used `split-browser-cmd newtab`, the chooser's own path (`live-run.log` 53-81), which is what makes its results comparable.
4. "no fix for them was written or tested" restored for wide characters: this is untested scope.
5. The empty bullet under "Not tested" is "A login after picking a misleading entry" again: untested scope, also noticed by the reader.
6. Two leading spaces left by cuts removed.
7. "KSM can change timing and memory use, but not which principal a page loads with" kept although the reader would skim it: the workspace rules require each proof to state whether KSM was on, and the style check fails a KSM statement without a timing or memory context.
8. The link to `harness/marionette-snippets.md` moved into the Files bullet, because the sentence that carried it was deleted.

## Restored after the cuts (audit page, screenshot section, snippets page)

1. "Both runs tested the persistent-side scripts" changed back to "A script test ran the persistent-side scripts ... and the second run repeated it": the cut made a script test read as a live run.
2. Snippets page: the cut called `mn.py` the driver. It is the Marionette client, and the driver is not published. Also, "verbatim" is on the description skill's list of words to avoid, so the page says "without changes".
3. Screenshot section: the first sentence uses straight quotes and one possessive per noun again. It keeps the required statement of what was covered in the images.

## Sentences the readers quoted in answer 6

Deleted: the audit lead sentence about the earlier review, since the claims table's "Medium, security" row keeps the rating (the now unused coverage link definition went with it); in the README, "The first run also used it to select tabs ..." and "These four scripts are in ...", since the snippets page lists the four uses.

Kept, because each holds a required fact:
- The one-sentence intro of "What the independent check changed" ("Where the independent check corrected the first run, these pages give its result"), because the brief asks the page to say that the verifier's verdict wins.
- The two first-run cells of that table, because they are the corrected claims.
- "The files under test had these SHA-256 hashes in both runs", because it says both runs tested the same files.
- "The other two sections only checked this tracker's own records", because it says what was left out of a raw log.
- The naming sentences of the Files section, because they say what was changed in the raw logs.
- The covered-names sentence of the screenshot section, because it says what was changed in the images.
- The model lines and disclosures.

The last screenshot caption was shortened rather than deleted: "The "Log into" chooser behind it opened after the login check had stopped waiting for it." Without it, the open chooser in the image raises a question.

## Added at a reader's request

The README reader asked whether "No security impact was shown" also covers the UTF-8 spoofing. The README now says "No security impact was shown here either" in its UTF-8 paragraph, as the audit page and the verifier's verdict (`bug:low`, hardening) already say. This is the only sentence that is new rather than restored, and it is why round 3 judged the final texts.

## Checks after the changes

Style check: 0 failures on all three pages. Each main page has one warning, S6 on the fixed-form "Models used:" line. `render_md.py --check`: 0 errors and 0 warnings on all three pages.
