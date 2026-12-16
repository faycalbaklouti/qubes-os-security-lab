# Facts for QubesOS/qubes-core-qrexec#262

Title (new, the fix commit's subject plus the tag): `Check the rule in policy.RegisterArgument before writing it [bug:mid]`
Kind: `bug:mid`. No security claim: the effect is that qrexec denies calls (a denial of service, which the project doesn't count as security), and it needs a policy rule that lets a qube register arguments for any service name.
Issue: `Fixes QubesOS/qubes-issues#11378`.
Proof link: PROOF_URL (this revision's page: the bare-metal run of 16 December, the unit checks, a link to the 12 December record).

## Symptom, who, when

- `policy.RegisterArgument` (a dom0 service) appends a rule to `/etc/qubes/policy.d/60-registered-arguments.policy` with the service name taken from the call's argument, without checking it.
- A service name containing `+`, or an empty one, gives a line the policy parser rejects. From then on the policy doesn't load, and qrexec denies every call that needs the policy ("error loading policy") until someone fixes the file.
- Who can cause it: a qube that a policy allows to call `policy.RegisterArgument` for such a name, for example with a rule that allows any service. The documented rule names one service (`+u2f.Authenticate`), and under it the line always parses.

## Cause

- `main()` formats the rule and appends it. The parser's own check of one line is never applied, although the script already loads the policy with the parser for its duplicate check.

## The change (behaviour terms)

- The rule is formatted first and checked with the parser's one-line check (`Rule.from_line()`). If it doesn't parse, the script refuses the registration with the parser's reason, the same way it refuses a duplicate, and writes nothing.

## Why this design

- It reuses the parser instead of adding a second validator next to it.
- The file mode is left alone. On Qubes OS 4.3.2 the file is created `0600 user:user`. Its only readers are root (the policy daemon) and the dom0 user (the policy tools), so nothing visible breaks.

## Commits

- `Check the rule in policy.RegisterArgument before writing it` (the fix), then `tests: check service names in policy.RegisterArgument` (`qrexec/tests/policy/admin.py`: a helper loads the script with both policy directories and the log setup redirected; a valid registration; a name with `+` and an empty name, each refused with the parser's reason and nothing written).

## Testing and verification (fold, three to five plain sentences)

- Where: bare-metal Qubes OS 4.3.2 on 16 December. The official 4.3.15 script, the script on `main` and the fixed script were each called through real qrexec calls from a throwaway qube, through a test service that points both policy directories at a scratch directory, because one bad line in `/etc/qubes/policy.d` would deny calls on the whole machine.
- Before: the official and `main` scripts wrote the line for a name with `+` and for an empty name (exit 0), and the parser then rejected the file; with an existing valid file, the bad line was appended to it.
- After: the fixed script refused both (exit 1), wrote nothing, left an existing file unchanged, and the policy still loaded.
- Normal use, with the dom0 package built with the change on 4.3.15: a real registration wrote the rule, the registered call ran, and registering the same argument again was refused as before; the official packages were then reinstalled.
- Unit tests pass on each commit and lint is clean; on `main` plus the tests, both invalid cases fail. Not observed live: the denial of every call, which follows from the source (the policy cache re-parses after a change, and the policy service answers `result=deny` on a parse error); the run kept the machine's own policy valid.

## Decisive lines (one plain fold, verbatim from logs/live/run.log on the proof page, qube names as there)

```
######## main
-- qube-backend -> qube-frontend, test.Reg-main+test.Reg+X (a service name with +), argument ARG1
    call exit=0
  file -rw------- user:qubes: test.Reg+X +ARG1 qube-frontend qube-backend allow|
  parse: qrexec.exc.PolicySyntaxError: /var/tmp/scratch/main-policy/60-registered-arguments.policy:1: service 'test.Reg+X' contains invalid characters: ('+',)
######## fix
-- qube-backend -> qube-frontend, test.Reg-fix+test.Reg+X (a service name with +), argument ARG1
    call exit=1
  file: not written
  parse: policy loads
```

## Last lines

- `Fixes QubesOS/qubes-issues#11378`, then the disclosure sentence (added by the lane).

## Leave out

- The posted version's extra checks and its mode change, the lane history, lab names, the 12 December numbers (they are on the proof page).
