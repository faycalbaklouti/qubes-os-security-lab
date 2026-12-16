# PR #2071 decision: keep the code, split the tests into their own commit, new body

PR: https://github.com/freedomofpress/securedrop-workstation/pull/2071 (head 73e75e3, tree a5cf1f56, base b7f8edbd)

## Keep the code
- The code on the branch is REV-2071-DEEPLOW's revision for deeplow's review (15 Dec), pushed by the judge as 73e75e3 with the same tree as that lane's 7f2ef29d. That lane's transcript on aws2 (/srv/lanes/REV-2071-DEEPLOW/out.jsonl) has only Claude Opus 5.5 assistant messages (920 direct Anthropic, 180 ai-gateway Anthropic), so the code is Claude-written and readable.
- The production change is deeplow's own sketch for the decoding and the two errors (review comment r4935089453), plus the check on the unquoted path that he asked to keep (r4934868978), plus the unmount message named in the title of #2070. It is what I would write: one owner (copy_pub_key_to_usb, the only consumer of qubes.SelectDirectory output in dom0), no helper added, existing SubmissionKeyException reused, 13 added and 4 deleted production lines.
- Rewriting it would undo code the maintainer just wrote and asked for. No reason to.

## What changes
- Commits: the one commit mixes the fix and its tests. Split it into the fix commit (files/securedrop-submission-key.py, same message, Fixes #2070) and a tests commit (tests/test_submission_key.py). All three new tests fail on the base, so the tests commit comes after the fix. Final tree unchanged: a5cf1f56. No new end-to-end run needed (tree unchanged); the 15 Dec proof on bare metal still holds.
- Body: rewritten by prose_writer.py from FACTS.md, the final diff and three maintainer PRs of this repository (#2072, #2052, #2057); testing fold cut to a few sentences and the decisive lines; disclosure sentence replaces the Models used line.
- Title: unchanged ("Accept USB paths with spaces in submission key export [bug:low]", the fix commit subject plus the tag).
- Kind: bug:low kept. The non-ASCII case writes the public key (not secret) to another folder inside vault, and the control characters come from vault, the user's own offline qube; no boundary crossed by an attacker.
- No reply: nobody asked for this change; our reply to deeplow's review is already posted (r4939505549).

## Reused from REV-2071-DEEPLOW (Claude Opus 5.5)
Code and tests (tree a5cf1f56), fix commit message, the bare-metal proof (tracker proofs/freedomofpress__securedrop-workstation__2071-revision, commit 2354e669) and the CI and three-arm runs on that tree.
