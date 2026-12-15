# Plan: QubesOS/qubes-core-admin#997 (revision of our open PR)

Base: main 54618967 (the PR sits on afb19463 and still merges cleanly; no commit on main has touched the file since
4b5ce64f). Current PR head 6a5c0d0a: `qubes-rpc-policy/90-default.policy` +7 (a 4-line comment, two `deny` lines,
a blank line). No maintainer has commented on the PR (only codecov), so no review wait applies.

## Problem

QubesOS/qubes-core-agent-linux#703 adds a `qubes.ConnectUDP` service next to `qubes.ConnectTCP`. It is our PR for the
user request QubesOS/qubes-issues#11335, and valpackett and marmarek are reviewing it. The default policy denies
`qubes.ConnectTCP` between qubes with an explicit line, so a wildcard `allow` rule in a later policy file cannot
open `qubes.ConnectTCP`. `qubes.ConnectUDP` has no such line. On stock 4.3.53 with the #703 packages, a late
`qubes.ConnectUDP * @anyvm @anyvm allow` in a `95-*.policy` file let the call through.

## Owner of the state

`qubes-rpc-policy/90-default.policy` already sets the default for `qubes.ConnectTCP`
(https://github.com/QubesOS/qubes-core-admin/blob/54618967/qubes-rpc-policy/90-default.policy#L17-L22): a 3-line
warning, an example with `@default ... allow target=`, one `@anyvm @anyvm deny` line. The file's short form for a
related service is the one-line comment marmarek wrote in 9cc6050e for `qubes.VMRootShell` and `qubes.VMExecGUI`:
"WARNING: X has similar risks as Y". Sibling check: dom0 ships the `qubes.ConnectTCP` service
(`Makefile:173`), and the file still has no `@anyvm dom0 deny` line for it, nor for `qubes.VMShell`,
`qubes.VMRootShell`, `qubes.VMExec` or `qubes.VMExecGUI`.

## Options

A. Keep the current 7 lines: a new 3-line warning text, an example, `@anyvm @anyvm deny` and a second line
   `@anyvm dom0 deny`.

B. Mirror the file, directly below the `qubes.ConnectTCP` rule, columns aligned with spaces like that rule:

       # WARNING: qubes.ConnectUDP has similar risks as qubes.ConnectTCP
       # Example of policy: qubes.ConnectUDP +53 myudp-client @default allow target=myudp-server
       qubes.ConnectUDP        *           @anyvm          @anyvm      deny

   4 lines with the blank line. `Makefile` and `rpm_spec/core-dom0.spec.in` stay untouched: only
   `90-default.policy` is installed, and `qubes.ConnectUDP` is not a dom0 service.

C. Close this PR and add the policy line only once #703 is merged.

D. Only the `deny` line, placed under the `qubes.ConnectTCP` rule without a comment.

## Trade-offs

- A's `dom0` line goes beyond "like qubes.ConnectTCP". `@anyvm` never matches dom0 (qrexec `AnyVM.match()` returns
  `not is_dom0(other)`), and a call to dom0 that matches no rule is refused. An explicit deny differs from that
  only when a later rule names dom0, which an administrator writes on purpose. `qubes.ConnectTCP` has no such line
  although dom0 ships that service. A's warning is new wording where the file has a one-line form.
- B is the smallest diff that reads like its neighbours. Its limit: the rule covers calls between qubes and leaves
  the policy for dom0 as it is.
- C avoids a rule for a service that is not merged yet. But #703's description points to this PR for the default
  deny, the reviews of #703 (marmarek 5 Dec, valpackett 8 Dec) left the service name and its `+PORT` argument
  unchanged, and closing and reopening adds noise. Exit: if #703 is closed, or renames the service or its argument,
  this PR is closed or changed with it; the judge checks #703 before pushing.
- D is one line shorter, but the warning above it names only TCP ports and gives no UDP example; the file gives
  each related service its own block.

## Which option the maintainers would prefer

B. marmarek wrote the one-line "similar risks" form himself
(https://github.com/QubesOS/qubes-core-admin/commit/9cc6050e7caaab96079ec9e1fa3b78c2650f3a14) and his last change to
the file is a 2-line comment and one rule
(https://github.com/QubesOS/qubes-core-admin/commit/4b5ce64fde8cfbe04088ddbc539fd775af76df8b). The example must
parse: 306af915 had to fix two broken examples in this file. qubes-code-quality C2.1 (copy the nearest idiom) and
C3.3 (no behaviour change beyond the bug) point the same way. Companion PRs are normal here (38% of merged human PRs
link one, repository guide section 6), so the PR stays open with a `For:` link to #703; `Requires:` is not used
because nothing has to merge first.

## Commit

One commit on current main (a9419362 since round 2) that replaces 6a5c0d0a (force-push of a single-commit PR). Author faycalbaklouti
<133955468+faycalbaklouti@users.noreply.github.com>, unsigned in the lane; the judge signs the same tree. Subject
unchanged ("Deny qubes.ConnectUDP by default like qubes.ConnectTCP", 54 characters). Body: what the service allows
and why the deny has to be explicit (rule order), 2-3 lines. A `For:` line with the URL of #703 (round 2, Opus),
then last `QubesOS/qubes-issues#11335` (related, not `Fixes`: the policy alone does not implement the request).
No `Refs:`, no `Co-authored-by` trailer.

## Verification of the B tree (nothing from the old run is carried over)

1. Policy evaluation, three arms (main, B, B reverted) with qrexec's own parser: a late wildcard `allow` is
   reached on main and not on B; an earlier `+53` allow still wins; `qubes.ConnectTCP` decisions unchanged; a call
   to dom0 gives the same result in all arms.
2. `qubes-core-dom0` rebuilt as an RPM with the B commit (the file is identical on main, release4.3 and v4.3.53;
   recorded in backport-equivalence.txt), installed on bare-metal Qubes OS 4.3.2 under the host lock, with the #703
   packages in a template clone: no rule (refused), late wildcard (allowed on stock, refused with B, allowed again
   after the revert), the example's `@default ... allow target=` form with `qvm-connect-udp 1053::53` (works),
   a port outside the rule (refused), `qvm-connect-tcp` (works). Stock package restored, `rpm -V` as before.
3. `git rev-parse HEAD^{tree}` of the tested commit recorded for the shape round and the judge.

Must keep working: `qubes.ConnectTCP` policy and `qvm-connect-tcp`; an administrator's earlier
`qubes.ConnectUDP` allow rule; every other line of the file (the diff adds lines only).

## For the prose step (not written by this lane)

The description is rewritten from FACTS.md after the shape round: lead with the late-wildcard case, one example,
the new run's folds, `For: QubesOS/qubes-core-agent-linux#703`, `QubesOS/qubes-issues#11335`, one clause that the
commit cherry-picks to 4.3 if #703 goes there. It must not claim a dom0 deny.

## Decision

B, chosen by all three critics of round 1 (GPT 6.3 Astra, Gemini 4 Neon, Opus 5.5). Their points are answered in
/srv/lanes/council/RESUBMIT-w2a-PR997/round-1/RESPONSES.md; this file is the plan after those answers.
