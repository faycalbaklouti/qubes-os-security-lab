# resubmit_apply.py

Posts one reworked pull request after a remote pre-judge approved it. It makes no judgement of its own. It checks
that the live PR still matches what the pre-judge saw, then pushes exactly the approved tree as signed commits,
sets exactly the approved body (and title), and posts the approved reply comment when the item has one.

Runs on the workstation, which has the GitHub token and the signing key. Python 3 standard library, git, ssh.

    resubmit_apply.py <item-id> [--dry-run]

| exit | meaning |
|---|---|
| 0 | posted, `done/<id>.md` written (with `--dry-run`: every check and the local rebuild passed) |
| 1 | held, `held/<id>.md` written with the reason and what was already done |
| 2 | not claimed (held, done or claimed marker exists) or refused in step 1; nothing written, retry later |
| 3 | bad item id |

`--dry-run` runs every check (including the reply's hash, style check and duplicate check), fetches, rebuilds and
signs the commits locally and checks the signatures, then stops before any push, PATCH or comment. It writes no `done/` or `held/` marker and logs nothing; it prints the note it would
write and releases the claim.

## Steps and checks

1. Claim with `mkdir claimed/<id>` on the lab host (refused if `held/<id>.md` or `done/<id>.md` exists). Refused
   (claim released, nothing written) unless: the item kind is `pr-revision`, `pr-keep` or `pr-body-edit`; the
   verdict exists with `decision: post`; `not_before` in the item (and in the verdict, if set) has passed; the item
   has `body_file`; the body file's sha256 equals `body_sha256`; the title file (if any, whitespace stripped)
   equals the verdict's `title`; for `pr-revision`, the item has `branch`, `base`, `tree_hash`, exactly one
   `.bundle` in `planned`, and the verdict's `tree_hash` equals the item's. The optional reply: the item's
   `reply_file` and the verdict's `reply_sha256` must both be present or both absent, and the reply file's
   sha256 must equal `reply_sha256`.
2. Reads the live PR. Held if: it isn't open; its head SHA differs from `pr_head_seen`; any issue comment, inline
   review comment or review by anyone but `faycalbaklouti` (bots included; comments count by the later of
   created and updated time) is newer than `last_other_activity_seen` (an empty value means any such activity
   holds); the effective title (title file, else the live title) differs from the verdict's. For `pr-revision`,
   also held if the newest comment or review by another person (bots excluded) is under 24 hours old, if the PR's
   base or head branch differs from the item's, or if the head repository is gone. With a reply, also held if an
   issue comment by `faycalbaklouti` with exactly the reply's body already exists (so a retry never posts it twice).
3. Runs `style-check --kind pr-body --repo <owner/name> --title <title> <body>` on the exact bytes. A non-zero
   exit or any `FAIL` line holds the item. Then mechanical checks: a line starting `Models used:`; on QubesOS/*
   the last line is `Written with AI assistance.`; the title ends with `[(bug|sec|perf|feat):(low|mid|high)]`.
   With a reply, also `style-check --kind reply --repo <owner/name> <reply>` on its exact bytes (non-zero exit or
   any `FAIL` holds) and, on QubesOS/*, the reply's last line starts `Written with AI assistance`.
4. `pr-revision` only, in `<scratch>/<id>/repo`:
   - reads the bundle and picks the head equal to the item's `head_commit` (or the only head);
   - fetches the PR base branch from the base repository and the PR head branch from the head repository (both
     clone URLs from the API) at depth 50, 500, 5000, then unshallow, until `git bundle verify` passes and the
     bundle head has a merge base with the base branch;
   - checks that the fork branch is still `pr_head_seen` and that the bundle head's tree equals `tree_hash`;
   - rebuilds every commit in `base..bundle-head` with `git commit-tree -S<key>`, keeping the author name, email,
     date and exact message bytes; the committer is our identity, now. Held for a merge commit or a commit not
     authored by our email (that guards against re-signing upstream commits);
   - checks the final tree again, and `git verify-commit` plus a `G` or `U` status by the signing key (`%GF`,
     `%GK` or `%GP`) on every new commit.
   Then pushes `<new-head>:refs/heads/<branch>` with `--force-with-lease=refs/heads/<branch>:<pr_head_seen>`,
   polls the PR until its head is the new SHA, and requires `commit.verification.verified` on every new commit.
5. One PATCH with `body` (and `title` when a title file exists), then reads the PR back and compares the body
   byte for byte and the title. Logs one line with `log_action.sh`.
6. With a reply: one `POST /repos/<owner>/<repo>/issues/<n>/comments`, then reads the comment back by id and
   compares its body byte for byte, and logs a second line with the comment URL. If this step fails, the push and
   the PATCH are already live, so `held/<id>.md` says exactly that and that only the reply is missing, with the
   reply file and its sha256, so a person or judge can post it by hand. Nothing is pushed again: the held marker
   blocks a re-run, and the moved PR head would hold it in step 2 anyway. If the POST succeeded but the read-back
   failed, the note gives the comment URL and says not to post it again.
7. Writes `done/<id>.md` (PR URL, what changed, new head, body sha256, reply sha256 and comment URL, verdict
   path, the style-check outputs). Any failure after the claim writes `held/<id>.md` with the exact error
   and the steps already done. The claim and the scratch directory are always removed.

## Token handling

The token is the last whitespace-separated field of the token file. The REST client sends it as a header, and git
gets it as `http.https://github.com/.extraheader` through `GIT_CONFIG_COUNT`/`GIT_CONFIG_KEY_0`/`GIT_CONFIG_VALUE_0`
in the environment (with `credential.helper` emptied and `GIT_TERMINAL_PROMPT=0`). It never goes into argv or a
URL. Every error text, marker and printed note passes through a redaction of the token and its base64 form.

## Files

| reads | on |
|---|---|
| `JUDGE-QUEUE/items/<id>.json`, `JUDGE-QUEUE/verdicts/<id>.json` | lab host (ssh) |
| the item's `body_file`, `title_file`, `reply_file`, and the `.bundle` in `planned` | lab host (ssh) |
| token file, the style checker | workstation |

| writes | on |
|---|---|
| `JUDGE-QUEUE/claimed/<id>/` (removed at the end) | lab host |
| `JUDGE-QUEUE/done/<id>.md` or `JUDGE-QUEUE/held/<id>.md` (written through `.tmp` and `mv`) | lab host |
| `<scratch>/<id>/` (removed at the end), one line in ACTIONS.md through `log_action.sh` | workstation |

## Configuration (environment, defaults for the workstation)

| variable | default |
|---|---|
| `RESUBMIT_QUEUE_HOST` | `aws` (empty: queue paths are local, used by the tests) |
| `RESUBMIT_QUEUE_ROOT` | `/srv/qubes-lab/runs/completion-20261212/JUDGE-QUEUE` |
| `RESUBMIT_GITHUB_API` | `https://api.github.com` |
| `RESUBMIT_TOKEN_FILE` | `/home/user/ghub` |
| `RESUBMIT_STYLE_CHECK` | `~/.omo/agent/skills/qubes-description-quality/tools/style-check` |
| `RESUBMIT_LOG_ACTION` | `/tmp/opencode/completion-20261212/log_action.sh` |
| `RESUBMIT_SCRATCH` | `/home/user/sec/tmp-apply` |
| `RESUBMIT_SIGNING_KEY` | `C639016166787AC6` |
| `RESUBMIT_GIT_NAME`, `RESUBMIT_GIT_EMAIL` | `faycalbaklouti`, `133955468+faycalbaklouti@users.noreply.github.com` |
| `RESUBMIT_POLL_TRIES`, `RESUBMIT_POLL_DELAY` | `10`, `3` seconds (PR head after the push) |

## Notes for the operator

- An old `held/<id>.md` blocks the item even when a new verdict says post (for example
  `held/RESUBMIT-CODE-core-admin-w2b-1018.md` from the Gemini span). Move it away deliberately once the pre-judge
  has written a verdict for the new item.
- Signing uses the workstation's git configuration (`gpg.program`, split GPG included). Run one `--dry-run` first
  to confirm that `commit-tree -S` and `verify-commit` work there.
- A bot comment newer than `last_other_activity_seen` holds the item. Pre-judges should record bot activity too.
- The tool fetches only the PR head branch from the fork. A bundle whose prerequisites exist only on another
  fork branch fails `git bundle verify` and is held.

## Tests

`python3 -m pytest -v test_resubmit_apply.py` (output in `pytest-output.txt`: 39 passed). They use only stand-ins:
bare git repositories as upstream and fork (`file://` URLs), a throwaway ed25519 key in a temporary `GNUPGHOME`, a
local HTTP stub for the GitHub endpoints that reads the PR head and the signature state from the fork repository
itself, and stub scripts for the style checker and `log_action.sh`. They cover: the `pr-revision` and
`pr-body-edit` happy paths (signed rebuilt commits with the original author, date and message bytes, the same
tree, the body and title read back), deepening when the bundle base is more than 50 commits old, a dry run that
changes nothing, every step 2 hold (closed, head moved, newer comment, review and inline comment, paginated
activity, the 24-hour person rule with a bot exemption), a checker FAIL, each mechanical text check, each step 1
refusal, existing markers, a force-with-lease rejection after a concurrent push, an unverified commit after the
push, and that the token never appears in argv, markers, output, logs or a server error that echoes it (from the
PATCH and from the comment POST). The reply tests cover: the reply posted after a revision and with a
`pr-body-edit` (PATCH before POST, read back by id, URL in the done note), a dry run that checks the reply and
posts nothing, the step 1 refusals (hash mismatch, either key without the other), a reply style `FAIL` and a
missing disclosure line holding before any change, an existing identical comment holding without a push or
post, and a failed POST after a successful push holding with the "only the reply is missing" note, with no second
push on a re-run.
