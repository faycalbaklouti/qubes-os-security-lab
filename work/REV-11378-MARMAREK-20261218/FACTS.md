# FACTS: qubes-issues#11378 after marmarek's comment of 18 Dec

Lane REV-11378-MARMAREK-20261218, phase 1. Written by Claude Opus 5.5.
skills loaded: qubes-description-quality, clear-human-communication, qubes-code-quality 2026-12-18T22:21Z
(no repository code was edited, so no repository guide was needed).

## Short answer

The one-service rule from the `policy.RegisterArgument` documentation can't trigger the bug. Under
`policy.RegisterArgument +test.Service backend @anyvm allow target=dom0`, the backend registered `KEY1` for `test.Service`
and got `Request refused` for `test.Service+x`. Nothing was written, and the policy still loaded. Only the wildcard rule from
step 4 of the issue let the `+x` registration through, and after that `qubes.GetDate` from the backend was refused because
the policy no longer parsed. marmarek is right that the wildcard rule is a bad idea in itself.

## 1. State (checked 2026-12-18 about 22:17 UTC, anonymous GitHub API)

- QubesOS/qubes-issues#11378: open; labels `C: core`, `P: default`, `needs diagnosis`, `pr submitted`, `affects-4.3`.
  There is one comment, marmarek's (id 7854735088, created 2026-12-18T22:10:31Z, not edited). It is the last item on the
  issue (issue `updated_at` 22:10:32Z). Nobody commented after it, and we haven't replied.
  His text: "While this sounds like a bug, this: > 4\. 'policy.RegisterArgument * backend @anyvm allow target=dom0'
  is really a bad idea, as it allows granting access to any service, include `qubes.VMShell` and similar."
- QubesOS/qubes-core-qrexec#262 ("Check the rule in policy.RegisterArgument before writing it [bug:mid]"): open, not merged,
  head `683dcd65eb45e618c3532d1d16ad87f4906f4328`, last updated 2026-12-16T19:15:59Z. No reviews and no review comments.
  The only comment is from codecov[bot] (2026-12-11).
- The issue body (steps 2 and 4) is quoted by marmarek, so it stays as it is. The answer is a reply.

## 2. Live check on Qubes OS 4.3.2

Environment: bare-metal Qubes OS 4.3.2 (R4.3) on AMD (Zen 5), KSM off (`run=0`), nothing else running but dom0.
`qubes-core-qrexec-dom0-4.3.15-1.fc41.x86_64`, `qubes-core-dom0-4.3.53-1.fc41.noarch`, Xen 4.19.6, dom0 kernel
`6.18.66-2.qubes.fc41.x86_64`. Run 2026-12-18T22:19:50Z to 22:20:00Z, holding `/root/e2e/LOCK`, with START and END in
`SWAP.log` (no package swap; only two policy files and two throwaway qubes).

Deviation from the brief: Qubes allows at most 31 characters in a qube name, so
`e2e-rev-11378-marmarek-20261218-backend` (39) couldn't be created. The qubes were `e2e-rev11378-backend` and
`e2e-rev11378-frontend`. They had no netvm, so no system qube started. The published copies in proof-for-publish call them
`backend` and `frontend` and the first policy file `30-test.policy` (the style check counts the throwaway names as lab
names); the raw log is `run-raw.log` in this lane dir. The reply should use `backend` and `frontend` too.

`qubes.GetDate` on this host prints no date: `clockvm` is empty, and the dom0 service returns without output when
`clockvm is None` (`/etc/qubes-rpc/qubes.GetDate`, from qubes-core-dom0). So a call that was allowed shows only `exit=0`,
and a refused call shows `Request refused` and `exit=126`. The policy daemon journal confirms which happened.

Commands ran as the dom0 user through `runsteps.sh steps.txt` (the runner of the 14 Dec proof), started by `run.sh`.
Verbatim output (journal lines about other qubes removed; full file `proof-for-publish/.../run.log`):

```
# 2. Allow the backend to register arguments for one service only (the rule shape from the policy.RegisterArgument documentation)
$ echo 'policy.RegisterArgument +test.Service e2e-rev11378-backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-e2e-rev11378.policy
policy.RegisterArgument +test.Service e2e-rev11378-backend @anyvm allow target=dom0
$ ls /etc/qubes/policy.d/60-registered-arguments.policy
ls: cannot access '/etc/qubes/policy.d/60-registered-arguments.policy': No such file or directory
[exit status 2]
# 3. Register an argument for test.Service (expected: allowed)
$ qvm-run -p e2e-rev11378-backend 'echo -n KEY1 | qrexec-client-vm e2e-rev11378-frontend policy.RegisterArgument+test.Service; echo exit=$?'
exit=0
# 4. Register an argument for test.Service+x under the same rule (expected: refused)
$ qvm-run -p e2e-rev11378-backend 'echo -n KEY2 | qrexec-client-vm e2e-rev11378-frontend policy.RegisterArgument+test.Service+x; echo exit=$?'
Request refused
exit=126
$ cat /etc/qubes/policy.d/60-registered-arguments.policy
test.Service +KEY1 e2e-rev11378-frontend e2e-rev11378-backend allow
# 5. Make an ordinary call from the backend (expected: works)
$ qvm-run -p e2e-rev11378-backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
exit=0
$ sudo journalctl -u qubes-qrexec-policy-daemon -n 12 --no-pager -o cat | grep -v compat-4.0
qrexec: qubes.Notifications+: e2e-rev11378-backend -> @default: allowed to dom0
qrexec: policy.RegisterArgument+test.Service: e2e-rev11378-backend -> e2e-rev11378-frontend: allowed to dom0
qrexec: policy.RegisterArgument+test.Service+x: e2e-rev11378-backend -> e2e-rev11378-frontend: denied: denied by policy /etc/qubes/policy.d/90-default.policy:14
qrexec: qubes.GetDate+: e2e-rev11378-backend -> @default: allowed to dom0
$ python3 -c "from qrexec.policy.parser import FilePolicy; FilePolicy(); print('policy parses')"
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
policy parses
# 6. Replace the rule with the wildcard rule from step 4 of the issue
$ echo 'policy.RegisterArgument * e2e-rev11378-backend @anyvm allow target=dom0' | sudo tee /etc/qubes/policy.d/30-e2e-rev11378.policy
policy.RegisterArgument * e2e-rev11378-backend @anyvm allow target=dom0
$ qvm-run -p e2e-rev11378-backend 'echo -n KEY2 | qrexec-client-vm e2e-rev11378-frontend policy.RegisterArgument+test.Service+x; echo exit=$?'
exit=0
$ cat /etc/qubes/policy.d/60-registered-arguments.policy
test.Service +KEY1 e2e-rev11378-frontend e2e-rev11378-backend allow
test.Service+x +KEY2 e2e-rev11378-frontend e2e-rev11378-backend allow
$ qvm-run -p e2e-rev11378-backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
Request refused
exit=126
$ sudo journalctl -u qubes-qrexec-policy-daemon -n 12 --no-pager -o cat | grep -v compat-4.0
[... the four lines of step 5 ...]
qrexec: policy.RegisterArgument+test.Service+x: e2e-rev11378-backend -> e2e-rev11378-frontend: allowed to dom0
qrexec: qubes.GetDate: e2e-rev11378-backend -> @default: error loading policy: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
$ python3 -c "from qrexec.policy.parser import FilePolicy; FilePolicy(); print('policy parses')"
[... traceback ...]
qrexec.exc.PolicySyntaxError: /etc/qubes/policy.d/60-registered-arguments.policy:2: service 'test.Service+x' contains invalid characters: ('+',)
[exit status 1]
# 7. Restore: remove both policy files, then make the ordinary call again
$ sudo rm /etc/qubes/policy.d/60-registered-arguments.policy /etc/qubes/policy.d/30-e2e-rev11378.policy
$ qvm-run -p e2e-rev11378-backend 'qrexec-client-vm @default qubes.GetDate; echo exit=$?'
exit=0
$ python3 -c "from qrexec.policy.parser import FilePolicy; FilePolicy(); print('policy parses')"
WARNING:root:warning: !compat-4.0 directive in file /etc/qubes/policy.d/35-compat.policy line 16 is transitional and will be deprecated
policy parses
```

Cleanup (`cleanup.log`, SWAP.log END at 22:20:03Z): both policy files removed, `policy.d` listing the same as before,
`rpm -V qubes-core-qrexec-dom0 qubes-core-dom0` the same as before (only `.M....... /var/run/qubes`), 0 qubes and 0 volumes
named `e2e-rev11378` left.

| Rule in place | Register `KEY1` for `test.Service` | Register `KEY2` for `test.Service+x` | `qubes.GetDate` afterwards |
|---|---|---|---|
| `policy.RegisterArgument +test.Service ...` | allowed, rule written | `Request refused`, `exit=126`, nothing written | works (`exit=0`), policy parses |
| `policy.RegisterArgument * ...` | (already registered) | allowed, line 2 `test.Service+x +KEY2 ...` written | `Request refused`, `exit=126`; daemon: `error loading policy` |
| both files removed | | | works (`exit=0`) |

Result: the one-service rule can't trigger the bug. It refuses the `+x` name before the handler runs.

## 3. Which rule shapes let a `+` reach the registered service name (source reading only)

Source: QubesOS/qubes-core-qrexec `main` at `af105736920a03d5ad1baa4c0406c67578404d20` (7 Dec 2026). The handler's lines are
the same in the installed 4.3.15, except for `VALID_CHARS` and `MAX_ARGUMENT_LEN` (commit 662cbf08, below).

How the name gets there:
- qrexec splits a call name at the first `+`: `policy.RegisterArgument+test.Service+x` is service `policy.RegisterArgument`,
  argument `+test.Service+x` (`qrexec/policy/parser.py:116-118`, `parse_service_and_argument`). The service process gets
  everything after that first `+` in `QREXEC_SERVICE_ARGUMENT` (`libqrexec/exec.c:154-155`).
- The handler takes that value as the service name without checking it (`qubes-rpc-dom0/policy.RegisterArgument:99`,
  `rpcname = os.environ['QREXEC_SERVICE_ARGUMENT']`) and writes it into the rule (`:138-147`,
  `POLICY_RULE = '{service} +{argument} {frontend} {backend} allow\n'` at `:64`). It checks only the payload, against
  `VALID_CHARS` (`:116`).
- The parser rejects `+` in a service name (`parser.py:166-175`, `get_invalid_characters(service, disallowed="+")`), so the
  whole policy fails to load. That is the `error loading policy` line above.

Which rules match the registration call: a rule matches when its service is `*` or equal to the requested service, and its
argument is `*` or exactly equal to the requested argument (`parser.py:1598-1600`; `*` becomes `None` at `:163-164` and
`:177-178`). There is no prefix or pattern matching on arguments. So a `policy.RegisterArgument` call for `test.Service+x`
gets past the policy only under these rules (any action that ends in allowing it, `ask` included once the user confirms):
1. `policy.RegisterArgument * ...`: any argument (step 4 of the issue, and the shape marmarek calls a bad idea).
2. `* * ...`: a wildcard service, which must have a wildcard argument (`parser.py:198-200`).
3. `policy.RegisterArgument +test.Service+x ...`: a rule that names the `+` name exactly. The grammar accepts `+` inside an
   argument (`parser.py:180-196`, allowed set `RPCNAME_ALLOWED_CHARSET` with `+` at `qrexec/__init__.py:50-52`). This rule
   would grant registration for a service name that the parser itself refuses as a service, so nobody would write it on purpose.
4. The same shapes through `!include-service` (validated by the same function, `parser.py:1990-1992`), and the legacy 4.0
   policy file `/etc/qubes-rpc/policy/policy.RegisterArgument` loaded through `!compat-4.0`: a legacy file name without `+`
   gets argument `*` (`qrexec/policy/parser_compat.py:68-69`), so it behaves like shape 1.

The documented rule, `policy.RegisterArgument +example.Perform backendvm @anyvm allow,target=dom0`
(`qubes-rpc-dom0/policy.RegisterArgument:36-43`, "drop a policy for an exact call you want to register"), only matches the
argument `+example.Perform`, so it can't pass a `+` or an empty name. The live run above shows this for `+test.Service`.

The same holds for the empty name (`policy.RegisterArgument+`, argument `+`). It needs shape 1, 2 or a literal `+` rule. PR
#262 covers it in its test (`"wrong number of fields"`); this lane didn't run it live.

The payload is a different case. Commit `662cbf08f7433633470d34b5cd05676b035c609f` (marmarek, 25 Oct 2026, "Update qrexec arg
constraints in policy.RegisterArgument", on `main`, not in 4.3.15) adds `+` to `VALID_CHARS` (`:70`). That `+` lands in the
rule's argument field (`+KEY+x`), which the grammar accepts (shape 3 above), so it doesn't break parsing. This is from reading
the source, not run, because 4.3.15 still refuses a `+` in the payload.

## 4. What this means for the reply (input for phase 2, not the reply)

- Agree with marmarek: the wildcard rule is a bad idea in itself, and the documented one-service rule doesn't hit the bug
  (this run). We added the wildcard rule only to make the steps reach the bug.
- The bug still exists under shapes 1, 2 and 4. With such a rule the backend can block every qrexec call that needs the
  policy until dom0 removes the line. The error is about loading the policy files, not about the caller, so it probably
  hits calls from any qube; this run showed it only for calls from the backend. PR #262 makes the handler refuse a line that doesn't parse.
- Whether that is worth fixing, given that the precondition is already a misconfiguration, is the maintainer's call.
