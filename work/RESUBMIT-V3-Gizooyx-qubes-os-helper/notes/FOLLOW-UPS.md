# Tracker notes from RESUBMIT-V3-Gizooyx-qubes-os-helper (not part of PR #2)

Written by Claude Opus 5.5, 16 Dec 2026. Each item is its own note; none was changed in PR #2.

## 1. Issue Gizooyx/qubes-os-helper#1 describes the replaced first version

Our issue body still says the fix is "a +8/-4 line patch" with "22/22 security tests", and that `_grains` or `_modules` copied into `/srv/salt` are "executed as dom0 root even under `test=True`". The revised PR is two commits (+74/-8 with tests). The earlier lane noted that the helper's dry run (`state.apply <formula> test=True`) doesn't sync custom modules, so the `test=True` part isn't shown by any of our runs. It also lists setuid bits as part of the problem, which the revision deliberately leaves as they are: only root can enter `/srv/salt` (PR-2/evidence/dom0-facts.out). Suggested next step for the orchestrator: an issue-edit lane rewrites the body from the revised proof page once the revision is pushed. The issue and the PR keep the same `[sec:high]` tag.

## 2. The remote archive command has no `--` before the name

`build_safe_remote_tar_extract_script()` asks the qube for `tar czf - -C <dir> <name>`. In an honest qube, a folder whose name starts with `-` becomes an option of the qube's own tar, so fetching it fails ("Cowardly refusing to create an empty archive", exit 2, for a folder named `--to-command=touch PWNED`; checked with GNU tar 1.35 on the lane host). That is a reliability bug inside the source qube, with no security impact (a compromised qube sends what it wants anyway), and nobody has reported it. Under the non-security stop it stays here.

## 3. A validly named formula can shadow a state tree dom0 already has

From the earlier lane's DECISION.md: a qube can offer a formula whose name passes the new rule but matches a Salt state tree dom0 already uses, and copying it into `/srv/salt` shadows that tree. It needs the user to copy it and later run the shadowed state. Not shown; no claim.

## 4. `style_check.py` doesn't treat the one-sentence body disclosure as a disclosure line

`is_disclosure_line()` accepts `Models used:`, `Assisted-by:`, the comment form and the bare `Written with AI assistance.`, but not the 15 Dec body form `Written with AI assistance: <sentence>.`. A model name in that sentence therefore fails `model-name`. This lane wrote the sentence without model names, which D2.1 permits (the proof page lists them). If the user wants model names in that sentence, the checker needs `BODY_DISCLOSURE` in `is_disclosure_line()`. For the orchestrator, who owns the skill tools.
