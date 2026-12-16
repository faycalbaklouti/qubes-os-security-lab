# PR-6 decision: rewrite (small)

PR: https://github.com/Kicksecure/open-link-confirmation/pull/6, head `8342bc5541e3d5b89f6940d4abe7a580aac7bc37`, base `master` `064fb33cfbbfd9559f4fcdc9e07a482280eff0c3` (upstream master unchanged, `git ls-remote` 16 Dec 05:2x UTC). No comments, reviews or review threads; no maintainer asked for a change, so no reply.

Writer of this lane: Claude Opus 5.5 (`PI_MODEL=claude-opus-5-5`; Fable 5.2 constrained, the writer gate started this lane on Opus 5.5).

## Owner note (C1.2)

1. Owner: `preparation()` in `usr/libexec/open-link-confirmation/open-link-confirmation`. It reads the arguments, builds `input_object_original`, `input_object_stripped_and_trimmed`, `input_type`, and already holds an error-dialog-and-exit (the recursion guard).
2. Existing helpers: the global `title`/`msg`/`question`/`button` variables and the `generic_gui_message.py "error" ...` call pattern of the recursion guard in the same function.
3. Sibling entry points: `qubes_redirect`, `gateway` (file path) and `final` all hand the same arguments on; all run after `preparation()`, so one check there covers them.
4. Places this patch will change: `preparation()` only.

## Why not keep the current code

- The `--` added to the `qvm-open-in-dvm` call in `qubes_redirect` can't change behaviour: the new upfront check exits on any argument starting with `-` before `qubes_redirect` runs, and the string passed there is `"$*"`, which starts with the first argument. That is two places doing one job (C3.7); the shape review would delete it.
- `reject_option_like_input` is a new function with one caller and its own copies of the dialog variables (C3.2), next to `preparation()`, which already validates the same input and already shows an error dialog in the same way.
- DEEP-ATTRIB ties 14 of the 16 distinct added lines of commit `8342bc55` to Claude Opus 5.5 (session "Opus adversarial verify Kicksecure+Whonix patches", OpenCode store); the other 2 lines have no transcript. Code without a transcript is written again in this lane, so every line of the new commit is written in this session.

Behaviour kept: any argument starting with `-` is refused with a `Link Confirm Open ERROR` dialog and exit 1, before the confirmation dialog, the Qubes redirect or any browser or editor runs. The trade-off stays the same: a relative file name starting with `-` is refused, while an absolute path works.

## Tests

The repository keeps no tests in-tree. Its AGENTS.md says the tests "live in the AI-maintained dist-ai repo, not here" (`org-ai-assisted/dist-ai`, `usr/share/open-link-confirmation-tests/`), and its CI workflow runs them on each PR, but only for same-repository branches (fork-PR guard in `reusable-dist-ai-tests.yml`), so they never ran on #6. Following the repository's guide (C0.0: it wins on test layout), the branch has one fix commit and no test commit. A dist-ai test for the new refusal belongs in a dist-ai PR; that is a tracker follow-up (non-security, so no submission from this lane).

I ran the suite as AGENTS.md says (`OPEN_LINK_CONFIRMATION_BIN=... open-link-confirmation-tests`) in `debian:trixie-slim` with the packages from `.github/dm-consumer.yml` plus `safe-rm`, on base, the current PR head and the new head.

## Commits

One commit, author and committer `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`, unsigned (the judge signs), no trailers. Subject kept as the PR title, so the title doesn't change.

## Kind

`[bug:low]` kept, as on issue #5 (same tag; RESUBMIT-V3-ISSUES-other-4 kept it). Not re-judged: `xdg-open`, Python `webbrowser` and `qubes.OpenURL` already refuse a leading `-`, so it matters only for a caller that runs `x-www-browser` directly with an untrusted argument; no security claim is made.
