# CT-20261214-Kicksecure-privleap-11: done

Judge: JQ-COMMENTS-20261214 (I didn't write the planned text), 14 Dec 2026 04:41-04:42Z. Matrix inbox checked: no invisiblethingslab.com message after 2026-12-13T00:25Z.

Actions: (1) closing note on our PR Kicksecure/privleap#12; (2) closed #12 unmerged (PATCH state=closed, HTTP 200, closed_at 2026-12-14T04:42:27Z; PRs have no state_reason). Issue #11 is left open for ArrayBolt3.
URL: https://github.com/Kicksecure/privleap/pull/12#issuecomment-7687840078
Verified: re-fetched; body identical, ArrayBolt3/privleap@64790b1 renders as a commit link, inline code renders, "Written with AI assistance." last. #12 is closed and unmerged, #11 is open.

## Checks before posting
- #12 open and unmerged, 0 comments, 0 reviews. #11 has only ArrayBolt3's comment of 13 Dec 15:57Z.
- 64790b14 adds `current_stream_stdin = None` in the same new-section block of parse_config_file() as #12 (commit diff), and it is on arraybolt3/trixie (GitHub compare 64790b14...arraybolt3/trixie: ahead_by 2, behind_by 0).
- privleap master uses "Multiple '<Key>' keys in action" for AuthorizedUsers, AuthorizedGroups, TargetUser and TargetGroup, and #12 returns the same message for StreamStdin.
- Duplicates: no PR in Kicksecure/privleap carries 64790b14. ACTIONS.md's last entry for #12 is our 13 Dec 02:20Z body edit.

## What I changed and why
- The commit is written as ArrayBolt3/privleap@64790b1 so GitHub links it, because a bare SHA from a fork doesn't auto-link in Kicksecure/privleap.
- The placeholder "Multiple ... keys" became the real message, `Multiple 'StreamStdin' keys in action '<name>'`.

## Posted text

~~~~markdown
Closing this in favor of ArrayBolt3/privleap@64790b1 on your `arraybolt3/trixie` branch, which has the same reset. For the duplicate `StreamStdin` keys, the check here returns `Multiple 'StreamStdin' keys in action '<name>'`, the same error the other keys give, in case it's useful when you fix that.

Written with AI assistance.
~~~~
