# QubesOS/qubes-core-qrexec#262: policy.RegisterArgument checks the rule before writing it

With this pull request, the dom0 service that registers qrexec arguments checks each new rule with the policy parser before it writes the rule. It refuses the registration if the rule doesn't parse. Before, a service name containing `+`, or an empty one, was written to `/etc/qubes/policy.d` as is, and then the policy no longer loaded. Two commits on `main` `af105736`:

1. `Check the rule in policy.RegisterArgument before writing it`, the fix (tree `519fb70a`).
2. `tests: check service names in policy.RegisterArgument`, three tests next to the policy admin tests (tree `bd0f8992`).

Signing changes the commit hashes but not the trees, so the results below name trees.

## What a bad line does

The policy service re-reads the policy after a file in it changes. If a file doesn't parse, it logs "error loading policy" and answers `result=deny` ([`qrexec_policy_exec.py` lines 397-399](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/tools/qrexec_policy_exec.py#L397-L399)). The cache stays marked as changed, so each later request parses the files again and fails the same way ([`utils.py` lines 100-104](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qrexec/policy/utils.py#L100-L104)). So every call that needs the policy is denied until someone fixes the file. This is read from the source. The run below didn't put a bad line into the policy of the test machine, which other tests were using.

## Who can cause it

A qube can write such a line only when a policy lets it call `policy.RegisterArgument` for any service name. The script's own description shows the rule with one service named (`policy.RegisterArgument +example.Perform backendvm @anyvm allow,target=dom0`, [line 43](https://github.com/QubesOS/qubes-core-qrexec/blob/af105736920a03d5ad1baa4c0406c67578404d20/qubes-rpc-dom0/policy.RegisterArgument#L43)). The U2F proxy documents its rule for `policy.RegisterArgument+u2f.Authenticate` ([README](https://github.com/QubesOS/qubes-app-u2f/blob/663a81a88ee90fefc20101c001b98db609d5d06f/README.markdown#L42-L50)). With the service name fixed like that, every argument the script accepts gives a line that parses. The script allows only letters, digits and `-._+` in it, and the parser accepts all of them ([check](logs/unit/argument-chars.log), [script](kit/argument-chars.py)).

## End-to-end result (16 December)

Bare-metal Qubes OS 4.3.2, Xen 4.19.6, dom0 kernel 6.18.64-1, official dom0 packages `qubes-core-qrexec` 4.3.15-1.fc41. Two throwaway qubes took part, both from `fedora-44-xfce`. `qube-backend` registers an argument for `qube-frontend`. The full log is [run.log](logs/live/run.log), and the script is [kit/e2e-262.sh](kit/e2e-262.sh).

### Part 1: three versions of the script

Each version ran through real qrexec calls from `qube-backend`, through a test service in dom0 that points both policy directories at a scratch directory and then runs the unchanged script. The three versions:

| Version | Source | SHA-256 in the log |
|---|---|---|
| official | the official `qubes-core-qrexec-dom0` 4.3.15-1.fc41 package | `e56e3267` |
| `main` | the file at `af105736` | `519600ee` |
| with the change | the file in the fix commit | `769868ba` |

The official file differs from `v4.3.15` in git only in its first line, which the package build rewrites to `#!/usr/bin/python3`.

| Service name in the call | official | `main` | with the change |
|---|---|---|---|
| `test.Reg` (valid) | exit 0, rule written, policy loads | exit 0, rule written, policy loads | exit 0, rule written, policy loads |
| `test.Reg+X` | exit 0, rule written, "contains invalid characters: ('+',)" | exit 0, rule written, "contains invalid characters: ('+',)" | exit 1, nothing written, policy loads |
| empty | exit 0, rule written, "wrong number of fields" | exit 0, rule written, "wrong number of fields" | exit 1, nothing written, policy loads |
| `test.Reg+X`, with a valid file already there | exit 0, line appended, the parser fails at line 2 | exit 0, line appended, the parser fails at line 2 | exit 1, file unchanged, policy loads |

The fixed script logs the parser's reason, for example `test.Reg+X: qube-frontend → qube-backend ARG1 argument failed: …60-registered-arguments.policy:None: service 'test.Reg+X' contains invalid characters: ('+',)`. The line number is `None` because the rule isn't in the file yet.

### Part 2: the dom0 package with the change, a real registration

The dom0 packages were built from `v4.3.15` with `policy.RegisterArgument` taken from the fix commit ([patch on 4.3.15](build/backport-4.3.15.patch)). So that file also carries the newer argument limits of `main`, which 4.3.15 doesn't have yet. The installed file differs from the fix commit only in its first line, as above. The packages were installed with `--noscripts`, so the policy service wasn't restarted.

| Step | Result |
|---|---|
| `qube-backend` calls `policy.RegisterArgument+test.Reg` for `qube-frontend` with argument `ARG1` | exit 0; the rule `test.Reg +ARG1 qube-frontend qube-backend allow` is in `/etc/qubes/policy.d`, mode `-rw------- user:user`; the policy loads |
| `qube-frontend` calls `test.Reg+ARG1` on `qube-backend` | the service ran in `qube-backend`, exit 0 |
| The same registration again | exit 1, "argument already registered" |
| Official packages back | 4.3.15-1.fc41, `rpm -V` clean |

Afterwards both qubes, the test policy files and the test services were removed.

The last lines of `policy-register.log` in the log include two from 12 December, written by an earlier test run on the same machine, with their names changed the same way.

## Checks of the two commits (16 December)

All checks ran in a Fedora 41 container with the CI's package list and `qubes-core-vchan-socket` at `e1da6dac`. Lint ran the way the shared `.lint` job runs it. Each log's first line names the tree it ran on.

| Tree | Check | Result |
|---|---|---|
| `main` | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/main-suite.log)) |
| fix only | `xvfb-run ./run-tests` | 404 passed ([log](logs/unit/fix-commit-suite.log)) |
| fix and tests | `xvfb-run ./run-tests` | 407 passed ([log](logs/unit/tests-commit-suite.log)) |
| fix and tests | `env TERM=dumb ./run-vim-tests` | passed ([log](logs/unit/tests-commit-vim.log)) |
| `main` plus the tests commit | the three new tests | the valid registration passes, both invalid names fail ([log](logs/unit/main-plus-tests.log)) |
| both commits | `black -l80 --check`, `pylint qrexec` | 43 files unchanged, 10.00/10 ([fix](logs/lint/fix-commit.log), [tests](logs/lint/tests-commit.log)) |

Reverting the fix from the final tree gives the same tree as `main` plus the tests commit, so that run is also the third arm.

An earlier version of this pull request was tested on 12 December ([record](https://github.com/faycalbaklouti/qubes-os-security-lab/blob/35e3b7fc3ab00392af41e8d5850f6a2d35932a11/proofs/QubesOS__qubes-core-qrexec__262/README.md)). That run showed the file mode `0600 user:user` on a real dom0 too.

## Not covered

- The denial of every call with a bad line in the real policy directory, which is read from the source above.
- The file mode, which this version leaves as it is.
- A dom0 with packages built from `main` (4.4).

## Qube names in these files

The test machine is shared, so the throwaway qubes had a lane prefix there. The logs and scripts here use role names instead, such as `qube-backend` and `qube-frontend`. They don't name the build host, and the working directories of the scripts are shortened.

Written with AI assistance: AI models rewrote the patch, ran every test on this page and wrote it, and nothing was checked by hand.

<!-- models: QubesOS/qubes-core-qrexec#262 -->
## Models used for each step of QubesOS/qubes-core-qrexec#262

From the lanes' transcripts and records, refusal fallbacks included.

| Step | Model |
|---|---|
| finding | unknown (RESUBMIT-ATTRIB: found in the 9-12 Dec expansion passes; no record ties it to the session that found it) |
| verification | Claude Opus 5.5 (lane L3-e2e-ipc), Claude Fable 5.2 and Gemini 4 Carbon (advisory record), per RESUBMIT-ATTRIB; unit checks, arms, lint, the argument-character check and the bare-metal run of 16 Dec: Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec-2, /srv/lanes/RESUBMIT-V3-core-qrexec-2/out.jsonl) |
| code | Claude Opus 5.5 (lane RESUBMIT-V3-core-qrexec-2: every changed line written again on 16 Dec, transcript /srv/lanes/RESUBMIT-V3-core-qrexec-2/out.jsonl); the posted commit b63afa9a was Gemini 4 Carbon's (session ses_d9bde0061ffelPHT5qMUavtH1u, per RESUBMIT-ATTRIB) and is replaced; the 15 Dec rework of lanes4 is not reused |
| review | Claude Opus 5.5 before posting (JQ7-QIfix, per RESUBMIT-ATTRIB), Gemini 4 Neon: this lane's plan round 1 (GPT 6.3 Astra failed in that round; blocking, answered), GPT 6.3 Astra: patch round 2 (blocking, answered), shape round 3 (ship on bd0f8992), GPT 6.3 Astra: prose cut and reader rounds 1 and 2 (clean) |
| text | Claude Opus 5.5 via prose_writer.py (WRITER-OUT model=claude-opus-5-5), cut by GPT 6.3 Astra in two rounds; FACTS.md, title, the place of the Fixes line and the disclosure sentence by Claude Opus 5.5 (this lane); proof README by Claude Opus 5.5. The posted text (Claude Opus 5.5 and Gemini 4 Neon, per RESUBMIT-ATTRIB) is replaced |
| kind judgement | bug:mid as judged before posting (no record names the judge: unknown); kept by this lane (Claude Opus 5.5): qrexec denies calls (a denial of service, which the project doesn't count as security), and it needs a policy that allows registering arguments for any service |
<!-- /models: QubesOS/qubes-core-qrexec#262 -->
