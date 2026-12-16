# Responses, round 2 (patch), PR 547 (RESULT: clean)

NON-BLOCKING
- Opening sentence. Accepted: "qvm-remove can raise AssertionError when it removes one qube and the next is in use."
- Cache sentence. Accepted: split into three sentences.
- Traceback. Accepted: kept the command and the decisive assertion lines only, without the release-specific file line.
- vm: prefix. Kept (used on this file before).
- KeyError limitation. Accepted: in the PR's testing spoiler, no fallback added.
- Test commit after the fix, three arms, CI. Agreed, kept.
- Verification outside commit messages. Agreed.
Trees unchanged (56761aad, 3df6793c); new commits ee260aa, 924528c.
