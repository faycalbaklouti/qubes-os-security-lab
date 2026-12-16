1. On `main`, copying text from Global Config or the updater can leave a previous image on the inter-qube clipboard. The fix updates the clipboard metadata and also corrects how qui-clipboard reports large text copies.

2. Users who copy an image from a qube, then copy text from either dom0 application, can paste the old image into another qube instead of the text. Users copying 65,000 bytes or more from dom0 also see a false “size exceeded” message. Released 4.3 lacks image support.

3. Both buttons now use the existing qui-clipboard metadata writer, moved to `gtk_utils`. qui-clipboard reads the metadata rather than inferring clipboard state from file sizes.

4. Writing fresh metadata tells qubes-guid the clipboard contains text while preserving the timestamp it needs to reject stale copy replies. Sharing the existing writer avoids duplicating that logic.

5. I'd check that a delayed image reply can't overwrite a newer dom0 text copy, that ordinary image transfers still work, and that genuinely oversized copies still trigger the warning. I'd also compare the changes with #361 for overlapping behavior, even if Git merges them cleanly.

6. “Written with AI assistance: AI models found the bug, wrote the patch, the test and this text, ran all tests and reviewed the code, with nothing checked by hand.”

7. Yes. I'd want to see which version was tested, since the image bug requires `main`, and confirm that the receiving qube actually got the new text.
