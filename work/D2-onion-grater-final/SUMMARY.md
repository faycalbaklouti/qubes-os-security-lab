# Lane D2: final HS_DESC commit for Whonix/onion-grater#16

The reviewed `HS_DESC` fix is now one new commit, `2d7decca156d`, on top of PR #16 head `9a658c5451b4` (not pushed, not signed). Every planned test passed, including the live Tor checks S1 to S4. Nothing was posted to GitHub.

PR state checked on 12 Dec 2026 shortly before 08:23 UTC (API, read-only): open, head `9a658c5451b427b0a36df3d32ab00c1e8737c950`, 1 commit, base master `347c8f0a`, mergeable `clean`. There are no issue comments, review comments or reviews.

## What is in the commit

The code is exactly `D-review-fable/corrected-hsdesc-fix.diff` (+54 lines in `usr/lib/onion-grater`; the result matches `D-review-fable/og-corrected/usr/lib/onion-grater` byte for byte). It uses black-style formatting like the surrounding code.

- Author and committer: `faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com>`. The commit is unsigned, so the orchestrator must sign it before pushing (for example `git commit --amend -S --no-edit`, which changes the SHA).
- The message (`commit-msg.txt`) has no AI trailer and no `Co-authored-by`. This repo has no AI-disclosure rule (`CONTRIBUTING.md` only links Whonix's policies), and our first commit on this PR has neither, so this commit follows it. The PR body keeps `Written with AI assistance.`
- The message states the remaining limits: after an accepted `HSFETCH` of X, a client still sees lookup events for X caused by others (last 1000 lookups), and a rejected upload looks like a failed lookup.

## Tests (all on the committed tree `og/` at `2d7decca`)

| Check | Result | Log |
|---|---|---|
| Lane harness `D-onion-grater-hsdesc/tests/test_hsdesc_isolation.py` (real onion-grater, mock Tor) | 28/28 | `logs/lane-harness.log` |
| Review probes `D-review-fable/probes/review_probes.py` | 22/26; the 4 failures are the known limits P3, P8, P9x, P13 | `logs/probes.log`, `logs/probes.json` |
| Live Tor `live_tor_test.py` (tor <version>, public network, container, two source addresses) | S1 to S4 all PASS, S5 info as before, 0 onion-grater tracebacks | `logs/live-final.log`, `.json`, `.timeline.txt` (key redacted) |
| `onion-grater-tests` (dist-ai `09c734bc`, still the latest `origin` commit) | 96/96, W^X lint OK | `logs/dist-ai-tests.log` |
| `onion-grater-tests-e2e` | 15/15 | `logs/dist-ai-e2e.log` |

Evidence tiers: the lane harness and probes are harness tests (real code, mock Tor). The live checks are a container run against real Tor, not a Whonix gateway, with no real apps. Each ran once. `onion-grater-tests` and e2e only show profile matching didn't regress; they don't exercise event filtering.

Test setup: image `localhost/whonix-frontier-test:trixie` with `--cap-add NET_ADMIN`, lane D and the review dir mounted read-only (`run-tests.sh`). The first e2e try refused to run because the image ships `/etc/onion-grater.d/local.yml`, and one failed without NET_ADMIN. `run-e2e.sh` removes that file inside the throwaway container and adds a pass-through `sudo` shim, as the reviewer did.

## Outputs

- `0001-Only-pass-on-HS_DESC-events-about-the-client-s-own-o.patch` (`git format-patch -1`)
- `og/` clone of `faycalbaklouti/onion-grater` branch `fix/regex-anchor-isolation-and-merger`, commit on top. Remote `upstream` = Whonix/onion-grater.
- `commit-msg.txt`, `pr-body.md` (replaces the current PR body), `results.json`, `logs/`, `run-tests.sh`, `run-e2e.sh`

## To publish (after the second-model review)

In `og/`: sign the commit, then `git push origin fix/regex-anchor-isolation-and-merger` (fast-forward, no force push needed), and PATCH the PR body with `pr-body.md`.
