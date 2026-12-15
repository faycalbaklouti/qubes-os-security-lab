# QubesOS/qubes-core-qrexec#262: decision

Decision: **rewrite** (shrink) to one commit: check the generated line with the policy parser before writing it. Decided on 15 Dec 2026 by the lane RESUBMIT-CODE-core-qrexec-w2, running on Claude Opus 5.5 (the writer the 15 Dec rule names while Fable 5.2 access is constrained). Withdrawing was the alternative put to the council.

## State of the PR when read (GitHub snapshot of 15 Dec 13:08Z; no change since 12 Dec)

- Open, not a draft. Title `policy.RegisterArgument: validate tokens and set mode 0664 [bug:mid]`, branch `fix/register-argument-validate-and-mode`. One commit, `b63afa9a2d76de296d94ea4f9cca67c1c0a33b1f`, on `main` `af105736`. No review, no comment by a person; only Codecov.
- It closes QubesOS/qubes-issues#11378 (ours; labelled `C: core`, `P: default`, `needs diagnosis`, `pr submitted`, `affects-4.3`), which names two problems: a bad service name breaks the whole policy, and the file is created `0600`.

## The bug, as far as it reaches users

`policy.RegisterArgument` appends `<service> +<argument> <frontend> <backend> allow` to `/etc/qubes/policy.d/60-registered-arguments.policy` without checking that the line parses. A service name with `+` (allowed in a service argument since `662cbf0`) or an empty one gives a line the parser rejects. From then on every policy load raises `PolicySyntaxError`, which `qrexec-policy-exec` answers with `result=deny` (`qrexec/tools/qrexec_policy_exec.py:397-399`), so qrexec refuses every call until someone fixes the file. Reaching it needs a policy rule that lets a qube call `policy.RegisterArgument` with any argument; the shipped and documented rules name one service (`+u2f.Authenticate`).

## Owner note (C1.2, CG1)

1. Owner: `main()` of `qubes-rpc-dom0/policy.RegisterArgument`, the only writer of that file; it already loads the policy (`FilePolicy()`) for its duplicate check.
2. Existing helper: `Rule.from_line()`, the parser's own check of one line (`qrexec/policy/parser.py:1488`), which applies `validate_service_and_argument()` and the source and target rules. `policy.Replace` validates a whole file the same way before writing (`PolicyAdmin._validate()`).
3. Places changed: in `main()`, the line is built before the file is opened and checked with `Rule.from_line()`; on `PolicySyntaxError` the script refuses with its own `die()`, before anything is created; two imports; two tests at the end of `qrexec/tests/policy/admin.py` (the module with the `policy_dir` fixture).

## What the posted code did, and why each part goes

- A qube-name regex, a UUID regex, a reserved-name list, `is_valid_qube_name()`, a length limit and a separate service check, next to a `Rule.from_line()` call: a second copy of what the parser knows (C3.7, guide section 8). Only the parser check stays.
- `O_NOFOLLOW`, `fchmod(0664)`, a group change with errors swallowed: the mode is the second problem of #11378. It is a separate change (C1.6), and `0600 user:user` breaks nothing users see in a default install, where the readers are root and the dom0 user. Dropped from this PR; the facts and a tracker note keep it.
- `FilePolicy()` to `FilePolicy(policy_path=POLICYPATH)`: would stop the duplicate check from seeing `/run/qubes/policy.d`. Kept as `FilePolicy()`.
- `os.environ[...]` to `.get(..., "")` and black reformatting of the script: the script is outside the lint job (`DIR: qrexec`), and the guide says not to reformat untouched code. Dropped.
- Tests: 143 lines with nine bad cases, most not reachable through qrexec. Replaced by two tests (52 lines with the helper): a service name with `+` writes nothing and exits; a normal registration writes the expected line.

## The revision

`91bdf534` (tree `2631d00e`), one commit, author faycalbaklouti, no trailer, `Fixes QubesOS/qubes-issues#11378` last. Diff against `main`: before `2 files changed, 292 insertions(+), 38 deletions(-)`; after `2 files changed, 64 insertions(+), 6 deletions(-)` (18 changed lines in the script, 52 in tests).

`Fixes` stays: the mode part is not a fix users need, so the PR text says plainly that it is left out and why, and a maintainer can keep #11378 open if they disagree.

## Tests (CI image, Fedora 41)

- Both tests on `main` plus the tests: the normal one passes, the `+` one fails (`logs/262-arm1.log`); with the fix both pass (`logs/262-rev.log`); with the fix reverted the `+` one fails (`logs/262-arm3.log`).
- Full suite: 405 passed, 1 deselected (`logs/262-rev-suite.log`, the pre-existing race named in PR-256/DECISION.md); black, vim and fuzz tests pass; pylint as on `main` (`logs/262-checks.log`).
