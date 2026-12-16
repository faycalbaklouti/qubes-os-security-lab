# Round 2 (shape) responses, RESUBMIT-V3-linux-utils-2-PR-157

Author: anthropic/claude-opus-5-5. Tree reviewed: cd1730110f24dfa5f99a86127268b8d899b9b833 (head
3f04e1ca55a1b7601b3bede7eb7d60cdc1843357, base main 3272160). This tree ships, and the shape round recorded it in
inputs/TREE.txt.
Critics: ai-gateway/gemini/gemini-4-neon answered `ship`, no blocking points (another family than the author).
openai/gpt-6.3-astra failed after 9 s with no answer, so it counts as not done; nothing from it is claimed.
`git diff --shortstat 3272160 HEAD`: 1 file changed, 1 insertion(+), 1 deletion(-), before and after (no change).

## Five questions (summary of the answer)
Smallest change: yes, one argument. Owner: `process_one_file_link()`, and no other place does the same job.
Helpers: `do_exit()` is reused. Nothing to delete. Beyond the bug: EILSEQ and EINVAL refusals also now name the link.
That is intended and is observed for EILSEQ in the proof (`bad/sub/link`).

## NON-BLOCKING

- Commit body: drop the quoted long path and the "copied fine" clause. Rejected. The commit is signed and already on
  the PR. Nobody has reviewed it, and the tree would stay the same, so a force-push only for wording costs a new
  signature and moves the PR for no change in code. The quoted message is the reported error, and the repository
  quotes error output in commit bodies (`7ff92c5`). The new PR body presents the "copied fine" clause only as part
  of the reported case (round 1 answer).
- Prefix `qrexec-lib:` outside the checker's top-six list: rejected. The repository guide sec. 5 lists
  `component: lowercase summary` subjects (14 of 41), and this directory's history has `qrexec-lib/pack:` and
  `qrexec-lib/unpack:` (13a0ede, 71f5b04, 3ee5516). The WARN is answered in SUMMARY.md.
