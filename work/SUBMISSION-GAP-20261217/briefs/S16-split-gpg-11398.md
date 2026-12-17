TASK: Turn the public patch for QubesOS/qubes-issues#11398 into a tested PR on QubesOS/qubes-app-linux-split-gpg, through the submission council, ready for a judge. The bug: a Split GPG client can make the backend trust any key in its keyring for all clients, because the client's `--trusted-key` (and `--trust-model`) options reach the vault's gpg. The issue went out on 12 Dec with the patch linked from our tracker, but no PR, and no record gives a reason. Suggested lane: SPLIT-GPG-11398-PR. The patch, its tests and the texts are written by the writer gate's Claude model (Claude Fable 5.1, else Claude Opus 5.5; never a Gemini or GPT model). This is executable work, not a context handoff.

CONTEXT (lab host `ssh aws`, R = /srv/qubes-lab/runs/completion-20261212)
- Kind: [sec:low] (SEC-GROUNDS-20261214, decision "left as is"); the issue carries `P: minor`. An issue and its fix PR share the tag.
- Live issue: #11398, body rewritten on 16 Dec (RESUBMIT-V3-ISSUES-qi-4). One comment, by DemiMarie: "That is so wierd. gpg making this persistant is… odd." (GITHUB-SNAPSHOT QubesOS__qubes-issues__11398.json). No PR is linked.
- Evidence: tracker advisories/02-outside-threat-model-worth-fixing/07-LOW-split-gpg-vault-crash-and-trust-poisoning.md (the live run of 12 Dec on bare-metal Qubes OS 4.3.2 with the shipped qubes-gpg-split 2.0.87: `TRUST_UNDEFINED` became `TRUST_ULTIMATE` for another client; the current patch rebuilt on upstream 2.0.88; `make -C src check` fails without the patch and passes 14 tests with it); its proof links and the rebuild record under verification/adversarial-review/second-pass/patch-evidence/qubes-app-linux-split-gpg/. Upstream main 2.0.89 at 7cf7339 (15 Dec) still has the bug.
- Regression risk a maintainer will ask about: the advisory notes that every sops encryption through qubes-gpg-client-wrapper passes `--trusted-key` for each recipient. The fix must keep normal sops use working, or the PR must say exactly what changes for sops users.
- Repository guide: qubes-code-quality/references/repos/qubes-app-linux-split-gpg.md (read it before your first edit; if it doesn't exist, follow the repository's own option handling and tests).
- SEC-SEND (13 Dec) noted that a PR needs a branch and the three-arm proof first. The patch in the tracker is a starting point, not wording or code to keep.
- Pause: since 15 Dec the orchestrator holds new PRs until it releases them. Queue anyway; the hold is applied at the queue.
- Rules: the AGENTS.md files in your context; skills qubes-code-quality, qubes-description-quality and qubes-submission-council. Tests go in their own commit; the PR text ends with `Fixes QubesOS/qubes-issues#11398` and the disclosure sentence.

DUPLICATE SEARCH (first)
1. QubesOS/qubes-app-linux-split-gpg pull requests, open and closed, about `--trusted-key`, `--trust-model` or option filtering: `curl -s 'https://api.github.com/search/issues?q=repo:QubesOS/qubes-app-linux-split-gpg+is:pr'` (one call; on a rate limit, note it and go on).
2. #11398's timeline for linked PRs (snapshot `linked` field, or one API call to `/repos/QubesOS/qubes-issues/issues/11398/timeline`).
3. Tracker docs/submissions.md and the JUDGE-QUEUE.
If anyone already opened a fix, stop: STATUS `blocked: duplicate <url>`.

WORK
1. PLAN.md: where the option filtering lives and who owns it, the options (refuse the two options outright, or accept them only in a form that can't change the vault's trust database), the sops consequence of each, and the maintainers' likely preference with evidence from the repository (its existing allow-list of gpg options and how earlier option fixes were done). Council plan round.
2. The patch, one commit, author faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>, unsigned, no Co-authored-by; tests in their own commit, in the repository's existing test suite.
3. End-to-end proof on a Qubes OS 4.3.2 lab under the capacity and lock rules: stock, patched and reverted runs of the two-client trust change with the built package, plus normal use (sign, verify, encrypt to a recipient, and one sops round trip).
4. Shape round on the final tree (record the tree hash), then the PR text: the problem for the package maintainer, security grounds first, testing in the bold spoiler, decisive lines folded, PROOF_URL for the link. Council rounds until clean.
5. A publish-ready proof folder with a Claude-written README, checked against the tracker's .gitignore.
6. Queue R/JUDGE-QUEUE/items/SPLIT-GPG-11398-PR.json (kind `new-pr`, target QubesOS/qubes-app-linux-split-gpg, title ending [sec:low], branch, base, one .bundle, head_commit, tree_hash, proof, council paths, model record).

DELIVERABLE: R/SPLIT-GPG-11398-PR/ with PLAN.md, the patch, bundle and proof, the texts, SUMMARY.md (which model did which step) and a one-line STATUS written last; the queue item.
CONSTRAINTS: no credentials: never post, push, comment, mail or publish; don't start subagents (council.py is allowed); never post on Matrix; remove any VM or throwaway qube you create.
STOP WHEN: STATUS, SUMMARY.md and the queue item exist with clean last council rounds, or STATUS says why not. Print `WORKING: SPLIT-GPG-11398-PR - <phase>` before long passes.
