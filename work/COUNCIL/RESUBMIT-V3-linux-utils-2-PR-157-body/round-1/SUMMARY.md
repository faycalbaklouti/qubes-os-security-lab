# Council RESUBMIT-V3-linux-utils-2-PR-157-body, round 1 (prose, QubesOS/qubes-linux-utils), author anthropic/claude-opus-5-5

| critic | state | blocking points | verdict | time |
|---|---|---|---|---|
| cut body.md: openai/gpt-6.3-astra | 9 cuts applied, 0 not found | - | - | 34 s |
| reader body.md: openai/gpt-6.3-astra | ok | 0 | lead restated | 33 s |

RESULT: clean (0 open reader points)

Next step for the author: take each cut text as your text, restoring only a required fact a cut removed (the security grounds, a behaviour change, the one case a reviewer would assume was tested), and delete the sentences the reader quoted in answer 6 unless they hold such a fact; the AI disclosure sentence always stays. Done: the text is clean.

## body.md

Cut text: `/srv/lanes/council/RESUBMIT-V3-linux-utils-2-PR-157-body/round-1/cut-body.md` (9 cuts applied, 0 not found in the text).

### Cuts

- REPLACE "When the receiving qube refuses a symbolic link in a file copy, it sends back the link's target as the name of the failing file. The sender prints that name as the link itself." WITH "When the receiver refuses a symbolic link during a copy, it returns the target, which the sender reports as the link."
- REPLACE "The error then points at a file that is not a link and was copied fine, as in QubesOS/qubes-issues#10936:" WITH "In QubesOS/qubes-issues#10936, the error named a regular file that copied successfully:"
- REPLACE "With this commit the receiver sends the path of the link, as the other errors in that function already do." WITH "The receiver now reports the link's path, like the other errors in that function."
- DELETE "The same links are still refused, with the same exit status."
- REPLACE "I ran this on Qubes OS 4.3.2 and copied test trees from dom0 with `qvm-copy-to-vm` into a Fedora 44 qube." WITH "On Qubes OS 4.3.2, I copied test trees from dom0 to a Fedora 44 qube with `qvm-copy-to-vm`."
- REPLACE "The qube ran three versions in turn: the official qubes-utils-libs 4.3.19, 4.3.19 with this commit, and 4.3.19 with the commit reverted." WITH "I tested qubes-utils-libs 4.3.19 in turn as shipped, patched and reverted."
- REPLACE "For an absolute link, the official and reverted builds name the target and this commit names the link, and all three exit with status 67." WITH "For an absolute link, only the patched build names the link instead of its target. All three exit with status 67."
- REPLACE "An allowed relative link still copies in all three, and the CI test commands, run locally, pass on this commit." WITH "An allowed relative link copied in all three. The CI commands passed locally on this commit."
- REPLACE "Reverted: 4.3.19 with this commit reverted" WITH "Reverted: 4.3.19"

### Reader

1. A failed symlink copy names the link target in the error, so the user can end up investigating a file that copied successfully. This change makes the error identify the rejected symlink instead.

2. Users copying files between qubes see the wrong path when the receiver refuses a symlink. The sender identifies the target as the offending link.

3. The receiver returns the symlink's own path instead of its target.

4. That’s the path the sender expects to display, and it matches how the receiver reports other errors in the same function.

5. I’d check that the error names the rejected link for both relative and absolute targets, that valid symlinks still copy, and that the criteria for refusing a link haven’t changed.

6. “Written with AI assistance: a person reported the bug, and an AI agent wrote the patch and this text and ran the tests on bare-metal Qubes OS, with nothing checked by hand.”

7. Yes. I’d want to see the same copy fail with the correct path after the fix and confirm that ordinary copies still work.
