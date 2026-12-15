# Push instructions for the judge: QubesOS/qubes-core-agent-linux#715 (code kept, message changed)

Security grounds, as the PR's first paragraph already states them (judge edit of 14 Dec, 21:05 UTC): a compromised
qube that the policy lets call `qubes.OpenInVM` on another qube can run a command in that qube by sending a file named
`*.desktop`, also with `--view-only`. The boundary is between the two qubes: the target is asked to show a file and
runs the sender's command as its user instead. Precondition: the target runs an Xfce session (the default Fedora and
Debian Xfce templates); the default policy asks the user before a call to a non-disposable qube, and the prompt
doesn't show the file name; a disposable target is allowed without asking, and the command then runs only inside the
new disposable. Shown on Qubes OS 4.3.2 with qubes-core-agent 4.3.48: the `Exec=` line ran in Fedora 44 and Debian 13
Xfce targets; with the change the file was refused. The tag stays `[sec:mid]`.

## What is pushed

| | |
|---|---|
| Bundle | `PR-715/qubes-core-agent-linux-715-keep.bundle`, ref `refs/heads/qubes-open-desktop-entry`, sha256 `294090166f456be0ac17d0ace4b8b799e37aee823ead99f75fc4301c03313494` |
| Commit (unsigned) | `032b7322beb07b84f322db663a1c2f977928f8b0` |
| Tree, as reviewed in the shape round | `ed0ed97a857e6f21a25967663a565b6c7331fb69`, the same tree as the PR head `eb8df404` |
| Parent | `573c5c057134b6966c2d507e671d7f55dfbd5e1b` (`main`) |
| Author and committer | faycalbaklouti <133955468+faycalbaklouti@users.noreply.github.com> |
| Diff against `main` | 1 file, 8 insertions, as on the PR head |
| What differs from the PR head | the commit message only: the `Co-authored-by: sisyphus-dev-ai` trailer is gone (the user, 14 Dec) |
| Code written by | Claude Opus 5.5 (12 Dec); kept by Claude Fable 5.2 as code author (14 Dec) |

## Steps

1. Re-read the PR. Expected: open, head still `eb8df404`, no review and no comment by a person (the hourly snapshot
   of 21:26 UTC on 14 Dec had only the Codecov bot's comment). If a person has written since, stop: what they ask for
   comes first, and it goes back to this lane.
2. In a clone of the fork: `git fetch <bundle> qubes-open-desktop-entry` and check out `FETCH_HEAD`. Compare
   `git rev-parse 'HEAD^{tree}'` with the tree above and `git log -1 --format='%an <%ae> | %cn <%ce>'` with the
   identity above.
3. Sign with C639016166787AC6 (`git commit --amend --no-edit -S`). The tree must not change. `git log -1 --format=%B`
   must equal `PR-715/commit-msg.txt`, with no `Co-authored-by` line.
4. `git push --force-with-lease=qubes-open-desktop-entry:eb8df40478e1cab2900d419b6b7c37721b790e3f <fork>
   HEAD:qubes-open-desktop-entry`. One commit, no review on the PR, so a force-push. Don't add a second commit.
5. Have the prose step write the body again from `PR-715/FACTS.md` (it keeps the content of the grounds paragraph),
   run D6 and `style-check --kind pr-body` on it, and edit the body once. The title stays
   `qubes-open: refuse to open desktop entries [sec:mid]`.
6. No comment on the PR: nobody asked anything.
7. After the push, check `policy/qubesos/code-signing` and the GitLab pipeline on the new head.

## If something has changed

- `main` has moved and the PR still merges: push as above, without a rebase. If the commit no longer applies, return
  the item to this lane.
- A review or a comment by a person has arrived: don't push; queue their request for this lane.

## Records

- Decision: `PR-715/DECISION.md`. Facts for the text: `PR-715/FACTS.md`.
- Shape review: council `RCALW2B-715`, round 1 (`--kind shape`, tree `ed0ed97a`): clean. GPT 6.3 Astra, Gemini 4 Neon
  and Gemini 4 Carbon said ship; the Claude Fable 5.2 critic gave no review and is not counted. Answers in
  `COUNCIL/RCALW2B-715/round-1/RESPONSES.md`, tree in `TREE.txt` there.
- Checker output: `style-check --kind commit-msg` no failure, 2 warnings (prefix `qubes-open:` used by marmarek on this
  file; S11 on `--`, which is the option `--view-only`); `--kind shape` no failure, no warning.
- Tests: `./run-tests` and CI's shellcheck line pass on `main` and on the commit (`ci-logs/pr715-032b7322.txt`).
- Proof (published, covers this tree):
  https://github.com/faycalbaklouti/qubes-os-security-lab/blob/cd09e801f9a4bca6ba639a3c441d1afec12084c0/proofs/QubesOS__qubes-core-agent-linux__qubes-open-desktop-entry/README.md
