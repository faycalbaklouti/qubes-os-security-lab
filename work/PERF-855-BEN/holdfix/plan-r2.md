

## Hold fix, 16 Dec 23:05 UTC (pre-judge hold PERF-855-BEN-benpr, automatic round 1; Claude Opus 5.5)

The pre-judge held the new-pr item for three text fixes, tree 046b8a66 unchanged. Plan, one change per point:

1. Commit e4ecb9e8's subject is 61 characters and `style-check --kind commit-msg --repo ben-grande/qubes-core-admin`
   fails above 60. Options: (a) "tests: block device fixtures for online libvirt, any port" (57), (b) "tests: block
   fixtures with libvirt online and any port" (54; "block" can read as a verb), (c) "tests: fix block fixture
   offline_mode and QubesDB port" (55; names the mechanism but "fix" overstates a fixture change). Chosen (a): keeps the
   words of the old subject and the repository's `tests:` prefix. The body of the message stays. Done with a reword of
   that one commit and a replay of the three commits above it (git rebase), so commits 3-6 get new ids. Check: each new
   commit's tree equals the old one's, the head tree stays 046b8a6630c1444e03b003fa4271c8e2be0a7a54, ben's e9da89d7 stays the
   parent of commit 1.
2. The PR body says "on a bare-metal Qubes OS 4.3.53 dom0". 4.3.53 is the qubes-core-dom0 version; the release is 4.3.2
   (proof page: "bare-metal Qubes OS 4.3.2 host. Its dom0 has qubes-core-dom0 4.3.53-1"; logs: "installed:
   qubes-core-dom0-4.3.53-1.fc41"). New words, as the judge gives them: "on a Qubes OS 4.3.2 dom0 with qubes-core-dom0
   4.3.53". The other "4.3.53 package" phrase in the body names the package and is right.
3. The disclosure says GPT 6.3 Astra "reviewed ... this text"; it also cut it (council PERF-855-BEN-benpr-body rounds
   1-3, cut-only). New: "GPT 6.3 Astra reviewed the plan, the patch and both trees, and reviewed and cut this text".
4. Proof page: its commit table names commit 0003 by the old subject and `patches/` holds the old patch files. Update
   the table row and regenerate `patches/` from the new commits (git format-patch), so the page shows the commits the PR
   carries. Run logs (`results/unit/*.log`) stay verbatim: they record runs of the same trees under the pre-signing ids
   and old subject. The page already says signing changes the ids, not the tree. The body's proof link goes back to the
   PROOF_URL placeholder and the item's "proof" to the folder path, so the publisher publishes the refreshed page and
   fills the permalink.

No other word of the body changes, so no new prose cut (the judge: re-run only if the body changes beyond those words).
Checks: style-check commit-msg on all six commits with --repo ben-grande/qubes-core-admin, pr-body with title, shape
on the new head, issue on the proof README; 0 FAIL each. Then the item file gets the new head_commit, commits, bundle,
bundle sha256 and body sha256.

### Revision after plan round 1
Point 1 subject: "tests: adapt block fixtures for online libvirt and any port" (imperative, 59 characters).
Point 2 words: "on a bare-metal Qubes OS 4.3.2 dom0 with qubes-core-dom0 4.3.53".
Point 3 words: "GPT 6.3 Astra reviewed the plan, the patch, both trees and this text, and cut this text"; also
"three commit messages" (was "two"), which the reword makes true.
Answers to round 1 in RESPONSES.md. Done: all six trees equal the old ones, head tree 046b8a66, style-check 0 FAIL.
