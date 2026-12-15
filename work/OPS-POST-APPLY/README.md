# post_apply.py

Publishes one new submission from the judge queue after a remote pre-judge approved it: a comment, a reply, an edit
of one of our issues or PRs, a new issue or a new PR. It makes no judgement of its own. It checks that the verdict
approves exactly files the item lists, that the live target still matches what the pre-judge saw and that no
submission of ours already covers it. Then it makes exactly the approved change and reads it back.

It runs on the workstation, which has the GitHub token and the signing key. Python 3 standard library, git, ssh.

    post_apply.py <item-id> [--dry-run]

| exit | meaning |
|---|---|
| 0 | posted, `done/<id>.md` written (with `--dry-run`: every check and, for a new PR, the local signed rebuild passed) |
| 1 | held, `held/<id>.md` written with the reason and what was already done |
| 2 | not claimed (held, done or claimed marker exists) or refused in step 1; nothing written, retry later |
| 3 | bad item id |

`--dry-run` runs every check (style checker, duplicate guards, live state, and for a new PR the fetch, rebuild,
signing and signature check), then stops before any fork creation, push, POST, PATCH or GraphQL mutation. It
writes no `done/` or `held/` marker, logs nothing, prints the note it would write and releases the claim.

## Shared code

`post_apply.py` imports `resubmit_apply.py` and subclasses its `Applier`. It reuses that tool's claim
(`mkdir claimed/<id>`, refused when `held/` or `done/` has the item), queue reads and atomic writes over ssh, REST
client with pagination, token redaction, git auth through the environment, depth-stepped fetch and style-check runner
unchanged. Both files must sit in the same directory. The configuration is the same set of `RESUBMIT_*`
environment variables (see the resubmit README), plus `POST_APPLY_FORK_TRIES` (default 40 polls of
`RESUBMIT_POLL_DELAY` seconds while a new fork appears). The tests ran against `resubmit_apply.py` sha256
`f92a4468c13a66f54c6f2a6dd7e4707cab780c17aec66fd77d427411dff0aa1f` (the copy in `OPS-RESUBMIT-APPLY-REPLY/`).

## Item and verdict

Lanes write free-form items, so the pre-judge pins the exact files in the verdict, and the tool accepts only files
the item lists in `planned`: a judge can approve a lane's text but can't substitute its own. `POST-PREJUDGE.template.md`
lists the fields each kind needs. In short:

| kind | item | verdict, beyond decision, reason, checked_at, judge_model, target, body_file, body_sha256 |
|---|---|---|
| `comment` | `target` `owner/repo#N` | `target_state_seen`, `last_other_activity_seen` |
| `reply` | as comment, optional `in_reply_to` (review comment id) | as comment, `in_reply_to` equal to the item's |
| `issue-edit` | `target` `owner/repo#N`, optional new `title` | `title` (final), `old_title_sha256`, `old_body_sha256`, `target_state_seen`, `last_other_activity_seen` |
| `new-issue` | `target` starting `owner/repo`, `title`, `template` on QubesOS/qubes-issues | `title`, `template` |
| `new-pr` | `target` starting `owner/repo`, `branch`, `base`, one `.bundle` in `planned`, optional `head_commit`, `tree_hash`, `draft` | `title`, `head_commit`, `tree_hash`, `draft` when the item has it |

A title comes from the item's `title` or from a `title_file` in `planned` named by the verdict; every source must
equal the verdict's `title`. Security items (a `[sec:...]` title, `kind_priority` starting `sec`, or `tag`
containing `[sec:`) need `"grounds_check": "pass"`.

## Steps and checks

1. Claim, then refuse (claim released, nothing written) unless: the kind is one of the five (`mail` is refused with
   "mail items stay with the mail judge"); `decision` is `post`; the verdict has `reason`, an ISO `checked_at`,
   `judge_model` naming a Claude model, `target`, `body_file`, `body_sha256`; `not_before` in item and verdict has
   passed; the verdict's `target` has the right form and the item's `target` equals it or starts with it and a
   space; `body_file` (and `title_file`) are in `planned` and the body's sha256 matches; the titles agree; the
   kind's own keys are there and equal between item and verdict (`in_reply_to`, `head_commit`, `tree_hash`,
   `draft`); the branch name is plain; a new PR has exactly one bundle. On QubesOS/qubes-issues a new issue's
   `template` (item and verdict) must be the one its title tag calls for: Minor bug report for `[bug:low]`,
   Feature request for `[feat:...]`, Bug report otherwise. A template anywhere else is refused.
2. Live state. Held if anything below fails.
   - `comment`, `reply`, `issue-edit`: the issue or PR's state equals `target_state_seen`; no comment, inline
     comment or review by anyone but us (bots included) is newer than `last_other_activity_seen`; the newest one by
     a person (bots excluded) is at least an hour old.
   - `comment`, `reply`: no comment or inline comment of ours has exactly this body; `in_reply_to` is a review
     comment on this PR.
   - `issue-edit`: the target is ours; the sha256 of the live title and body equal `old_title_sha256` and
     `old_body_sha256`; the final title equals the verdict's.
   - `new-issue`: no issue of ours in the target repository, in any state, has this title (live
     `issues?creator=faycalbaklouti&state=all`, so no search-index lag).
   - `new-pr`: no PR of ours there, in any state, has this title, and no PR comes from
     `faycalbaklouti:<branch>`. If `faycalbaklouti/<repo>` exists, it must be a fork of the target and must not
     have the branch yet.
3. Text. `style-check --kind <comment | reply | issue | pr-body> --repo <owner/name>` on the exact bytes, with
   `--title` for bodies and `--sec` for security bodies (`issue` for a new issue or an issue edit, `pr-body` for a
   new PR or a PR edit). A non-zero exit or any `FAIL` line holds. Then mechanical checks: no placeholder
   (`PROOF_URL`, `TRACKER_SHA`, `TRACKER_PROOF_URL`, `<PROOF>`). Bodies: a line starting `Models used:`, the
   `[kind:priority]` title suffix, and on QubesOS/Whonix/Kicksecure the last line `Written with AI assistance.`.
   Comments and replies there: a last line starting `Written with AI assistance`.
4. `new-pr`, locally in `<scratch>/<id>/repo`. Picks the bundle head equal to `head_commit` and fetches the target's
   base branch at depth 50, 500, 5000, then unshallow, until the bundle verifies and shares history. It requires the
   bundle's base commit on the base branch and the head tree equal to `tree_hash`. Then it rebuilds every commit
   with `git commit-tree -S<key>` on the same parents (no rebase, so the tree check stays exact), keeping author
   and message bytes. A merge commit, or a commit not authored by our email, is held. It checks the tree again,
   plus `verify-commit` and a `G`/`U` status by the key.
5. Publish (skipped by `--dry-run`).
   - `comment`: `POST issues/N/comments`.
   - `reply`: the same, or with `in_reply_to`, `POST pulls/N/comments/<id>/replies`. The comment is read back by id.
   - `issue-edit`: one `PATCH issues/N` with `body` (and `title`), then read back.
   - `new-issue` on QubesOS/qubes-issues: GraphQL `createIssue` with `repositoryId R_kgDOAeTFYg`, the template,
     and `issueTypeId IT_kwDOAJvXVc4AEsbi` for the two bug templates. It is left out for the Feature template,
     whose own front matter sets the type. Elsewhere `POST issues`. The issue is read back: title, author, not a PR,
     body byte for byte.
   - `new-pr`: creates the fork if needed (`POST forks`, then polls until it exists and is a fork of the target).
     Re-checks that the branch is absent, then pushes with `--force-with-lease=refs/heads/<branch>:` (fails if the
     branch appeared meanwhile). It requires `commit.verification.verified` for every new commit before opening the
     PR with `maintainer_can_modify: true` (and `draft` when approved). It reads back title, base, head branch, head
     SHA, head repository, `maintainer_can_modify`, draft and the body byte for byte.
   - Logs one line with `log_action.sh` and writes `done/<id>.md`: kind, target, result URL, title, body sha256,
     new head, steps, style-check output.
6. Any failure after the claim writes `held/<id>.md` with the exact error and the steps already done. If something
   was already live (a fork, a pushed branch, an opened item, a posted comment), the note says so and says not to
   re-run. The held marker blocks a re-run anyway, and for a new PR the pushed branch and the duplicate guards would
   hold it again. The claim and scratch directory are always removed.

## Token handling

Unchanged from `resubmit_apply.py`. The token is the last field of the token file. REST and GraphQL get it in the
`Authorization` header, git through `GIT_CONFIG_COUNT`/`GIT_CONFIG_KEY_0`/`GIT_CONFIG_VALUE_0` as a basic-auth extra
header, never in argv or a URL. Every error, note and printed line goes through redaction of the token and its
base64 form, GraphQL error payloads included.

## Notes for the operator

- Install next to the reviewed `resubmit_apply.py` and run one `--dry-run` on a real item first. That proves ssh to
  the queue, the style checker, fetching and `commit-tree -S` on the workstation.
- A new fork on GitHub can take a while. If it doesn't appear within `POST_APPLY_FORK_TRIES` polls the item is
  held after the fork request; the fork stays, which is harmless.
- Reading the duplicate lists costs one paginated API call per kind; the hourly limit with the token is 5000.
- The Feature template's issue type comes from GitHub's template front matter. Check the first feature issue once
  by eye.

## Tests

`python3 -m pytest -v test_post_apply.py`, with `RESUBMIT_APPLY_DIR` pointing at the directory that holds
`resubmit_apply.py` (default `../OPS-RESUBMIT-APPLY-REPLY`). Output is in `pytest-output.txt`: 80
passed.

The tests use only stand-ins: bare git repositories as upstream and fork (`file://` URLs), a throwaway ed25519 key in
a temporary `GNUPGHOME`, a local HTTP stub for the REST and GraphQL endpoints (PR heads and commit signatures come
from the fork repository itself), stub scripts for the style checker and `log_action.sh`, and a fake token built at
run time. They cover:

- the happy path of each kind (comment, reply in a review thread, issue edit on an issue and on a PR, body-only
  edit, new issue through GraphQL with each template, new issue through REST elsewhere, new PR with an existing fork,
  with fork creation and as a draft);
- dry runs of every kind;
- each duplicate guard (our comment, our review reply, our closed issue, our closed PR with the same title, a PR from
  the same branch, the branch already on the fork);
- hash and file mismatches (body, title, tree, missing tree, file not in `planned`), and a bundle without the
  approved head or with another tree;
- stale target state (closed target, newer comment, newer review, the one-hour rule with a bot exemption, changed
  live body, changed title, target not ours);
- a checker FAIL per kind, the qubes-issues template rule and a template elsewhere, each mechanical text check, and
  every step 1 refusal (non-Claude judge model included);
- markers that block a claim, an unverified commit after the push, and a failed PR open after the push followed by
  a re-run that changes nothing;
- a read-back mismatch per kind;
- the token never appearing in argv, logs, markers or output, even when a REST or GraphQL error echoes it, and
  reaching git only through the environment.

Four guards were also mutation-checked (quiet period, title duplicate, template mapping, body read-back): with each
guard disabled, its tests fail.
