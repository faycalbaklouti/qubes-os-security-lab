BLOCKING: none

NON-BLOCKING:
- The smallest fix is to reject a repository name that differs from the authorized qrexec argument before constructing its path. | The diff does only that, consistent with [unman's original access-control change](https://github.com/unman/shaker/commit/f67aea1fe0a39139238caacfa32c738aa280256c).
- The service owns repository selection. `git/qubes.Git:12` is the sole new comparison, before path construction at line 13. | Keep it there. No duplicate computation or filtering.
- I searched the supplied service, client, Salt state, spec and history for repository validation and argument handling. | Lines 8–9 already check input format and establish the failure convention. No existing helper, constant or fixture performs the comparison.
- No hunk, branch or test needs removal. Lines 10–11 explain why the argument matters. | Keep the comment. No tests were added or changed. The supplied dash checks observe whether a repository is served, rather than merely reaching a guard.
- Calls with missing or empty arguments now fail, including under wildcard policy. | This follows from requiring an exact match. The shipped client already supplies both names. The supplied logs show matching clone, push and pull still work. No existing operator, policy default or packaging behavior changes.

CHOICE: n/a

VERDICT: ship
