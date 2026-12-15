# Finding 04: rpc-policy.rst example policy names `qubes.FileCopy`, which matches no request, so its allow and deny rules never apply

**Page:** `user/advanced-topics/rpc-policy.rst` (qubes-doc `main` at `43dfee9c`).
**Tested on:** Qubes OS 4.3.2 private nested lab `u28` (dom0 boot_id `621fb83e-456a-4082-86eb-0795952b0163`), `qubes-core-qrexec-dom0-4.3.15-1.fc41`, real qrexec policy engine (`qrexec.policy.parser.FilePolicy` on the live `/etc/qubes/policy.d`, the evaluator EXP-U7 used), qubes tagged `work` (`work`, `e2e-u28-work2`) and untagged `untrusted`.

## What the page says

"Here's an example of an RPC policy file in dom0", shown as `cat /etc/qubes-rpc/policy/qubes.FileCopy` with the R4.0 three-column rules `@tag:work @default ask`, `@tag:work @tag:work allow`, `@tag:work @anyvm deny`, `@anyvm @tag:work deny`, `@anyvm @anyvm ask`, and explains that work qubes copy to each other without prompts while copies between work and non-work qubes are denied.

## What happens on 4.3.2

The service that `qvm-copy`/`qvm-move` call is `qubes.Filecopy` (lower-case "c"), and service names are case-sensitive. A file created with the page's name applies to no request: R4.3 still reads `/etc/qubes-rpc/policy/` through the transitional `!compat-4.0` line in `35-compat.policy`, but only for a service called `qubes.FileCopy`. Every copy keeps getting the default `ask` prompt from `90-default.policy`.

| Request (`qubes.Filecopy`) | page text says | page's file (as written) | patched page (R4.1+ format, `qubes.Filecopy`) | page's file restored |
|---|---|---|---|---|
| work -> e2e-u28-work2 | allow | ASK (90-default.policy:31) | ALLOW (30-user.policy:2) | ASK |
| work -> untrusted | deny | ASK (90-default.policy:31) | DENY (30-user.policy:3) | ASK |
| untrusted -> work | deny | ASK (90-default.policy:31) | DENY (30-user.policy:4) | ASK |
| work -> @default (qvm-copy) | ask, work qubes listed | ASK, every qube listed | ASK, choices = e2e-u28-work2 only | ASK, every qube listed |

The page's other claim, "If the first row was commented out ... `qvm-copy` would terminate immediately with `Request refused`", holds with the patched rules: `qubes.Filecopy+ work -> @default DENY (denied by policy 30-user.policy:3)`. The same rules written for the misspelled name show the engine does apply them to requests that use that name (`qubes.FileCopy+ work -> untrusted DENY (/etc/qubes-rpc/policy/qubes.FileCopy:3)`), which confirms the only problem is the name.

## Who is affected

Users who copy this example to isolate a group of qubes. Attacker: a compromised work qube that wants to move files out to a non-work qube (or the reverse). With the page's file, the deny they configured doesn't exist: the request reaches the user as the normal copy prompt instead of being refused. The user still has to approve that prompt, so this is a weaker control than the page promises, not a silent copy. Configuration: opt-in, users following this page.

## Fix

Patch `patch/0002-rpc-policy-show-the-example-in-the-R4.1-policy-forma.patch` (branch `u28-rpc-policy-filecopy`, commit `06accdb9`, unsigned): show the same rules in the R4.1+ format that the rest of the documentation uses (in a `/etc/qubes/policy.d/` file, service `qubes.Filecopy`), mark the last rule as part of the default policy, and update the column numbers in the explanation. 12 insertions, 11 deletions. `qubes-policy-lint` accepts the rules (`LINT_OK`). Sphinx build: no new warnings.

Must keep working (checked with the engine): copies among work qubes allowed without prompt; `qvm-copy` from a work qube prompts with only work qubes listed; non-work -> work denied.

## Evidence

- `poc/pol-2.sh` + `poc/pol-2.txt`: three arms (page as written, patched, page restored) on the live dom0 policy engine; `poc/pol-1.txt`: the first engine run (also shows the misspelled name working for requests that use it).
- `poc/L8-misc.txt` (section "service name used by qvm-copy / qvm-move inside a qube") and `poc/pol-1.txt`: the agent's `qvm-copy`/`qvm-move` and dom0's `90-default.policy` use `qubes.Filecopy`.
- Evidence tier: real policy engine in a live Qubes OS 4.3.2 dom0. The live `qvm-copy` call itself was not run (the lab was out of memory at that moment); the engine is the same code qrexec-policy-daemon uses for the decision.

## Duplicate check

qubes-issues: no issue about this page's example (search for `qubes.FileCopy` returns unrelated issues). qubes-doc: open PR #1780 (theme customisation) only re-indents these lines; #1747 adds R4.1+ `qubes.Filecopy` examples to `how-to-edit-a-policy.rst`, not to this page. A PR for this finding would need a trivial rebase if #1780 lands first. Tracker at `33d4c83`: no mention of `rpc-policy.rst` or `/etc/qubes-rpc/policy/qubes.FileCopy`.
