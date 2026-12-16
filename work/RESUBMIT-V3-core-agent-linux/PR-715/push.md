# Push instructions for the judge: QubesOS/qubes-core-agent-linux#715 (RESUBMIT-V3, 16 Dec 2026)

Security grounds, in the body's first lines: a compromised qube that the policy lets call `qubes.OpenInVM` on another qube
can run a command of its choice there, as the target's user, by sending a `*.desktop` file, also with `--view-only`. The
boundary is between the two qubes. Precondition: the target runs Xfce (the default Fedora and Debian templates); the default
policy asks before such a call to a non-disposable qube, without showing the file name; a disposable target needs no
confirmation, and the command then runs only in the new disposable. Shown on Qubes OS 4.3.2 with qubes-core-agent 4.3.48 on
Fedora 44 and Debian 13 Xfce targets; with the change the file was refused. The tag stays `[sec:mid]`.

## What is pushed

| | |
|---|---|
| Bundle | `PR-715/qubes-core-agent-linux-715.bundle`, ref `refs/heads/qubes-open-desktop-entry`, prerequisite main `573c5c05`, sha256 `294090166f456be0ac17d0ace4b8b799e37aee823ead99f75fc4301c03313494` |
| Commit (unsigned) | `032b7322beb07b84f322db663a1c2f977928f8b0` |
| Tree, as reviewed in the shape round | `ed0ed97a857e6f21a25967663a565b6c7331fb69`, the same tree as the PR head `eb8df404` |
| What differs from the PR head | the commit message only: the `Co-authored-by: sisyphus-dev-ai` trailer is gone |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Body | `PR-715/body.md`, sha256 `e241e7535ca23977cdcee8d5302bc332c286160569fc121e029fdd31d3d36b0d`; title unchanged |

## Steps

1. Re-read the PR. Expected: open, head `eb8df404`, no review or comment by a person (snapshot of 23:51 UTC, 15 Dec: only
   Codecov). If a person has written since, stop and return the item to this lane.
2. Publish `proof-for-publish/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/` over the tracker's folder of the
   same name (only README.md changed: role names instead of lab names, the model line and the disclosure) and replace
   `PROOF_URL` in `body.md` with the new README permalink. Then the body's sha256 changes; record the new one.
3. Fetch the bundle, check the tree and the identity, sign (`git commit --amend --no-edit -S` keeps the tree), and push with
   `--force-with-lease=qubes-open-desktop-entry:eb8df40478e1cab2900d419b6b7c37721b790e3f`.
4. Replace the body with `body.md`. No comment on the PR: nobody asked anything.

## Records

- Decision: `PR-715/DECISION.md`; facts: `PR-715/FACTS.md`.
- Shape round: `COUNCIL/RV3CAL-715/round-1/` (GPT 6.3 Astra, ship; TREE.txt, RESPONSES.md). The earlier shape round
  RCALW2B-715 round 1 on the same tree also said ship.
- Prose: `body-r1.md` (prose_writer, Claude Opus 5.5, plus the disclosure and two lead fixes for the grounds check), council
  `RV3CAL-715-PROSE` round 1 (cut by GPT 6.3 Astra, 15 cuts; reader GPT 6.3 Astra restated the lead: clean), then `body.md`
  = the cut text with the "I showed this" clause restored (security grounds), the two sentences the reader skipped deleted,
  and the launcher reason folded into the GNOME/KDE sentence.
- Checks: `./run-tests` 35 OK and CI's shellcheck line on main and on the commit (`ci/logs/`); `style-check --kind pr-body`
  0 failures (`PR-715/style-check-body.txt`); the proof README 0 failures.
