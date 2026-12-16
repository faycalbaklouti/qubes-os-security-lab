# Council RESUBMIT-V3-desktop-linux-manager-PR-365-body, round 1 (prose, QubesOS/qubes-desktop-linux-manager), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 10 cuts applied, 0 not found | - | - | 36 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |
| cut title.txt: openai/gpt-6.3-astra | 0 cuts applied, 0 not found | - | - | 26 s |
| reader title.txt: openai/gpt-6.3-astra | ok | 0 | lead restated | 28 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-PR-365-body/round-1/cut-body.md` (10 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "A text copy from Global Config or the updater can leave an old image ready to paste when the image clipboard from `main` is in use. If a qube copied an image before, the next paste into another qube delivers that image instead of the copied text." WITH "With `main`'s image clipboard, copying text from Global Config or the updater after a qube copied an image leaves the next paste into another qube sending the image instead of the text."
- REPLACE "The copy helper behind both buttons replaces the text but keeps the previous copy's metadata, and qubes-guid reads that metadata to decide whether a paste sends text or an image." WITH "Both buttons use a helper that replaces the text but keeps the old metadata. qubes-guid uses it to choose between text and image."
- REPLACE "Released 4.3 copies only text, so only `main` is affected." WITH "Released 4.3 only copies text."
- REPLACE "The helper now writes the metadata of a dom0 text copy, the same way qui-clipboard already does for its own dom0 copy. I moved the metadata writer from qui-clipboard into `gtk_utils`, so both now use the same writer." WITH "The helper now writes dom0 text metadata using qui-clipboard's existing writer, moved to `gtk_utils` for both to share."
- REPLACE "One side effect: qui-clipboard now reads this record instead of guessing from file sizes." WITH "qui-clipboard now reads the record instead of guessing from file sizes."
- DELETE "then "
- REPLACE "This touches the same qui-clipboard code as #361, and the two branches merge without conflict." WITH "This overlaps #361 in qui-clipboard but merges without conflict."
- REPLACE "With the official 4.3.26-1 package the other qube then received the image, with the change it received the text, and a text copy between the qubes, a second dom0 copy and qui-clipboard's notification still worked." WITH "The other qube received the image with official 4.3.26-1 and the text with the fix. Text copies between qubes, a second dom0 copy and qui-clipboard's notification still worked."
- REPLACE "I didn't test the updater's button, a copy of 65,000 bytes or more, or qui-clipboard's own copy and clear with the moved writer, which write byte-identical records before and after the change in the CI image." WITH "I didn't test the updater's button, copies of 65,000 bytes or more, or qui-clipboard's own copy and clear live. In the CI image, copy and clear wrote byte-identical records before and after the move."
- REPLACE "The new test fails without the fix, both commits pass the suite, pylint, mypy and black, and the screenshots and logs are at" WITH "The new test fails without the fix. Both commits pass the suite, pylint, mypy and black. Screenshots and logs:"

### Reader

1. On `main`, copying text from Global Config or the updater can leave a previous image on the inter-qube clipboard. The fix updates the clipboard metadata and also corrects how qui-clipboard reports large text copies.

2. Users who copy an image from a qube, then copy text from either dom0 application, can paste the old image into another qube instead of the text. Users copying 65,000 bytes or more from dom0 also see a false “size exceeded” message. Released 4.3 lacks image support.

3. Both buttons now use the existing qui-clipboard metadata writer, moved to `gtk_utils`. qui-clipboard reads the metadata rather than inferring clipboard state from file sizes.

4. Writing fresh metadata tells qubes-guid the clipboard contains text while preserving the timestamp it needs to reject stale copy replies. Sharing the existing writer avoids duplicating that logic.

5. I'd check that a delayed image reply can't overwrite a newer dom0 text copy, that ordinary image transfers still work, and that genuinely oversized copies still trigger the warning. I'd also compare the changes with #361 for overlapping behavior, even if Git merges them cleanly.

6. “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I'd want to see which version was tested, since the image bug requires `main`, and confirm that the receiving qube actually got the new text.

## title.txt

Cut text: `/srv/lanes/council/RESUBMIT-V3-desktop-linux-manager-PR-365-body/round-1/cut-title.txt` (0 cuts applied, 0 not found in the text).

### Cuts

- none

### Reader

1. This concerns how the global clipboard tracks text copied from dom0. The title says those copies should be recorded in the clipboard metadata.

2. The title implies that dom0 text copies are missing from the metadata. The effect on users is not stated.

3. It records text copies from dom0 in the global clipboard metadata.

4. Not stated.

5. Which metadata fields are missing, and what user-visible behavior does that cause? I’d check that copying from dom0 updates the metadata correctly and that subsequent copies from other qubes still work.

6. None. There was only the title.

7. Yes. I’d want to see the behavior before and after the change, but no “Testing and verification” section was visible.
