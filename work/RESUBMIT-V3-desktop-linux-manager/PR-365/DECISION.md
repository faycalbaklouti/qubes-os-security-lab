# QubesOS/qubes-desktop-linux-manager#365: decision

Decision: rewrite, queued as pr-revision. Every changed line written in this lane by Claude Opus 5.5. The PR head's code was written by Gemini 4 Carbon (RESUBMIT-ATTRIB/attribution.json), so nothing of it is reused.

- Bug: `copy_to_global_clipboard()` (the owner, used by Global Config and the updater) keeps the previous `.metadata`; with main's image clipboard qubes-guid then pastes an image copied earlier in a qube instead of the dom0 text.
- Head: a copy of `write_metadata()`'s 15 fields in gtk_utils (two writers of one record) plus a size limit, an error dialog, an empty-text check, a umask, a monotonic clock and a new write order, none with a symptom shown.
- Plan round 1 started from option A (delete the stale record, the design of lane RESUBMIT-CODE-desktop-linux-manager-w2, never queued). The critic showed A drops the timestamp qubes-guid uses to discard replies to older copy requests. Chosen: B, move qui-clipboard's existing writer into gtk_utils as `write_clipboard_metadata()` and call it from `copy_to_global_clipboard()`; qui-clipboard calls the moved writer. qui-clipboard keeps its own constants so the branch merges cleanly with HW42's open #361.
- Commits: "Record dom0 text copies in the global clipboard metadata" (fix), "Test the clipboard metadata of a dom0 text copy" (test). Title changes to the fix subject plus [bug:mid].
- Proof: new live run in this lane, 16 Dec, bare-metal Qubes OS 4.3.2 with gui-daemon and gui-agent from main: official 4.3.26 pasted the image, the change pasted the text, official again the image; two regression checks passed (proof-for-publish/QubesOS__qubes-desktop-linux-manager__365-r2/). It replaces the 12 Dec proof of the old head.
- Left out (tracker notes from lane RESUBMIT-CODE-desktop-linux-manager-w2 stand): a size limit for these dom0 copies (HW42's #361 adds one to qui-clipboard), duplicated clipboard path constants.
- shortstat: head 4 files +249 -10 (vs its base d5aefb9); revision 3 files +68 -30 (vs main), of which 27 lines move unchanged. Non-test changed lines: head 84, revision 67 (54 of them the move).
- No reply: nobody reviewed the PR.
