# Facts for a comment on QubesOS/qubes-desktop-linux-manager#366, answering marmarek

## The thread

- Our question (16 Dec 19:01 UTC): "Should #366 or a separate PR escape the description in the devices widget's notifications?"
- marmarek (19:59 UTC): "It's okay to add it here"
- So the comment tells him it is added in this PR and how it was tested. Nothing to ask.

## Facts (all verified; the PR body and the proof page carry the details)

1. Two commits were added on top of the PR's two. The fix escapes the message once in `emit_notification`, where the widget builds every device notification (one changed line). The test in `qui/tests/test_device_widget.py` checks the escaped body. The seven callers pass plain text; the microphone notification builds its own body and is unchanged.
2. Tested on bare-metal Qubes OS 4.3.2 with the change backported onto 4.3.26, as the earlier menu test. A throwaway qube published a USB device whose description is `<b><u>FAKE DOM0</u></b>` into its own QubesDB. With the released 4.3.26 package, the "Device available" notification in dom0 showed "FAKE DOM0" bold and underlined and dropped the tags. With the change, the notification shows the tags as text. The CHERRY "Wireless Mouse & Keyboard" name and an ordinary SanDisk name read the same with both packages.
3. The proof page with the screenshots and the notification bodies as the daemon received them: PROOF_URL

## Rules for the text

- Start with `@marmarek`, then sentence 1: it is added in this PR (the two new commits).
- 2 to 4 sentences, plain developer prose. One link (PROOF_URL). At most one code identifier.
- No disclosure line: the lane adds it.
- Don't repeat the PR body; don't thank.
