# Round 3 (shape) responses, QubesOS/qubes-core-agent-windows#19

Critic: GPT 6.3 Astra (another family than the author, Claude Opus 5.5), verdict `ship`, no blocking points. Tree reviewed and shipped: `3c528710029fb7912cd6d3142942172a5c5ce1ee` (commit `1ee326f75b4f6430b341985f4651fd5f5c9cffa9`), recorded in `TREE`. `git diff --shortstat 02d51a15` before and after this round: 105 insertions, 30 deletions (no change).

## Non-blocking

- Keep the string checks and the release on the refusal paths: agreed, kept. The live run also shows the release working on a failed request: case I's client (client 10) is freed only with this commit; in the four arms without it the agent log never frees it.
- One owner, one decision, one release: agreed, nothing to remove.
- Keep `QpsGetClientToken()`, `QpsRead()`, `MAX_PATH_LONG_WSIZE`, `QpsDisconnectClient()` and the exact `(null)` comparison: agreed, kept.
- Count case I as evidence for removing the impersonation-level guard, not as a passing test of the patched agent: accepted for the texts. The proof page and the fact sheet describe case I as what Windows does with such a write on every build (error 1346, no request reaches the agent), and case H as the test of what this commit does with an identification-level token.
- The new refusals of malformed strings, the exit when `RevertToSelf()` fails, the later disconnect, and the domain-account limit: agreed, kept; the limit is stated in the commit message, the PR body and the proof page.

No code change after this round; the tree that ships is the one reviewed.
