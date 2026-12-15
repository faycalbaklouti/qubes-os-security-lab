BLOCKING: none

NON-BLOCKING:
- Round-10 point from GPT 6.3 Astra (the sentence claimed what the requester saw) is fixed. The text now says only "The requester can review the changes in the PR", and `commit_id = pr_details['head']['sha']` (line 509) supports "uses the current PR head when it handles the request". | No change.
- Round-10 point from Claude Opus 5.5 (wrong time window) is fixed. The visible text names no window. The proof README window matches the code: the comment is stored only when the job still runs (537 to 557), `github_event()` checks the context but not the state (422 to 435), and `run_test_pr()` reads the head again. All cited line ranges match the excerpt. | No change.
- Every visible claim is on the proof README or in the logs; I found no mismatch. | No change. What I compared:
  - the three table rows against the before and after traces (statuses per web server, the 500 at `repo/database.ini`, identical content and mode hashes for qubes-core-qrexec);
  - the pipeline claims (10.9 to 16 s, `ci_config_path` null, two authors with association NONE, merge commits by the bot);
  - the HEAD evidence (2837 bytes and ETag `"6b1f5100-b15"` for both paths, a 20-byte symlink in the archive);
  - the mode 0311 case in `check-after-unzip.log`, umask 0022, and the 0755 to 0644 case;
  - commit 500709b upstream, whose message is "zipfile module doesn't support symlinks in zip archives, change to unzip subprocess" (https://github.com/QubesOS/openqa-tests-qubesos/commit/500709b).
- Required before posting: the `Models used:` line doesn't name this round's reviewers. The critic in the `anthropic_claude-fable-5-2` slot reviewed the Opus revisions and is missing from "review by". | Take "review by" from the round-11 council record, in the PR text and in the proof README.
- Optional, W6: the contrast between sentences 3 and 4 is left implicit, so sentence 3 reads as an unrelated fact. "The requester can review the changes in the PR. The API uses the current PR head ..." | "But the API uses the current PR head when it handles the request, which can differ from the revision the requester reviewed."
- Optional, W9: the title, the commit message and the quoted error say "repo artifact", but the text and table header say "repo archive". | Use "repo artifact" in sentence 1 and in "So I expect the author can change what the repo artifact contains"; keep "archive" for the zip itself. marmarek's commit 500709b uses both words this way.
- Optional, T7 and D4.3: the move effect is a rename, so it needs the target on the same file system as the builds. The container was one overlay, and the README says the layout on openqa.qubes-os.org is unknown. | Add to the cause sentence: "... into the build, when both are on one file system." The symlink effect doesn't depend on it, so the `sec` grounds stand.
- Optional, W4: the commit body states "A PR author controls the repo artifact" as fact, while the PR text says "So I expect", and no PR was opened. | Only if the commit is amended for another reason: "The repo artifact can come from a PR, so its content is not trusted", as the docstring says. Not worth a new patch round on its own.
- Checker result for the lane note: `style_check.py --kind pr-body` gives 0 FAIL and 0 WARN (604 visible words). The linguistic detectors were skipped because spaCy isn't installed here, so I read D0 by hand. `--kind commit-msg` warns that `api:` is not a repository prefix. | Answer that WARN with: 500709b's subject is "api: fix symlinks handling in gitlab artifacts", so the prefix and lower case are marmarek's own form.
- Decisions I agree with, each with its source. | Keep.
  - One helper for both entry points instead of two copies: marmarek on PR #3, "This is redundant to `setup_environ()`" (https://github.com/QubesOS/openqa-tests-qubesos/pull/3).
  - `untrusted_` names in the helper: `untrusted_data` in `verify_webhook_obj`, norms file section 2.
  - Real archives as test data: "Python tools must work against real data", norms section 7, PRs #32 and #38.
  - Who controls the input in one sentence: https://github.com/QubesOS/qubes-linux-utils/pull/65.
  - Disclosure last: https://github.com/QubesOS/qubes-desktop-linux-manager/pull/338.
  - The mode change stated as a cost for the maintainer to judge: I found no link showing which side marmarek prefers, so stating it is right.
- Trade-off on length: the repository norm is "a sentence or three" (norms sections 6 and 8, median 19 words), and the visible text is six paragraphs and a table. Maintainers would choose shorter, but each paragraph carries a fact D4.1 or D2.3 requires. | No cut. If a maintainer asks for less, the first candidates are the two sentences on the HEAD requests, which the README already has.

CHOICE: n/a. The text offers no option this round. It carries round 10's option A in GPT 6.3 Astra's wording, which is the right one because it claims only what line 509 shows and leaves the window to the proof README.

VERDICT: ready after the non-blocking changes
