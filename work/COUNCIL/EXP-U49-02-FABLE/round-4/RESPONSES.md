# Responses, EXP-U49-02-FABLE round 4 (shape, ship)

Written 2026-12-17 by anthropic/claude-opus-5-5 in lane EXP-U49-02-FABLE-A2; round 4 had no RESPONSES.md before. Verdict
`ship` from all three critics (GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5; actual models as configured) on tree
`9ace9833c825f3f210bc1726018041f86e544196` (TREE.txt). No hunk, branch or spec line changed afterwards: the tree that
ships is still this one. Only the commit message was reworded (see round 3's RESPONSES.md); a message isn't part of the
tree, so this shape verdict stands, and the message goes through the prose council of EXP-U49-02-FABLE-A2-pr.

## ai-gateway/gemini/gemini-4-neon

| Point | Outcome |
|---|---|
| Drop the signpost "This has two costs"; say the flag is checked for the value 1 | Fixed in the commit message. |

## anthropic/claude-opus-5-5

| Point | Outcome |
|---|---|
| Delete the libblkid paragraph of the commit message | Fixed: removed. |
| Optional shorter subject "Skip qube volumes on import" | Rejected: "Skip qube volumes in zpool import" is 33 characters, within C5.1's 60; it names the command, and the PR title is the subject plus the tag. |
| At the rebase onto an OpenZFS release with the fixed `HAVE_UDEV_DEVICE_GET_IS_INITIALIZED` test, use `udev_device_is_ready()` or drop the patch if upstream takes the check | Out of scope for this tree: it applies to a later version bump. Recorded as a follow-up in the lane SUMMARY.md for whoever rebases the patch. |

## openai/gpt-6.3-astra

| Point | Outcome |
|---|---|
| Keep both hunks and the two spec lines; one decision, one caller; the separate predicate; no tests to delete | Kept. |
| The filter also applies to explicit directory scans and to `zdb -e` and `zhack`, and block devices drop out without udev data | Directory scans and the missing udev database are stated in the PR text. `zdb -e` and `zhack` share the search code but weren't run, so the proof page lists them under "Not covered" instead of the PR claiming a tested behaviour. |
| The shape checker counts zero code lines because the C change is inside a patch file | Recorded: 31 added C lines in the carried patch and two spec lines. |
