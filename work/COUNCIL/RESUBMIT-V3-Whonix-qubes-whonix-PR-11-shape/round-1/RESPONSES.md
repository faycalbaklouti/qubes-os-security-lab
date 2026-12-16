# Shape round 1 responses, author Claude Opus 5.5

Tree shipped: 6efcc31fecac4e21c7bf01bad19945a2970cfa6e (commit cf4342e772b16a6b2a9d6ed24faeade8c4b34d4b). shortstat against master: 1 file changed, 40 insertions(+), 2 deletions(-); the previous PR head was 46 insertions, 4 deletions.

1. Smallest fix, diff does only that: kept.
2. Owner and callers: kept; the two `open()` calls in `replace_ip()` each open their own descriptor and share the one opener.
3. No existing safe opener or fixture: agreed; nothing to reuse.
4. Nothing to delete: kept.
5. Consequences (a leaf symlink to the user's own file is skipped; missing files are not recreated): already stated in the commit message and FACTS.md; they go into the body as the one behaviour change.
6. Revert row claimed `activating`: accepted and fixed outside the code. The proof README row now says the boot didn't finish within 240 s and the state query then timed out in qrexec; FACTS.md says the same. No change to the tree.
