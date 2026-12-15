# Responses, round 4 (shape), QubesOS/qubes-core-admin#1022

Author of the code: anthropic/claude-opus-5-5 (the line and the test, 12 Dec), kept unchanged by
the code author of this revision, anthropic/claude-fable-5-2, who wrote the commit message. Shape
reviewers: openai/gpt-6.3-astra (G, ship), ai-gateway/gemini/gemini-4-neon (N, ship),
anthropic/claude-opus-5-5 (O, ship). RESULT: clean, no blocking point, nothing to delete. G and N
are of another family than the one that wrote the code.

Reviewed tree: 6b71803cc50846e4bc8a4bcf3a1f23b06a2c0265 (commit c1cf21dd on d6f47cb4), recorded in
TREE.txt in this folder. It is the tree of the PR's head c15d3ca2; only the commit message differs.
Nothing was edited after the round, so this is the tree to push.

## Non-blocking

G, N, O. The five answers agree: one name more in the tuple of `vm_handler` is the smallest fix,
`vm_handler` owns what `admin.Events` sends and nothing else filters it, the test reuses
`self.vm` and the callback mock of `test_270` to `test_273`, nothing is to delete, and the one
public change is that `qvm-events` no longer shows `features-request`. No change.

G. "The live evidence covers the same production line on 4.3.53, not a package built from that
tree": right, and FACTS.md and the queue item say it in those terms.

O1. The commit is unsigned: the judge signs it and checks the tree before the push (push.md).

O2. The commit message doesn't say that 4.3 is affected: kept out of the commit, as O says.
FACTS.md has it as a reference fact for the PR text (release4.3 is affected and the commit applies
there). No release4.3 PR.
