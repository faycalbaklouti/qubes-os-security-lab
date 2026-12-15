# Shape round, QubesOS/qubes-core-admin#997: the tree that would ship

- Commit: e3e4525e63e356080076935cefb91430841bc36e, one commit on main a9419362d5b9acfb72f855c8037f8d7323180505.
- Tree (`git rev-parse HEAD^{tree}`): 0a3e698ab6af4112d8b9b214e3daf44ae83248a9.
- Checkout on this host, read-only for reviewers: `/srv/lanes/RESUBMIT-CODE-core-admin-w2a/src/wt/pr997` (branch
  `w2a-997`). `git -C <that path> diff origin/main HEAD` is the whole change.
- `git diff --shortstat origin/main HEAD`: 1 file changed, 4 insertions(+). The PR head it replaces (6a5c0d0a)
  has 7 insertions.
- Written by: Claude Fable 5.2 (anthropic/claude-fable-5-2).
- Symptom the change answers: with the `qubes.ConnectUDP` service of QubesOS/qubes-core-agent-linux#703
  installed, a wildcard `allow` rule in a policy file numbered above 90 lets one qube reach another qube's UDP
  ports, while the same wildcard does not open `qubes.ConnectTCP`, because `90-default.policy` denies that
  service explicitly.
- `style-check --kind shape --git <checkout> --base origin/main`: 0 failures, 0 warnings (0 changed non-test code
  lines, no test lines; the file is a policy file).
- Patch rounds: round 2 had one blocking point (no packaged live run), round 3 is clean with the live run in its
  inputs. The answers are in the RESPONSES.md of each round.
