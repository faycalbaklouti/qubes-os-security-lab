# Plan: QubesOS/qubes-core-qrexec#262, rewrite (author: Claude Opus 5.5)

## Problem

`policy.RegisterArgument` (dom0) appends `<service> +<argument> <frontend> <backend> allow` to `/etc/qubes/policy.d/60-registered-arguments.policy` without checking that the line parses. A service name with `+` (shown live on 12 Dec: `test.L3Reg+X`) gives a line the parser rejects, and from then on every policy load raises `PolicySyntaxError`, so qrexec denies every call until someone fixes the file. A qube can reach this only through a rule that lets it call `policy.RegisterArgument` with any argument; the documented rule names one (`+u2f.Authenticate`), and under it the payload can't break the line (the parser accepts every byte the script allows). `[bug:mid]`, QubesOS/qubes-issues#11378 (ours).

## Why a rewrite

The posted commit b63afa9a was written by Gemini 4 Carbon (attribution record), so it is written again. It also duplicates the parser (a qube-name regex, a UUID regex, a reserved-name list and a length limit next to a `Rule.from_line()` call; guide section 8, #115), reformats the untouched script, and changes the file mode and owner, a second change.

## Owner note (C1.2)

1. Owner: `main()` of `qubes-rpc-dom0/policy.RegisterArgument`, the only writer of that file, which already loads `FilePolicy()` for its duplicate check.
2. Existing helper: `Rule.from_line()` (`qrexec/policy/parser.py:1488`), the parser's own check of one line; `policy.Replace` checks whole files the same way before writing (`PolicyAdmin`).
3. Sibling: the duplicate check in the same `with _lock()` block refuses with `die()`.
4. Places this patch will change: in `main()`, the rule line is formatted before the file is opened and checked with `Rule.from_line()`; on `PolicySyntaxError` the script refuses with `die()` and creates nothing. Two imports.

## Options

A. Keep the posted design. Rejected (above).
B. Chosen: the parser check, as in the owner note. About ten changed lines.
C. Also give the file mode 0664 (`fchmod`). Rejected here: a separate change, and with `0600 user:user` nothing users see breaks (root and the dom0 user, the only readers, can read it; dom0 services run as `user`). The body says the mode part of #11378 is left out and why; `Fixes` stays, and a maintainer can keep the issue open.
D. Withdraw. Rejected: the issue stays open without a fix (ben: a PR for every issue we open, qubes-devel msg06014), and B is small.

## Tests (qrexec/tests/policy/admin.py, next to the `policy_dir` fixture)

One helper loads the script with `importlib` (it is not a module) and runs `main()` with the policy paths in temporary directories, the qrexec environment variables and stdin. Two tests: a service name with `+` exits and writes nothing (fails on main), and a normal registration writes the expected line (passes on main). Commits: (1) the fix, (2) the tests. The script is outside the lint job (`DIR: qrexec`); the tests are inside it.

## End-to-end proof

perf2bm (bare metal, KSM off), dom0 changes under `/root/e2e/LOCK`. The fix on v4.3.15 built as the dom0 RPM. A broken line in the real policy directory would deny every call on the shared host, so the stock and patched scripts run through real qrexec calls from a throwaway qube via two scratch dom0 services that point `qrexec.POLICYPATH` at a scratch directory and execute the unmodified script (the 12 Dec method). Arms: stock (bad line written, the policy then fails to load), patched (refused, nothing written), stock again. Must keep working, with the patched RPM installed: a normal registration through the real service writes the line, the registered call runs, a second registration of the same argument is refused; then stock reinstalled, `rpm -V` clean, scratch files removed.

## Text

From FACTS.md: what breaks (one bad registration denies every qrexec call), who can trigger it (only with a rule allowing any argument), the change in one sentence, the mode part left out. Maintainers' preference: reuse the parser instead of a second validator (#115), don't reformat untouched code (guide section 8).

## Decision after round 1 (16 Dec)

Option B (the critic's choice too). Changes from round 1: `Fixes` stays and the contradictory "a maintainer can keep it open" goes (the mode half has no visible effect: the 12 Dec run showed the stock file `0600 user:user`, readable by its owner, the dom0 user, and by root); the test helper redirects both policy paths and the log setup and skips without the script; the empty service name is a second invalid case; the live wrapper redirects both policy paths and checks that an existing file stays intact. Round 2 (patch) then corrected the commit message's claim about which calls are refused and tightened the test (exit code and parser reason per case). Answers: COUNCIL/RESUBMIT-V3-core-qrexec-2-PR-262/round-1 and round-2 RESPONSES.md.
