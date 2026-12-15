# Plan: QubesOS/qubes-core-qrexec#262 revision (author: Claude Opus 5.5)

## Problem

`policy.RegisterArgument` (dom0) appends `<service> +<argument> <frontend> <backend> allow` to `/etc/qubes/policy.d/60-registered-arguments.policy` without checking that the line parses. A service name containing `+`, or an empty one, writes a line the parser rejects, after which the whole policy fails to load and every qrexec call is denied until the file is fixed. Reaching it needs a policy rule that allows `policy.RegisterArgument` with any argument (not the default). The file is also created `0600` under `qrexec-daemon`'s umask, unlike every other policy file (`0664`). `[bug:mid]`, QubesOS/qubes-issues#11378.

## Options

A. Keep the PR's code (+149 -38 in the script, 143 test lines): hand-written name, UUID and reserved-name checks plus a parser check, black reformatting, `O_NOFOLLOW`, `fchmod` plus group change, `FilePolicy(policy_path=POLICYPATH)`.

B. Shrink (chosen):
   - Build the rule line before opening the file, check it with `Rule.from_line(policy, rule, ...)` (the parser's own one-line check, used with the `FilePolicy()` the script already loads), and on `PolicySyntaxError` refuse with `die()` like the script's other refusals. Nothing is created or written for a bad line.
   - `os.fchmod(file.fileno(), 0o664)` after opening, as `policy.Replace` sets `0664` (`qrexec/policy/admin.py:244`).
   - Two imports. No other line of the script changes; it keeps its own quoting and layout.
   - Tests beside the `policy_dir` fixture in `qrexec/tests/policy/admin.py`: one helper that runs the script's `main()` in-process (the script is not a module, so it is loaded with `importlib`; `POLICYPATH`, `POLICY_FILE` and the parser's policy paths point to temp dirs; umask 0077 as under `qrexec-daemon`), a test that a service name with `+` writes nothing and exits 1, and a test that a normal registration writes the expected line with mode 0664. Both fail on `main`.

C. Withdraw the PR. Arguments: case 1 needs a non-default rule, case 2 has no visible effect. Against: #11378 stays open with no fix (ben asked for a PR for every issue we open), and B is about ten lines that stop a privileged writer from breaking every qrexec call.

## Trade-offs of B

- The parser check covers everything that could break the policy, so the PR's hand-written checks would duplicate it (C3.7). They also reject values that qrexec never passes to the script (`@anyvm`, `dom0` as a name) or that are valid (a `uuid:` frontend).
- `fchmod` on every registration also resets a mode an admin may have changed by hand; the file is generated, and `policy.Replace` does the same.
- Moving the rule formatting above `open()` changes five lines that stay otherwise identical, so that a refused line never creates the file.
- Kept `FilePolicy()` (the PR's change would stop the duplicate check from seeing `/run/qubes/policy.d`).

## Verification plan

- CI image (Fedora 41): `xvfb-run ./run-tests` (the whole suite: the new tests and `qrexec/tests/policy/`), vim and fuzz tests, black and pylint (`qrexec` only; the script is outside the lint job). Three arms for both tests.
- End to end on bare-metal Qubes OS 4.3.2 under the host lock: the commit's script on `v4.3.15`, installed as the dom0 RPM (or the single file with hashes before and after, restored). With a scratch rule allowing `policy.RegisterArgument` with any argument from a throwaway backend qube: a registration with a `+` in the service name is refused and the live policy still loads; a normal registration writes the line with mode 0664; the registered call then works; a second registration of the same argument is refused as before. Scratch policy files, qubes and packages restored, `rpm -V` clean.

Maintainers' preference, evidence: reuse the existing validator instead of a second copy (#115; guide section 8); no reformatting of untouched code (guide section 8); `policy.Replace` already validates before writing and sets `0664` (`admin.py`).

## Decision after round 1 (15 Dec)

Round 1 produced no valid critique. Change while writing the code: the fchmod(0664) is dropped. It is a second change (C1.6), and 0600 breaks nothing users see in a default install (the files are read by root and the dom0 user). The commit fixes only the line check; the mode goes to a tracker note, and the PR text says the mode part of #11378 is not in this PR. Round 2 judges the plan and the code.
