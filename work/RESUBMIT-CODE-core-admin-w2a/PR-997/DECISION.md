# Decision: QubesOS/qubes-core-admin#997, rewrite (7 lines become 4)

Decided on 14 Dec 2026 by Claude Fable 5.2, as the code author under the rules adopted that day.

## The PR

"Deny qubes.ConnectUDP by default like qubes.ConnectTCP [feat:mid]", head 6a5c0d0a, one commit, 7 added lines
in `qubes-rpc-policy/90-default.policy`. It is open since 4 Dec. Nobody but the coverage bot has commented on it
(re-read on 14 Dec at 19:46 UTC, PR-997/gh-recheck-1945/). It is the dom0 half of
QubesOS/qubes-core-agent-linux#703, our PR for the user request QubesOS/qubes-issues#11335. marmarek and
valpackett have reviewed #703. It is open, with head 47c7d183 (read on 14 Dec at 18:10 UTC).

## Decision

Rewrite, smaller. One commit replaces the PR's commit: e3e4525e63e356080076935cefb91430841bc36e on main a9419362,
tree 0a3e698ab6af4112d8b9b214e3daf44ae83248a9. `git diff --shortstat` against the base: 7 insertions before,
4 insertions after.

```
# WARNING: qubes.ConnectUDP has similar risks as qubes.ConnectTCP
# Example of policy: qubes.ConnectUDP +53 myudp-client @default allow target=myudp-server
qubes.ConnectUDP        *           @anyvm          @anyvm      deny
```

## Owner of the state

`qubes-rpc-policy/90-default.policy` sets the default for each service. The block for `qubes.ConnectTCP`
(lines 17 to 22) is the existing form: a warning, an example with `@default ... allow target=`, one
`@anyvm @anyvm deny` line. The new block sits directly below it and copies its layout.

## Why the code on the PR head does not stay

- It has a second line, `@anyvm dom0 deny`. That goes beyond "like qubes.ConnectTCP": the file has no such line
  for `qubes.ConnectTCP`, although dom0 ships that service, nor for the shell and exec services. `@anyvm` never
  matches dom0, and a call to dom0 that matches no rule is refused anyway.
- Its warning is three lines of new wording. The file has a one-line form for a related service, which marmarek
  wrote in 9cc6050e: "WARNING: X has similar risks as Y".
- Its commit message carries a `Co-authored-by` trailer for a tool and a `Refs:` line.

## Why not withdraw

Closing was option C of the plan. #703's description points to this PR for the default deny, maintainers are
reviewing #703, and a companion PR is a normal form in this repository (38% of merged human PRs link one). If
#703 is closed, or renames the service or its argument, this PR is closed or changed with it. The judge checks
#703 before pushing (push.md).

## What it was tested with

- qrexec's own policy parser, three arms (main, the commit, the commit reverted): PR-997/logs/policy-eval-three-arms.txt.
- A live run on bare-metal Qubes OS 4.3.2 with the dom0 package rebuilt as an RPM and the #703 guest packages,
  three arms (signed package, rebuilt package, signed package again): PR-997/logs/live/. A late wildcard allow
  is answered before, refused with the commit and answered again after the revert. The example's rule works in
  all arms, and so does `qvm-connect-tcp`.
- The repository has no unit test for the default policy lines, and marmarek's own policy-line commits add
  none, so the commit adds none.

## Council

Record: `/srv/lanes/council/RESUBMIT-w2a-PR997/` on aws2, copy in `COUNCIL/RESUBMIT-w2a-PR997/` on the lab host.
Author: Claude Fable 5.2. Critics in every round: GPT 6.3 Astra, Gemini 4 Neon, Claude Opus 5.5.

| Round | Kind | Result |
|---|---|---|
| 1 | plan | blocking, 11 points; all three chose option B (mirror the TCP block) |
| 2 | patch | blocking, 1 point: no packaged run on a live system |
| 3 | patch, with the live run | clean |
| 4 | shape, on tree 0a3e698a | clean, three times `ship` |

Every point is answered in the RESPONSES.md of its round.

## Mechanical checks

`style-check --kind commit-msg`: 0 failures, 0 warnings. `style-check --kind shape --base origin/main`: 0
failures, 0 warnings (PR-997/round4/style-check-shape.txt). On the proof README, `--kind issue` gives 0 failures
and 3 warnings, all `W11` on the lines of its file list, where the file names are the content.

## A note on the stop for non-security submissions

The user stopped new non-security submissions on 14 Dec. This is a revision of an open PR that makes it
smaller. No maintainer asked for it. The queue item says so and leaves the push to the judge.
