# Facts for the texts changed by the carried-commit decision (18 Dec 2026)

Context: the pull request on QubesOS/qubes-core-admin that builds on ben-grande's #855 (not opened yet). Ben asked on
16 Dec to keep his commits separate from ours "so we can see what differs", and on 17 Dec to leave out his commits that
ours revert. This round reviews three texts: the first comment on that PR (reply.r2.md), the commit message of
"Cache PCI devices" (commit-msg-cache-pci-devices.txt) and the PR description (body.carry.md).

Verified with git 2.43.0 against upstream main fb2b66d8 and refs/pull/855/head e9da89d7 (both unchanged at 00:09 UTC):
- "Cache libvirt device nodes": the PR's commit is ben's fe4b39ea rebased onto main, with the same author (Ben Grande,
  his original date), the same message bytes and the same verbatim patch-id. It stays in the PR with ben as author.
  The posting step signs it with our key as the committer (faycalbaklouti). Rebasing dropped ben's own signature.
- "Cache PCI devices": ben's original is 47888e0f. Rebasing it onto main conflicted in qubes/ext/pci.py (git reports
  three conflict hunks) in two places that main changed after ben wrote it: the loop over available PCI devices, which
  is now listDevices("pci") (ben's own a974716e and 58d5ba94, merged through #852), and the listing of attached devices,
  which now has an UnknownDevice branch (48cc783a, merged through #929). So the rebased diff (34+/2-) differs from his
  (45+/9-). Decision: the commit becomes ours (author faycalbaklouti). Its message keeps ben's subject and body as they
  are and adds one paragraph naming 47888e0f on #855 and the two places. No Co-authored-by trailer. The repository has
  the same form: a4fa1adb says "Based on marmarek's commit 4edb42c1 under the same name."
- The tree of every commit is unchanged, and the head tree is still d6eadb98, so the tests and the benchmark still
  apply to the branch.
- At "Cache PCI devices", four existing PCI unit tests fail until the next commit (unchanged).
- The PR description's sentence "Ben, your two rebased commits have new IDs and need your signature." is no longer
  true: one of the two is ours now, and we sign the other as committer. The description drops it.
- The comment asks ben one direct question about this: whether he wants to be the author of "Cache PCI devices" again.
  It keeps its other question (a block cache between listings) and the rest of its content.

Ben's words in the commit message: the subject "Cache PCI devices" and the body "Skip PVH when listing attached PCI
devices, as they can't possibly be there." are his text and stay as they are.
