# OPS-POST-APPLY

skills loaded: qubes-description-quality, qubes-code-quality, qubes-submission-council (SKILL.md and the style-check options) 2026-12-14T17:47Z

`post_apply.py` publishes approved new submissions (comment, reply, issue-edit, new-issue, new-pr) from the judge
queue and refuses `mail`. `POST-PREJUDGE.template.md` is the pre-judge brief that writes the verdicts it needs.
Internal tooling only: nothing was pushed, posted or queued, and no real queue item was touched.

| file | what |
|---|---|
| `post_apply.py` | the executor; imports and subclasses `Applier` from `../OPS-RESUBMIT-APPLY-REPLY/resubmit_apply.py` (unchanged, sha256 f92a4468...aa1f), so the claim, queue I/O, API client, redaction, git auth and style-check runner are shared, not copied |
| `test_post_apply.py` | 80 tests with stand-ins (bare repos, throwaway GPG key, REST and GraphQL stub, runtime-built fake token) |
| `pytest-output.txt` | full verbose run: 80 passed in 47.86 s (aws2, Python 3.12.3, pytest 7.4.4, git 2.43.0, gpg 2.4.4) |
| `POST-PREJUDGE.template.md` | pre-judge brief with `{ITEMS}` and `{LANE}`, modelled on RESUBMIT-PREJUDGE |
| `README.md` | steps, checks, item and verdict keys, token handling, operator notes |

## Decisions the orchestrator should know

- The verdict names the exact files it approves (`body_file`, optional `title_file`), and the tool accepts only
  files the item lists in `planned`. Today's items are free-form (titles and bodies inside `planned` files, prose in
  `target`). This lets a judge approve a lane's text without being able to substitute its own. An item whose file
  mixes title, body and notes (for example IF2-10621's `---8<---` format) has to be split by its lane first; the
  template tells the judge to hold it.
- The duplicate cases (same comment body, same title, same branch, branch on the fork) write `held/` rather than
  refusing silently, as `resubmit_apply.py` does for an identical reply, so the reason is recorded and nothing
  retries.
- Mechanical extras beyond the brief, each one line in the README:
  - refuses a verdict whose `judge_model` isn't a Claude model;
  - holds on placeholders (`PROOF_URL`, `TRACKER_SHA`, `TRACKER_PROOF_URL`, `<PROOF>`), which real items carry;
  - a one-hour quiet period after a person's comment for comments, replies and edits;
  - read-back of every created or edited item;
  - review-thread replies through `in_reply_to`;
  - `draft` PRs when the verdict approves it.
- New PR commits are re-signed on their original parents, not rebased onto the current base tip, so the tree check
  stays exact. The bundle's base commit must be on the target base branch.
- `issueTypeId` (Bug) is sent with the two bug templates only. The Feature template sets its own type through
  GitHub's front matter, so the first feature issue should be checked by eye.
- Disclosure checks use the style checker's owner list (QubesOS, Whonix, Kicksecure). The title suffix is required
  for every issue and PR body in every repository, as AGENTS.md says.
- Not run here: a dry run against the real GitHub and the workstation's split-GPG signing. The README asks for one
  `--dry-run` on a real item after install. The tests ran on aws2 against a local copy of `resubmit_apply.py`, not
  in the lab host's lane-dir layout. The default `RESUBMIT_APPLY_DIR` (`../OPS-RESUBMIT-APPLY-REPLY`) matches that
  layout.

## Checks on the tests themselves

Four guards were mutation-checked in scratch copies (quiet period, title duplicate, template mapping, body
read-back): each mutation made its tests fail. The read-back one first survived, which showed the stub echoed
bodies verbatim. A CRLF mode and a read-back test per kind were added, and the mutation then failed 5 tests.

The style checker was not run on any text from this lane: nothing here is submitted text. The template and README
are internal docs.

## Model record

| step | model |
|---|---|
| design, code (`post_apply.py`), tests, template, README, this summary | Claude Opus 5.5 (`anthropic/claude-opus-5-5`; this lane's transcript: 77 of 77 assistant messages, no fallback) |

`post_apply.py` is internal tooling, not a patch for another project, so the Fable rule for submitted code doesn't
apply. If the orchestrator wants it anyway, a Fable review lane can take it.
