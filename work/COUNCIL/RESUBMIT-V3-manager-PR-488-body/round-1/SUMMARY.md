# Council RESUBMIT-V3-manager-PR-488-body, round 1 (prose, QubesOS/qubes-manager), author anthropic/claude-fable-5-1

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 13 cuts applied, 0 not found | - | - | 50 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 30 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-manager-PR-488-body/round-1/cut-body.md` (13 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A compromised UpdateVM (sys-firewall in a default install) or a compromised qube that holds a backup can put text on dom0's screen. That text is the template description, the output of a failed template installation, or the error output of a failed backup or restore." WITH "A compromised UpdateVM (sys-firewall by default) controls template descriptions and failed installation output. A compromised backup qube controls error output from failed backups and restores."
- REPLACE "The Template Manager and the backup and restore dialogs show that text as Qt rich text." WITH "In dom0, the Template Manager and backup and restore dialogs render this as Qt rich text."
- REPLACE "An `<img>` tag with a `data:` URL in it makes dom0 decode an image of the qube's choice with the Qt image plugins, SVG and PDF included, so the qube can attack those decoders." WITH "An `<img>` tag with a `data:` URL makes dom0 decode an image of the qube's choice, exposing Qt's image decoders, including SVG and PDF, to attack."
- REPLACE "It only takes the user selecting a template in the Template Manager, or an installation, a backup or a restore failing, which the qube can cause." WITH "The user need only select a template, or the qube can trigger an installation, backup or restore failure."
- REPLACE "dom0 drew an SVG image from the qube in every place this change touches, and a PDF image in a template description." WITH "dom0 drew the qube's SVG in all six places and a PDF in a template description."
- REPLACE "The dialogs now show that text as plain text. The new `utils.escape_for_rich_text()` escapes it and wraps it in a span with `white-space: pre-wrap`, which keeps Qt in rich-text mode and keeps line breaks and spaces." WITH "Escaping the text inside a `white-space: pre-wrap` span lets Qt display it literally in rich-text mode, preserving line breaks and spaces."
- REPLACE "The visible side effect is that template descriptions and restore errors keep line breaks and spaces they used to lose." WITH "Template descriptions and restore errors now retain previously lost line breaks and spaces."
- REPLACE "Real template descriptions are one line, so they look as before." WITH "Real template descriptions fit on one line."
- REPLACE "The second commit adds tests, including `qubesmanager/tests/test_restore.py`, which #451 also adds. Whichever is merged second needs a rebase of that file." WITH "Both the second commit and #451 add `qubesmanager/tests/test_restore.py`. Whichever merges second needs to rebase that file."
- REPLACE "I ran the same steps on Qubes OS 4.3.2 (Qt 6.8.3) three times, with the official 4.3.25-1, with 4.3.25 rebuilt with the fix commit, and with the official package again, while" WITH "I repeated the same steps on Qubes OS 4.3.2 (Qt 6.8.3) with official 4.3.25-1, rebuilt 4.3.25 with the fix, then official 4.3.25-1 again, while"
- REPLACE "The official package drew the image in all six places and the SVG from Qt's tests killed the Template Manager; with the commit every place shows the text as sent and the Template Manager keeps running; the official package again drew the images and crashed." WITH "In both official runs, all six places drew the image and Qt's test SVG crashed the Template Manager. With the fix, all six showed the text as sent and the Template Manager kept running."
- REPLACE "Unit tests pass as CI runs them, pylint gives 10.00/10, and the four new tests that use markup fail with the fix commit reverted." WITH "Unit tests pass under CI settings and pylint scores 10.00/10. Reverting the fix breaks all four new markup tests."
- REPLACE "Full record with all screenshots and logs: PROOF_URL" WITH "All screenshots and logs: PROOF_URL"

### Reader

1. A compromised UpdateVM or backup qube can make dom0 decode images embedded in text that Qubes Manager displays. The author demonstrated a Template Manager crash and proposes displaying the qube’s output literally while preserving its formatting.

2. Users who select a template or encounter an installation, backup or restore failure can expose dom0’s image decoders to untrusted input. A crash was demonstrated; code execution was not tested.

3. The change escapes untrusted text inside a `white-space: pre-wrap` span. For failed installations, it keeps the output as plain text and appends the red error message separately.

4. Escaping prevents Qt from interpreting the qube’s markup while preserving spaces and line breaks. Handling the installation error separately keeps the red warning without converting untrusted output to HTML.

5. I’d check that all six display paths treat the input literally, that ordinary descriptions and multiline errors remain readable, and that the installation warning stays red. I’d also check whether #451 has merged and whether the restore tests need rebasing.

6. I would have skimmed or skipped these sentences:
   - “Real template descriptions fit on one line.”
   - “Written with AI assistance: AI models found the bug, wrote the fix, tests and text and tested it in CI and on Qubes OS 4.3.2, without manual checks.”

7. Yes. I’d want to see the before and after screenshots, particularly whether the same SVG that crashed Template Manager is displayed literally after the fix, and whether normal output still looks right.
